# Asterloom 路线图

> 星织 — 编织智能，创造无限可能
>
> 统一 Agent 研发与运行平台
>
> 当前版本：**v1.0.0**（规划中）

产品版本以本文为准。v1.0.0 是当前这一版的完整范围；新的产品能力在确定后追加为后续版本。正式需求与验收见 [PRD](docs/design/PRD-Asterloom.md)，执行机制及分布式演进见 [统一运行时设计](docs/design/Unified-Runtime-Design.md)，详细设计见 [Asterloom 1.0.0 设计](docs/design/Agent-Platform-V1-Complete-Design.md)。

---

## 路线图总览

| 版本 | 状态 | 目标 |
| --- | --- | --- |
| v1.0.0 | 规划中 | 首个完整版本：双入口、统一运行时、证据优先的知识引擎、扩展生态与质量闭环 |
| 后续版本 | 待定 | 在 v1.0.0 稳定后，按实际场景追加新能力 |

---

## v1.0.0：统一运行时与证据优先知识引擎

个人私有版已接入单用户登录、模型选择、历史会话、文档入库、混合检索、引用、顺序工作流发布及运行追踪。部署见 [快速开始](QUICKSTART.md)。下列规划覆盖完整平台，已实现的子集以个人版说明为准。下表中「已接入」表示模块、启动或页面骨架已经在仓库中；「规划中」表示属于 v1.0.0 的产品能力，尚待实现。

### 架构与工程

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| Maven 多模块 | 已接入 | `asterloom-common` → 六个领域模块 → `asterloom-server`。领域模块之间不互相依赖 |
| 启动与健康检查 | 已接入 | `asterloom-server` 是唯一 Spring Boot 入口，默认绑定 `127.0.0.1:8080` |
| Web 双入口 | 已接入 | `asterloom-ui` 提供 AI Client 与 Studio 路由，Studio 含顺序工作流预览 |
| 数据基线 | 已接入 | PostgreSQL 16 + pgvector；`deploy/compose.yml`；Flyway 启用 `vector` 扩展 |
| 依赖边界 | 已接入 | 版本集中在根 POM；Spring Boot 3.5、Spring AI 1.1、Spring AI Alibaba 1.1 |

### AI Client

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 对话与模式 | 规划中 | Auto、Chat、Plan、Agent，以及已发布 Workflow / Chatflow 入口 |
| 输入助手 | 规划中 | 补全、模板、资源提及、附件、提示词优化 |
| 运行反馈 | 规划中 | 流式回答、引用、计划卡、审批卡、文件卡；长任务可离开页面后恢复 |

### Studio

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 应用生命周期 | 规划中 | 配置、调试、评测、运行记录、版本与发布 |
| Workflow / Chatflow | 规划中 | Vue Flow 画布、草稿与发布隔离、变量映射、失败定位 |
| 资源与市场 | 规划中 | 模型、提示词、知识、记忆、Skill、MCP 与安装授权 |
| 空间治理 | 规划中 | 成员、权限、凭证、配额与审计 |

### 智能、知识与扩展

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 模型与提示词 | 规划中 | 模型网关、用量、模板、变量、补全与优化 |
| 意图与上下文 | 规划中 | 意图、槽位、澄清、路由、上下文组装与记忆 |
| 项目规则 | 规划中 | 兼容 `AGENTS.md`、`AGENT.md`、`CLAUDE.md`、`CLOUD.md` |
| 知识引擎 | 规划中 | 多源入库、版本化索引、混合检索、证据、引用和授权文件 |
| Tool / Skill / MCP | 规划中 | 统一能力登记、市场安装与沙箱执行 |

### 运行时与质量

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 统一 Run | 规划中 | 会话、步骤、预算、审批、取消与恢复 |
| Agent | 规划中 | ReAct、可编辑计划、任务拆分和多 Agent 委派 |
| Workflow | 规划中 | JSON DSL、外层 DAG、受控循环子图，优先 Graph；与 Agent 共用执行基础设施 |
| 执行机制 | 规划中 | 固定准备责任链、逐轮 Context Pipeline、Agent Framework、Graph 与持久化 Worker 各自负责；兼容性验证后启用 |
| 质量闭环 | 规划中 | 评测、追踪、回放；反馈经审核后沉淀为经验 |

### v1.0.0 数据与部署

| 内容 | 说明 |
| --- | --- |
| 本地数据库 | [deploy/compose.yml](deploy/compose.yml)，库名与用户名为 `asterloom` |
| 已有迁移 | [V1__enable_pgvector.sql](asterloom-server/src/main/resources/db/migration/V1__enable_pgvector.sql) 只启用 `vector` 扩展 |
| 业务表 | 随对应能力的评审加入 Flyway，不在本文件预写未评审的 DDL |
| 运行形态 | 一个 Spring Boot 进程加 Vue 3；不拆微服务，不引入 Nacos 或内部 Feign |

设计文档第 18 节的 S0–S6 是 v1.0.0 内部的实施顺序，不单独成为产品版本。

---

## 后续版本

v1.0.0 交付并稳定之后，新能力写在这里，每个版本使用自己的标题。候选演进：基于 peach-cloud 的五类服务拆分、独立 Worker、可信业务 Agent Client Starter/gRPC；须有真实负载、安全或跨网络需求并独立评审，不属于 v1.0.0 交付承诺。

---

## 不在 v1.0.0 内

- 训练基础模型。平台负责模型接入、编排与治理。
- 运行时任意加载 JAR，或为了拆分而把后端做成微服务。
- 通用 BPM、ETL、计费分成。
- 无边界的自我授权，以及未经审核的自我修改。
- 原生桌面控制或浏览器自动化。需要时通过受控插件扩展。
- CLI、IDE 插件和 SDK。它们复用同一运行时，但接口和排期单独评审，不计入本版交付。

## 贡献方式

实现本版能力时，保持模块边界、补上对应测试，并让 README 与本文一致。仓库约定见 [AGENTS.md](AGENTS.md)。
