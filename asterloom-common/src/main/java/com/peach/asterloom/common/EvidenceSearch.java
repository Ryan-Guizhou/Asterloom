package com.peach.asterloom.common;

import java.util.List;
import java.util.UUID;

public interface EvidenceSearch {
    /** 原文位置使用零基 UTF-16 偏移。 */
    record Evidence(UUID documentId, String name, int position, String text) {}

    List<Evidence> search(String question);
}
