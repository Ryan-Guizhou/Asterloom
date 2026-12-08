<div align="center">

![Asterloom 星织 — 编织智能，创造无限可能](docs/brand/banner.svg)

**统一 Agent 研发与运行平台。**

简体中文 | [English](README.en.md) · [快速开始](QUICKSTART.md) · [路线图](ROADMAP.md) · [技术设计](docs/design/Agent-Platform-V1-Complete-Design.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-6366F1)](LICENSE)

</div>

<!-- doc-section:overview -->
## 项目介绍

Asterloom（星织）是面向 AI 应用开发者与企业研发团队的开源、可私有化 Agent 研发平台。项目旨在通过统一运行时连接模型、知识、记忆、技能与工具，使开发者无需重复建设底层基础设施，就能构建自主智能体、确定性工作流和以证据为基础的智能应用。

**一个智能内核，多种运行模式，融入每一个工作空间。**

> **研发状态 — S0 / 工程初始化。** 仓库已包含 Maven 多模块工程、Spring Boot 启动与健康检查、Vue Client/Studio 页面骨架及 Vue Flow 渲染示例。产品目标为 1.0.0，工程版本为 `1.0.0-SNAPSHOT`。实际模型对话、Agent 执行、RAG、应用发布与工作空间认证尚未实现。CLI 和 IDE 客户端属于后续产品方向，目前不可安装使用。

<!-- doc-section:story -->
## 为什么叫 Asterloom？

Asterloom 由 *Aster*（星辰）与 *Loom*（织机）组成。每一颗星辰都独自发光，星辰之间的连接却能形成指引人们探索未知的星座。智能亦如此：模型提供推理能力，知识提供证据，记忆延续上下文，技能沉淀专业经验，工具赋予行动能力。Asterloom 希望将这些独立能力编织成一个有序的智能系统。

Logo 的中心星核代表共享运行时，交织的轨道代表编排与上下文，轨道节点代表可复用能力。**编织智能，创造无限可能。**

我们坚持智能可组合、统一运行时、开放生态、上下文与证据优先、可控自主性，以及跨客户端复用的设计理念。

<!-- doc-section:capabilities -->
## 产品方向

以下是 **1.0.0 设计目标**，并非已实现的功能清单。

| 能力 | 目标 |
| --- | --- |
| Chat / Auto | 多轮交互、知识检索与意图路由 |
| Plan | 目标澄清、可编辑计划与任务拆解 |
| Agent | 动态 ReAct、能力选择、任务委派、审批与验证 |
| Workflow / Chatflow | 可视化图编排、确定性执行与会话工作流 |
| RAG | 多源入库、版本化索引、查询改写与拆解、多路召回、融合、重排及授权证据 |
| Intelligence | 模型抽象、提示词与上下文工程、记忆及项目规则（AGENTS.md、AGENT.md、CLAUDE.md、CLOUD.md） |
| Extensions | Skill、MCP、Tool、受控执行与能力复用 |
| Governance | 空间权限、人工审批、执行追踪、评测与审核后的反馈沉淀 |

AI Client 面向已发布应用的使用与智能体协作，Studio 面向应用设计、调试、评测和发布。Workflow、Chatflow 与 Agent 共用运行基础设施，同时保持确定性图执行和动态 ReAct 的各自语义。具体范围见[路线图](ROADMAP.md)，证据优先的知识检索流程见 [RAG 设计图](docs/design/assets/rag-evidence.svg)。

<!-- doc-section:quick-start -->
## 快速开始

逐步操作、可选数据库和常见问题见 [QUICKSTART.md](QUICKSTART.md)。以下命令依据仓库现有构建与配置编写，用于启动初始化工程，而非完整的 AI 应用。

**环境要求：** JDK 21、Maven 3.9.x、Node.js 22.12 及以上且属于 22.x、npm。默认 `local` Profile 不需要模型密钥、数据库、Redis、Nacos 或 Docker。

克隆仓库：
```bash
git clone https://github.com/Ryan-Guizhou/Asterloom.git
cd Asterloom
```

