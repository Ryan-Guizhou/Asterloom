package com.peach.asterloom.common;

import java.util.List;

/** 推理和知识索引共用的供应商边界。 */
public interface Inference {
    record Message(String role, String content) {}
    record Reply(String text, long tokens) {}

    List<String> models();
    String embeddingModel();
    List<float[]> embed(List<String> inputs);
    Reply complete(String model, List<Message> messages);
}
