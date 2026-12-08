package com.peach.asterloom.server;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * 验证默认本地启动无需数据库或模型密钥，且健康检查能够正常响应。
 * @Author Mr Shu
 * @Version 1.0.0
 * @CreateTime 2026/12/8 14:00
 */
@AutoConfigureMockMvc
@ActiveProfiles("local")
@SpringBootTest(classes = AsterloomApplication.class)
class AgentPlatformApplicationTest {

    private final MockMvc mockMvc;

    @Autowired
    AgentPlatformApplicationTest(MockMvc mockMvc) {
        this.mockMvc = mockMvc;
    }

    @Test
    void shouldExposeHealthWithoutExternalServices() throws Exception {
        mockMvc.perform(get("/actuator/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));
    }
}