在仓库根目录构建并启动后端：
```bash
mvn -B -ntp clean verify
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

访问[健康检查地址](http://127.0.0.1:8080/actuator/health)，预期响应为 `{"status":"UP"}`。保持后端运行。

另开终端，在仓库根目录执行：
```bash
cd asterloom-ui
npm ci
npm run dev
```

访问 [http://127.0.0.1:5173/](http://127.0.0.1:5173/)，在 AI Client（`/#/client`）和 Studio（`/#/studio`）之间切换。界面展示后端健康状态和可拖拽示例图，不调用模型或执行工作流。若修改后端端口，同步调整 [vite.config.ts](asterloom-ui/vite.config.ts) 的代理配置。若任一默认端口被占用，先关闭占用进程或调整对应配置。

### 前后端一体化打包（可选）

启动一体化应用前先停止原后端进程。在仓库根目录执行：
```bash
cd asterloom-ui
npm ci
npm run build
cd ..
mvn -B -ntp -Pweb-assets -pl asterloom-server -am clean package
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

访问 [http://127.0.0.1:8080/](http://127.0.0.1:8080/)。界面通过 hash 路由保留两个入口。

<!-- doc-section:architecture -->
## 技术架构

下图展示的是**目标逻辑架构**，不是已部署服务或已实现接口。虚线表示后续客户端/API 接入及横切治理关系。当前后端为一个模块化 Spring Boot 进程，而非微服务系统。

```mermaid
flowchart TB
    Web["Web: AI Client / Studio"]
    Later["Future: CLI / IDE"]
    API["Published application API / MCP (target)"]
    Entry["Server: REST / SSE"]
    Runtime["Runtime: Chat / Plan / Agent / Workflow"]
    Intel["Intelligence: Model / Prompt / Context / Memory / Rules"]
    RAG["Knowledge: RAG / Evidence"]
    Ext["Extension: Skills / MCP / Tools"]
    Platform["Platform: Workspace / Permissions / Release"]
    Quality["Quality: Trace / Evaluation"]
    Web --> Entry
    Later -.-> Entry
    API -.-> Entry
    Entry --> Runtime
    Runtime --> Intel
    Runtime --> RAG
    Runtime --> Ext
    Platform -.-> Entry
    Platform -.-> Runtime
    Quality -.-> Runtime
```

六个领域模块编译依赖 `asterloom-common`，彼此不依赖，由 `asterloom-server` 统一装配。现有 POM 结构遵循这些边界。

| 模块 | 职责（未特别说明时为设计目标） |
| --- | --- |
| [asterloom-common](asterloom-common/) | 共享契约、值对象与错误 |
| [asterloom-platform](asterloom-platform/) | 账号、空间、权限、应用、发布、凭证与文件元数据 |
| [asterloom-intelligence](asterloom-intelligence/) | 模型、提示词、意图、上下文、记忆与规则 |
| [asterloom-knowledge](asterloom-knowledge/) | 入库、索引、检索、证据与引用 |
| [asterloom-extension](asterloom-extension/) | Tool、Skill、MCP、插件、市场与沙箱 |
| [asterloom-runtime](asterloom-runtime/) | 会话、运行、规划、ReAct、委派、Workflow 与 Chatflow |
| [asterloom-quality](asterloom-quality/) | 评测、追踪、反馈与经验复用 |
| [asterloom-server](asterloom-server/) | 唯一可执行 Spring Boot 模块；装配、REST 与 SSE 边界 |
| [asterloom-ui](asterloom-ui/) | Vue 3 Client 与 Studio |
| [deploy](deploy/) | 可选本地 PostgreSQL 基础设施 |
| [docs](docs/) | 设计、流程图、路线图及品牌资源 |

[详细架构](docs/design/assets/architecture.svg) · [模块依赖](docs/design/assets/flows/07-module-dependencies.svg) · [1.0.0 技术设计](docs/design/Agent-Platform-V1-Complete-Design.md)

<!-- doc-section:ecosystem -->
## 产品生态

| 产品 | 范围 |
| --- | --- |
| Asterloom Client | Web AI Client 骨架已存在；智能交互规划中 |
| Asterloom Studio | Web Studio 骨架与画布示例已存在；应用构建与发布规划中 |
| Asterloom Runtime | Maven 模块已存在；共享执行引擎规划中 |
| Asterloom Hub | 规划中的 Studio 能力登记与扩展市场 |
| Asterloom CLI | 后续命令行客户端 |
| Asterloom for IntelliJ IDEA / VS Code | 后续 IDE 插件 |
| Asterloom SDK | 后续面向开发者的集成工具包 |

目标是在不同客户端间复用应用定义、权限与运行时能力。CLI、IDE、SDK 的接口、认证、本地执行边界和交付排期需独立评审，不纳入当前 1.0.0 交付承诺。

<!-- doc-section:configuration -->
## 配置与可选 PostgreSQL

技术版本由 [pom.xml](pom.xml) 和 [package.json](asterloom-ui/package.json) 管理。引入可选依赖不代表对应集成已完成。

| 组件 | 配置版本 |
| --- | --- |
| Java / Maven | JDK 21 · Maven 3.9.x |
| Spring Boot | 3.5.15 |
| Spring AI | 1.1.8 |
| Spring AI Alibaba | 1.1.2.2 · Extensions BOM 1.1.2.3 |
| Sa-Token | 1.46.0 (auth-spike) |
| Node.js | 22.12+ (&lt; 23) |
| Vue / Vite / Vue Flow | 3.5.24 / 7.2.2 / 1.48.2 |
| TypeScript | 5.9.3 |
| PostgreSQL / pgvector | 16 · pgvector/pgvector:pg16 |

| 环境变量 | 默认值 / 选项 | 说明 |
| --- | --- | --- |
| `AGENT_BIND_ADDRESS` | `127.0.0.1` | 仅绑定本地 |
| `AGENT_PORT` | `8080` | 后端 HTTP 端口 |
| `SPRING_PROFILES_ACTIVE` | `local` / `postgres` | 二选一，默认 local |
| `AGENT_DB_URL` | `jdbc:postgresql://127.0.0.1:5432/asterloom` | 仅 postgres Profile |
| `AGENT_DB_USER` | `asterloom` | 仅 postgres Profile |
| `AGENT_DB_PASSWORD` | — | postgres 必填，无默认值 |

