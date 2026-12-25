# Asterloom

当前目标 v1.0.0。v1.0.0～v1.4.0 的业务范围以 [ROADMAP](ROADMAP.md)、[设计索引](docs/README.md) 和[决策记录](docs/ARCHITECTURE.md)为准。按版本正文领取任务。设计待用户评审，本轮未授权业务研发。README.md 中文、README.en.md 英文，与 QUICKSTART、路线图和变更记录同步。

Java 21、UTF-8、构造器注入、中文业务注释、英文日志与错误、具名类型。参考 Peach 的 DO、DTO、QO、VO、DAO 与 XML 约定。采用 PostgreSQL 单 Schema、snake_case、UUID、timestamptz/UTC。详见[研发规范](docs/ARCHITECTURE.md)。

## 模块

保留单服务 asterloom-server，已调整为 17 个非聚合模块，见[模块规划](docs/ARCHITECTURE.md)。跨领域契约归 contracts，禁止直接访问其他领域 DAO。不要增加空实现、伪造业务响应、无用 SPI 或多余适配层。无 Nacos、内部 Feign 或独立业务进程。根 POM 管版本，内部使用 `${revision}`，先查有效依赖树，Spring AI 保持 1.x。Spring AI Alibaba 优先，AgentScope 按验证结果引入。

## 业务约束

- 用户与空间隔离，个人会话和授权默认私有。凭证来自环境变量或 deploy/.env，禁止提交密钥、生成物或敏感日志。默认仅绑定 127.0.0.1。
- 自研 RAGFlow，知识域负责入库、检索、原文证据、授权文件和治理。简单检索不强制生成调用。固定准备采用责任链，逐轮上下文和双 Pipeline 受控。
- AgentFlow 即可视化 Workflow。JSON DSL、外层 DAG、受控循环，优先 Graph。Agent 优先 Framework，两者共用执行基础设施且不重复自动调用工具。副作用逐次授权，结果未知先核对。
- 首次 clean 前核对[历史迁移](docs/ARCHITECTURE.md#section-8)。设计 SQL 不能直接进入生产迁移。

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
