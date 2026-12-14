package com.peach.asterloom.server;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peach.asterloom.common.Inference.Message;
import com.peach.asterloom.runtime.Pipeline.Definition;
import com.peach.asterloom.runtime.Pipeline.Output;
import com.peach.asterloom.runtime.Pipeline.Step;
import jakarta.annotation.PostConstruct;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Repository
@Profile("postgres & personal")
public class RunStore {
    public record Workflow(UUID id, String name, int version, Definition definition) {}
    public record Run(UUID id, UUID conversationId, UUID workflowId, String model, String question,
                      String answer, String state, JsonNode evidence, JsonNode steps, Instant createdAt, Instant finishedAt) {}
    public record ThreadSummary(UUID id, String title, Instant updatedAt) {}

    private final JdbcTemplate db;
    private final ObjectMapper json;

    public RunStore(JdbcTemplate db, ObjectMapper json) {
        this.db = db;
        this.json = json;
    }

    /** 单实例重启后不重放可能已经计费的模型调用。 */
    @PostConstruct
    void recover() {
        db.update("UPDATE execution SET state='INTERRUPTED', finished_at=now() WHERE state='RUNNING'");
    }

    private String encode(Object data) {
        try {
            return json.writeValueAsString(data);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Invalid execution data");
        }
    }

    private <T> T decode(String data, Class<T> type) {
        try {
            return json.readValue(data, type);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Invalid stored data");
        }
    }

    public List<Workflow> workflows() {
        return db.query("SELECT id, name, version, definition FROM workflow ORDER BY created_at DESC",
                (rs, i) -> new Workflow(rs.getObject(1, UUID.class), rs.getString(2), rs.getInt(3),
                        decode(rs.getString(4), Definition.class)));
    }

    public UUID publish(String name, Definition definition) {
        UUID id = UUID.randomUUID();
        db.update("""
                INSERT INTO workflow(id, name, version, definition)
                SELECT ?, ?, COALESCE(MAX(version),0)+1, CAST(? AS jsonb) FROM workflow WHERE name=?
                """, id, name, encode(definition), name);
        return id;
    }

    public List<ThreadSummary> conversations() {
        return db.query("""
                SELECT conversation_id, LEFT((array_agg(question ORDER BY created_at))[1], 64), MAX(created_at)
                FROM execution GROUP BY conversation_id ORDER BY MAX(created_at) DESC
                """, (rs, i) -> new ThreadSummary(rs.getObject(1, UUID.class), rs.getString(2),
                rs.getTimestamp(3).toInstant()));
    }

    public void delete(UUID thread) {
        db.update("""
                DELETE FROM execution WHERE conversation_id=? AND NOT EXISTS
                  (SELECT 1 FROM execution WHERE conversation_id=? AND state='RUNNING')
                """, thread, thread);
    }

    public List<Message> history(UUID thread) {
        var history = new ArrayList<Message>();
        db.query("""
                SELECT question, answer FROM (
                    SELECT question, answer, created_at FROM execution
                    WHERE conversation_id=? AND state='SUCCEEDED' ORDER BY created_at DESC LIMIT 6
                ) recent ORDER BY created_at
                """, rs -> {
            history.add(new Message("user", rs.getString(1)));
            history.add(new Message("assistant", rs.getString(2)));
        }, thread);
        int size = history.stream().mapToInt(m -> m.content().length()).sum();
        while (size > 16000) {
            size -= history.removeFirst().content().length();
            size -= history.removeFirst().content().length();
        }
        return history;
    }

    public List<Run> runs(UUID thread) {
        return db.query("""
                SELECT id, conversation_id, workflow_id, model, question, answer, state, evidence, steps,
                       created_at, finished_at FROM execution WHERE conversation_id=? ORDER BY created_at
                """, (rs, i) -> new Run(rs.getObject(1, UUID.class), rs.getObject(2, UUID.class),
                rs.getObject(3, UUID.class), rs.getString(4), rs.getString(5), rs.getString(6),
                rs.getString(7), decode(rs.getString(8), JsonNode.class), decode(rs.getString(9), JsonNode.class),
                rs.getTimestamp(10).toInstant(), rs.getTimestamp(11) == null ? null : rs.getTimestamp(11).toInstant()), thread);
    }

    public void begin(UUID id, UUID thread, UUID workflow, String model, String question) {
        db.update("""
                INSERT INTO execution(id, conversation_id, workflow_id, model, question, state)
                VALUES (?, ?, ?, ?, ?, 'RUNNING')
                """, id, thread, workflow, model, question);
    }

    public void record(UUID id, Step step) {
        db.update("UPDATE execution SET steps=steps || CAST(? AS jsonb) WHERE id=?", encode(List.of(step)), id);
    }

    public void finish(UUID id, Output result) {
        db.update("""
                UPDATE execution SET state='SUCCEEDED', answer=?, evidence=CAST(? AS jsonb), finished_at=now()
                WHERE id=?
                """, result.answer(), encode(result.evidence()), id);
    }

    public void fail(UUID id) {
        db.update("UPDATE execution SET state='FAILED', finished_at=now() WHERE id=? AND state='RUNNING'", id);
    }
}