PostgreSQL 为可选依赖，使用 Docker、Compose v2 与仓库中的 [compose.yml](deploy/compose.yml)。

在仓库根目录复制环境配置模板（Bash）：
```bash
cd deploy
cp .env.example .env
```

Windows PowerShell：
```powershell
cd deploy
Copy-Item .env.example .env
```

**启动 Compose 前**，编辑 `deploy/.env`，设置独立的本地 `AGENT_DB_PASSWORD`，不要提交该文件。在 `deploy/` 执行：
```bash
docker compose up -d
```

PostgreSQL 绑定 `127.0.0.1:5432`。停止 local Profile 的后端，回到仓库根目录，单独为 Java 进程设置密码（Compose 不会将 .env 自动导出到当前终端）。将占位符替换为同一个本地密码。Bash：
```bash
export SPRING_PROFILES_ACTIVE=postgres
export AGENT_DB_PASSWORD='<your-local-password>'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Windows PowerShell：
```powershell
$env:SPRING_PROFILES_ACTIVE = 'postgres'
$env:AGENT_DB_PASSWORD = '<your-local-password>'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

首个 Flyway 迁移仅启用 `vector` 扩展，业务表尚未建立。若自定义数据库名或用户，同步设置 `AGENT_DB_URL` 和 `AGENT_DB_USER`。不要同时启用 `local` 与 `postgres`。

### 可选 Maven Profile

| Profile | 用途 |
| --- | --- |
| `graph-spike` | Alibaba Agent Framework 与 Graph Core |
| `dashscope-spike` | DashScope 模型库 |
| `document-parsers` | PDF、Tika 与网页解析 |
| `auth-spike` | Sa-Token Boot 3 Starter |
| `web-assets` | 将构建后的 UI 打入服务端 JAR |

<!-- doc-section:development -->
## 开发与贡献

- 先阅读 [AGENTS.md](AGENTS.md)、[路线图](ROADMAP.md) 和 [1.0.0 技术设计](docs/design/Agent-Platform-V1-Complete-Design.md)。
- 一个独立需求对应一个 Issue 与一个 PR，通过仓库评审流程合并，确保实现与文档一致。
- 后端使用快速开始中的 Maven 命令验证。前端在仓库根目录执行：

```bash
cd asterloom-ui
npm ci
npm run build
```

- [CI 工作流](.github/workflows/ci.yml) 校验后端多模块构建与前端构建。修改 Maven Profile 后，同时验证该 Profile 和默认构建；修改 PostgreSQL 表结构后，使用 postgres Profile 验证真实迁移。
- 保持 [README.md](README.md)、[README.en.md](README.en.md) 与 [ROADMAP.md](ROADMAP.md) 同步。健康检查不能证明智能体功能可用。

<!-- doc-section:license -->
## 许可证

[MIT License](LICENSE)。
