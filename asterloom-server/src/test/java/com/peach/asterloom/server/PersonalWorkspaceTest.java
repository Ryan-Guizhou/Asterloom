package com.peach.asterloom.server;

import com.peach.asterloom.common.EvidenceSearch.Evidence;
import com.peach.asterloom.common.Inference;
import com.peach.asterloom.runtime.Pipeline;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.HandlerInterceptor;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.http.MediaType.APPLICATION_JSON;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class PersonalWorkspaceTest {
    private static final String HEADER = "X-Asterloom";

    @Test
    void passwordPolicyAndSessionRevocation() throws Exception {
        assertThrows(IllegalArgumentException.class, () -> new PersonalAccess("short"));
        var password = UUID.randomUUID().toString();
        var access = new PersonalAccess(password);
        var registry = new InterceptorRegistry() {
            Object interceptor() { return getInterceptors().getFirst(); }
        };
        access.addInterceptors(registry);
        var mvc = MockMvcBuilders.standaloneSetup(access)
                .addInterceptors((HandlerInterceptor) registry.interceptor()).build();
        mvc.perform(post("/api/login")).andExpect(status().isForbidden());
        mvc.perform(post("/api/logout").header(HEADER,"1")).andExpect(status().isUnauthorized());
        var login = mvc.perform(post("/api/login").header(HEADER, "1").contentType(APPLICATION_JSON)
                .content("{\"password\":\"" + password + "\"}")).andExpect(status().isOk()).andReturn();
        var session = (MockHttpSession) login.getRequest().getSession(false);
        mvc.perform(post("/api/logout").session(session).header(HEADER, "1")).andExpect(status().isOk());
        assertTrue(session.isInvalid());
        for (int i = 0; i < 9; i++) {
            mvc.perform(post("/api/login").header(HEADER, "1").contentType(APPLICATION_JSON)
                    .content("{\"password\":\"incorrect\"}")).andExpect(status().is(i < 8 ? 401 : 429));
        }
    }

    @Test
    void missingEvidenceSkipsInferenceAndInvalidReferencesAreRejected() {
        var steps = new ArrayList<Pipeline.Step>();
        var flow = new Pipeline.Definition(true, List.of("extract", "review"));
        var model = new TestModel();
        var empty = new Pipeline(q -> List.of(), model);
        empty.execute(flow, "demo", "question", List.of(), steps::add);
        assertEquals(0, model.calls);
        var evidence = new Evidence(UUID.randomUUID(), "manual", 0, "source");
        var pipeline = new Pipeline(q -> List.of(evidence), model);
        var result = pipeline.execute(flow, "demo", "question", List.of(), steps::add);
        assertEquals(2, model.calls);
        assertTrue(result.answer().contains("未通过"));
        assertEquals("citation-check", steps.getLast().node());
        assertThrows(IllegalArgumentException.class, () -> new Pipeline.Definition(false, List.of(" ")));
    }

    private static final class TestModel implements Inference {
        private int calls;

        public List<String> models() { return List.of("demo"); }
        public String embeddingModel() { return ""; }
        public List<float[]> embed(List<String> inputs) { throw new AssertionError(); }

        public Reply complete(String model, List<Message> messages) {
            if (++calls == 1) return new Reply("first [1]", 8);
            assertTrue(messages.getLast().content().contains("first [1]"));
            return new Reply("fake [2]", 10);
        }
    }
}
