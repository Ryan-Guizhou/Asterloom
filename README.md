<div align="center">

![Asterloom 星织 — 编织智能，创造无限可能](docs/brand/banner.svg)

**统一 Agent 研发与运行平台。**

简体中文 | [English](README.en.md) · [快速开始](QUICKSTART.md) · [路线图](ROADMAP.md) · [技术设计](docs/versions/v1.0.0/README.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-6366F1)](LICENSE)

</div>

<!-- doc-section:overview -->
## 项目介绍

Asterloom（星织）是面向 AI 应用开发者与企业研发团队的开源、可私有化 Agent 研发平台。项目旨在通过统一运行时连接模型、知识、记忆、技能与工具，使开发者无需重复建设底层基础设施，就能构建自主智能体、确定性工作流和以证据为基础的智能应用。

**一个智能内核，多种运行模式，融入每一个工作空间。**

<!-- doc-section:story -->
## 为什么叫 Asterloom？

Asterloom 由 *Aster*（星辰）与 *Loom*（织机）组成。每一颗星辰都独自发光，星辰之间的连接却能形成指引人们探索未知的星座。智能亦如此：模型提供推理能力，知识提供证据，记忆延续上下文，技能沉淀专业经验，工具赋予行动能力。Asterloom 希望将这些独立能力编织成一个有序的智能系统。

Logo 的中心星核代表共享运行时，交织的轨道代表编排与上下文，轨道节点代表可复用能力。**编织智能，创造无限可能。**

我们坚持智能可组合、统一运行时、开放生态、上下文与证据优先、可控自主性，以及跨客户端复用的设计理念。

<!-- doc-section:capabilities -->
## 产品方向

**当前仓库**包含单一 Spring Boot 入口、健康检查、Vue 双入口骨架和可选 PostgreSQL + pgvector。五版设计均待评审，业务能力尚未交付。

| 设计 | 范围 |
|---|---|
| [1.0 Foundation](docs/versions/v1.0.0/README.md) | 用户与空间、Agent、文件安全、自研 RAGFlow 可视化入库与检索双流水线 |
| [1.1 AgentFlow](docs/versions/v1.1.0/README.md) | 可视化工作流、Prompt、上下文工程与多模态 |
| [1.2 Ecosystem](docs/versions/v1.2.0/README.md) | Skill、MCP、连接器与市场 |
| [1.3 Autonomous](docs/versions/v1.3.0/README.md) | 计划编辑、委派、任务恢复和记忆 |
| [1.4 Intelligence](docs/versions/v1.4.0/README.md) | 评测、经验、观测与可选 Peach SSO |

[设计导航](docs/README.md) · [路线图](ROADMAP.md)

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

Java 21 模块化单体，唯一入口 asterloom-server。当前已拆分为[17 个非聚合模块](docs/ARCHITECTURE.md)。目标采用 PostgreSQL 单 Schema、用户和空间隔离、Docker Compose 交付。AgentFlow 即可视化工作流，ChatFlow 为同一引擎的会话模式。[统一运行时](docs/ARCHITECTURE.md)

<!-- doc-section:ecosystem -->
## 产品生态

Client、Studio 和规划中的开放接口共享发布快照与授权。Java SDK 从 1.1 开始交付。当前 Compose 仅启动 PostgreSQL。清理旧工作目录前先读[历史迁移注意事项](docs/ARCHITECTURE.md#section-8)。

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

- 先阅读 [AGENTS.md](AGENTS.md)、[路线图](ROADMAP.md) 和 [1.0.0 技术设计](docs/versions/v1.0.0/README.md)。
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
