package com.peach.asterloom.knowledge;

import com.peach.asterloom.common.EvidenceSearch;
import com.peach.asterloom.common.Inference;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

@Service
@Profile("postgres & personal")
public class LibraryService implements EvidenceSearch {
    public record Document(UUID id, String name, Instant createdAt, int chunks) {}
    private static final Pattern TERM = Pattern.compile("[a-zA-Z0-9_]+|\\p{IsHan}{2}");
    private static final RowMapper<Evidence> ROW = (rs, i) ->
            new Evidence(rs.getObject(1, UUID.class), rs.getString(2), rs.getInt(3), rs.getString(4));
    private final JdbcTemplate db;
    private final TransactionTemplate transaction;
    private final Inference inference;

    public LibraryService(JdbcTemplate db, PlatformTransactionManager manager, Inference inference) {
        this.db = db;
        this.transaction = new TransactionTemplate(manager);
        this.inference = inference;
    }

    public List<Document> documents() {
        return db.query("""
                SELECT d.id, d.name, d.created_at, COUNT(*) FROM document d
                JOIN passage p ON d.id = p.document_id GROUP BY d.id ORDER BY d.created_at DESC
                """, (rs, i) -> new Document(rs.getObject(1, UUID.class), rs.getString(2),
                rs.getTimestamp(3).toInstant(), rs.getInt(4)));
    }

    public void delete(UUID id) {
        db.update("DELETE FROM document WHERE id = ?", id);
    }

    /** 先取得全部向量，再在短事务内写入，避免等待模型期间持有连接。 */
    public UUID ingest(String name, String text) {
        var id = UUID.randomUUID();
        var chunks = new ArrayList<Evidence>();
        int start = 0;
        while (start < text.length()) {
            int end = Math.min(text.length(), start + 900);
            if (Character.isHighSurrogate(text.charAt(end - 1))) end--;
            String body = text.substring(start, end);
            if (!body.isBlank()) chunks.add(new Evidence(id, name, start, body));
            if (end == text.length()) break;
            start = end - 100;
            if (Character.isLowSurrogate(text.charAt(start))) start++;
        }
        var vectors = new ArrayList<float[]>();
        for (int i = 0; i < chunks.size(); i += 16) {
            vectors.addAll(inference.embed(chunks.subList(i, Math.min(i + 16, chunks.size()))
                    .stream().map(Evidence::text).toList()));
        }
        transaction.executeWithoutResult(status -> {
            db.update("INSERT INTO document(id, name) VALUES (?, ?)", id, name);
            for (int i = 0; i < chunks.size(); i++) {
                Evidence part = chunks.get(i);
                db.update("""
                        INSERT INTO passage(document_id, position, body, embedding, embedding_model)
                        VALUES (?, ?, ?, CAST(? AS vector), ?)
                        """, id, part.position(), part.text(),
                        vectors.isEmpty() ? null : Arrays.toString(vectors.get(i)), inference.embeddingModel());
            }
        });
        return id;
    }

    /** 词项命中数与向量相似度分别排名，按 RRF 合并。 */
    public List<Evidence> search(String question) {
        var scores = new HashMap<Evidence, Double>();
        var matcher = TERM.matcher(question);
        var words = new ArrayList<String>();
        int offset = 0;
        while (offset < question.length() && words.size() < 32 && matcher.find(offset)) {
            words.add(matcher.group());
            offset = matcher.start() + (Character.isIdeographic(question.codePointAt(matcher.start())) ? 1 : matcher.group().length());
        }
        if (!words.isEmpty()) {
            var lexical = db.query("""
                    SELECT p.document_id, d.name, p.position, p.body
                    FROM passage p JOIN document d ON d.id = p.document_id
                    JOIN UNNEST(string_to_array(?, ' ')) word ON strpos(lower(p.body), lower(word)) > 0
                    GROUP BY p.document_id, d.name, p.position, p.body
                    ORDER BY COUNT(*) DESC, p.document_id, p.position LIMIT 12
                    """, ROW, String.join(" ", words.stream().distinct().toList()));
            fuse(scores, lexical);
        }
        if (!inference.embeddingModel().isEmpty()) {
            var query = inference.embed(List.of(question)).getFirst();
            var dense = db.query("""
                    SELECT document_id, name, position, body FROM (
                        SELECT p.document_id, d.name, p.position, p.body,
                            CASE WHEN vector_dims(p.embedding) = ? THEN p.embedding <=> CAST(? AS vector) END distance
                        FROM passage p JOIN document d ON d.id = p.document_id WHERE embedding_model = ?
                    ) candidates WHERE distance < 0.4 ORDER BY distance, document_id, position LIMIT 12
                    """, ROW, query.length, Arrays.toString(query), inference.embeddingModel());
            fuse(scores, dense);
        }
        return scores.entrySet().stream().sorted(Map.Entry.<Evidence,Double>comparingByValue().reversed()
                .thenComparing(e -> e.getKey().documentId()).thenComparingInt(e -> e.getKey().position()))
                .limit(4).map(Map.Entry::getKey).toList();
    }

    private void fuse(Map<Evidence, Double> scores, List<Evidence> results) {
        for (int i = 0; i < results.size(); i++) scores.merge(results.get(i), 1.0 / (61 + i), Double::sum);
    }
}
