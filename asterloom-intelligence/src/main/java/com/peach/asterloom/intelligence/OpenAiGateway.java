package com.peach.asterloom.intelligence;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peach.asterloom.common.Inference;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

@Component
@Profile("postgres & personal")
public final class OpenAiGateway implements Inference {
    private final ObjectMapper json;
    private final String base;
    private final String key;
    private final List<String> models;
    private final String embedding;
    private final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    public OpenAiGateway(ObjectMapper json, @Value("${MODEL_URL}") String url,
                         @Value("${MODEL_KEY:}") String key, @Value("${CHAT_MODELS}") String names,
                         @Value("${EMBED_MODEL:}") String embedding) {
        this.json = json;
        this.base = url.strip().replaceFirst("/+$", "");
        URI uri = URI.create(base);
        if (uri.getHost() == null || !List.of("https","http").contains(uri.getScheme())
                || uri.getUserInfo() != null || uri.getQuery() != null || uri.getFragment() != null) {
            throw new IllegalArgumentException("Invalid model endpoint");
        }
        this.key = key;
        this.models = Arrays.stream(names.split(",")).map(String::strip).filter(s -> !s.isEmpty()).distinct().toList();
        if (models.isEmpty()) throw new IllegalArgumentException("At least one model is required");
        this.embedding = embedding.strip();
    }

    public List<String> models() { return models; }
    public String embeddingModel() { return embedding; }

    private JsonNode request(String route, Object payload) {
        try {
            var builder = HttpRequest.newBuilder(URI.create(base + route)).timeout(Duration.ofSeconds(60))
                    .header("Content-Type", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofByteArray(json.writeValueAsBytes(payload)));
            if (!key.isBlank()) builder.header("Authorization", "Bearer " + key);
            var response = client.send(builder.build(), HttpResponse.BodyHandlers.ofByteArray());
            if (response.statusCode() != 200) throw new IllegalStateException("Model request failed");
            var result = json.readTree(response.body());
            if (result == null) throw new IllegalStateException("Missing response");
            return result;
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Request interrupted");
        } catch (IOException e) {
            throw new IllegalStateException("Model service unavailable");
        }
    }

    public Reply complete(String model, List<Message> messages) {
        if (!models.contains(model)) throw new IllegalArgumentException("Model not enabled");
        var result = request("/chat/completions", Map.of("model", model, "messages", messages,
                "max_tokens", 2048, "stream", false));
        var choice = result.path("choices").path(0);
        String text = choice.path("message").path("content").asText("");
        if (text.isBlank() || text.length() > 32000 || "length".equals(choice.path("finish_reason").asText()))
            throw new IllegalStateException("Incomplete model answer");
        return new Reply(text, result.path("usage").path("total_tokens").asLong(0));
    }

    public List<float[]> embed(List<String> inputs) {
        if (embedding.isEmpty()) return List.of();
        var data = request("/embeddings", Map.of("model", embedding, "input", inputs)).path("data");
        float[][] vectors = new float[inputs.size()][];
        for (var row : data) {
            int index = row.path("index").asInt(-1);
            var values = row.path("embedding");
            if (index < 0 || index >= vectors.length || vectors[index] != null || !values.isArray()
                    || values.isEmpty() || values.size() > 16000) throw new IllegalStateException("Invalid embedding");
            float[] vector = new float[values.size()];
            double norm = 0;
            for (int i = 0; i < vector.length; i++) {
                vector[i] = (float) values.get(i).asDouble(Double.NaN);
                norm += (double) vector[i] * vector[i];
            }
            if (!(norm > 0 && Double.isFinite(norm))) throw new IllegalStateException("Invalid vector");
            vectors[index] = vector;
        }
        if (Arrays.asList(vectors).contains(null)) throw new IllegalStateException("Missing embedding");
        return List.of(vectors);
    }
}
