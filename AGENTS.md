# Asterloom

当前产品版本为 1.0.0。需求与验收见 [PRD](docs/design/PRD-Asterloom.md)，运行时契约见 [统一运行时设计](docs/design/Unified-Runtime-Design.md)，详细设计见 [Asterloom 1.0.0](docs/design/Agent-Platform-V1-Complete-Design.md)，版本范围见 [路线图](ROADMAP.md)。新能力追加到路线图的后续版本。中文说明放在 `README.md`，英文说明放在 `README.en.md`，两份 README、`QUICKSTART.md` 与路线图保持同步。

这是 Asterloom 仓库，沿用适用的 Peach Java 约定：Java 21、有意义的中文注释、英文日志和错误信息、具名类型、构造器注入、UTF-8、一致的 XML。数据使用 PostgreSQL snake_case、UUID 和 timestamptz/UTC。不引入 Nacos、内部 Feign，也不把服务拆成多个进程。

## 模块

后端保持八个 Maven 模块。只有 `asterloom-server` 是 Spring Boot 入口。六个领域模块之间只通过 `asterloom-common` 中的契约协作，由 `asterloom-server` 装配，不跨模块直接访问 DAO。

`asterloom-common` 只放确实跨域的契约和值对象。在有明确用例之前，不增加空接口、空实现、伪造的业务响应、多余适配层或随意的 SPI。

依赖版本放在根 POM。内部构件使用 `${revision}`。引入新库前先看有效依赖树。Spring AI 保持在 1.x，不与 2.x 混用。

## 领域约束

-   密钥、密码和 API Key 放在环境变量或 `deploy/.env`。不提交 `.env`、密钥、生成物或含敏感信息的日志。
-   服务默认绑定 `127.0.0.1`。
-   `asterloom-knowledge` 负责入库、检索、证据、引用和治理。检索返回原文证据和经过授权的文件引用。简单检索不额外强制调用大模型。Agent 和 Workflow 使用同一套检索契约。
-   固定准备使用责任链，逐轮上下文和 RAG 使用受控 Pipeline；Workflow 使用 JSON DSL + 外层 DAG + 受控循环，优先复用 Graph；Agent 优先复用 Framework，均以阶段验证为准。Workflow 与 Agent 共用执行基础设施。图执行保持确定，ReAct 保持动态，两者不同时各跑一套自动工具循环。外部副作用需要明确授权，并处理结果未知的情况。

## 验证

在仓库根目录执行：

```bash
mvn -B -ntp clean verify
```

修改前端时，在 `asterloom-ui` 执行：

```bash
npm ci
npm run build
```

修改可选 Maven Profile 时，验证该 Profile 和默认构建。修改 PostgreSQL 结构时，使用 `postgres` Profile 执行真实迁移。无法运行的检查要写明原因。健康检查只说明进程已启动。
