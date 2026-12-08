package com.peach.asterloom.server;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * 智能体平台唯一启动入口，统一装配各业务模块。
 * @Author Mr Shu
 * @Version 1.0.0
 * @CreateTime 2026/12/8 14:00
 */
@SpringBootApplication(scanBasePackages = "com.peach.asterloom")
public class AsterloomApplication {

    public static void main(String[] args) {
        SpringApplication.run(AsterloomApplication.class, args);
    }
}
