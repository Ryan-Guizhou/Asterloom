package com.peach.asterloom.server;

import com.peach.asterloom.common.EvidenceSearch.Evidence;
import com.peach.asterloom.common.Inference;
import com.peach.asterloom.knowledge.LibraryService;
import com.peach.asterloom.runtime.Pipeline;
import com.peach.asterloom.runtime.Pipeline.Definition;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;
import java.util.concurrent.Semaphore;

@RestController
@RequestMapping("/api")
@Profile("postgres & personal")
public class WorkspaceApi {
    public record Settings(List<String> models, String embedding) {}
    public record Source(@NotBlank @Size(max=160) String name, @NotBlank @Size(max=100000) String text) {}
    public record Query(@NotBlank @Size(max=4000) String question) {}
    public record Publish(@NotBlank @Size(max=100) String name, @NotNull Definition definition) {}
    public record Request(@NotNull UUID id, @NotNull UUID conversationId, UUID workflowId,
                          @NotBlank String model, boolean retrieval, @NotBlank @Size(max=4000) String question) {}

    private final LibraryService library;
    private final Inference inference;
    private final Pipeline pipeline;
    private final RunStore store;
    private final Semaphore capacity = new Semaphore(4);

    public WorkspaceApi(LibraryService library, Inference inference, Pipeline pipeline, RunStore store) {
        this.library = library;
        this.inference = inference;
        this.pipeline = pipeline;
        this.store = store;
    }

    @GetMapping("/settings")
    public Settings settings() { return new Settings(inference.models(), inference.embeddingModel()); }

    @GetMapping("/documents")
    public List<LibraryService.Document> documents() { return library.documents(); }

    @PostMapping("/documents")
    public UUID upload(@Valid @RequestBody Source source) {
        if (source.text().indexOf(0) >= 0 || source.name().indexOf(0) >= 0)
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        return library.ingest(source.name().strip(), source.text());
    }

    @DeleteMapping("/documents/{id}")
    public void remove(@PathVariable UUID id) { library.delete(id); }

    @PostMapping("/search")
    public List<Evidence> search(@Valid @RequestBody Query query) { return library.search(query.question()); }

    @GetMapping("/workflows")
    public List<RunStore.Workflow> workflows() { return store.workflows(); }

    @PostMapping("/workflows")
    public UUID publish(@Valid @RequestBody Publish request) {
        return store.publish(request.name().strip(), request.definition());
    }

    @GetMapping("/conversations")
    public List<RunStore.ThreadSummary> conversations() { return store.conversations(); }

    @GetMapping("/conversations/{id}")
    public List<RunStore.Run> history(@PathVariable UUID id) { return store.runs(id); }

    @DeleteMapping("/conversations/{id}")
    public void clear(@PathVariable UUID id) { store.delete(id); }

    @PostMapping("/runs")
    public UUID run(@Valid @RequestBody Request request) {
        if (!inference.models().contains(request.model())) throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        var definition = request.workflowId() == null
                ? new Definition(request.retrieval(), List.of("你是 Asterloom 助手，使用用户的语言准确回答。"))
                : store.workflows().stream().filter(w -> w.id().equals(request.workflowId()))
                .findFirst().orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND)).definition();
        if (!capacity.tryAcquire()) throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS);
        try {
            store.begin(request.id(), request.conversationId(), request.workflowId(), request.model(), request.question());
            try {
                var output = pipeline.execute(definition, request.model(), request.question(),
                        store.history(request.conversationId()), step -> store.record(request.id(), step));
                store.finish(request.id(), output);
                return request.id();
            } catch (RuntimeException failure) {
                store.fail(request.id());
                throw new ResponseStatusException(HttpStatus.BAD_GATEWAY);
            }
        } finally {
            capacity.release();
        }
    }

    @ExceptionHandler(DuplicateKeyException.class)
    @ResponseStatus(HttpStatus.CONFLICT)
    public void duplicate() {}

    @ExceptionHandler(IllegalStateException.class)
    @ResponseStatus(HttpStatus.BAD_GATEWAY)
    public void unavailable() {}
}
