# Asterloom

[English](README.md) | 简体中文

Asterloom 是面向 AI 应用开发者和企业研发、IT 团队的可私有化智能体平台。用同一套运行时和可复用资源，构建自主 Agent、确定性工作流，以及以证据为基础的知识应用。

**版本：** 1.0.0（`1.0.0-SNAPSHOT`）。产品范围见[路线图](docs/roadmap_zh-CN.md)，详细设计见 [Agent Platform V3](docs/design/Agent-Platform-V3-Complete-Design.md)。

## 产品

| 领域 | 1.0.0 |
| --- | --- |
| AI Client | Auto、Chat、Plan、Agent；工作流入口、附件与引用 |
| Studio | Agent、Workflow、Chatflow；Vue Flow 画布；应用版本与发布 |
| 智能 | 模型路由、提示词、意图、上下文、记忆与项目规则 |
| 知识 | 入库与检索、多源同步、证据、引用与文件定位 |
| 扩展 | Tool、Skill、MCP、市场与沙箱 |
| 运行时 | ReAct、规划、调度、多 Agent、检查点、审批与工作流执行 |
| 质量 | 评测、回放、追踪、反馈与经验复用 |
| 平台 | 账号、空间、权限、应用、发布、凭证与文件 |

两个入口共用登录会话和工作空间：AI Client 使用已发布应用，Studio 负责构建和运营。

## 架构

![架构](docs/design/assets/architecture.svg)

一个 Spring Boot 进程，八个后端 Maven 模块，一个带 Client 与 Studio 路由的 Vue 3 应用。六个领域模块只编译依赖 `asterloom-common`，彼此不依赖，由 `asterloom-server` 统一装配。仓库目录使用 `asterloom-*` 命名。

| 模块 | 职责 |
| --- | --- |
| `asterloom-common` | 共享契约、值对象与错误 |
| `asterloom-platform` | 账号、空间、权限、应用、发布、凭证与文件元数据 |
| `asterloom-intelligence` | 模型、提示词、意图、上下文、记忆与规则 |
| `asterloom-knowledge` | 数据源、解析、入库、索引、检索、证据与引用 |
| `asterloom-extension` | Tool、Skill、MCP、插件、市场与沙箱 |
| `asterloom-runtime` | 会话、运行、ReAct、规划、任务、委派、检查点、Workflow 与 Chatflow |
| `asterloom-quality` | 评测、追踪查询、反馈与经验 |
| `asterloom-server` | 启动、REST、SSE 与装配；唯一可执行的后端模块 |
| `asterloom-ui` | Vue 3、TypeScript、Client、Studio 与 Vue Flow |
| `deploy` / `docs` | 本地 PostgreSQL 与文档 |

[路线图](docs/roadmap_zh-CN.md) · [RAG](docs/design/assets/rag-evidence.svg) · [Client](docs/design/assets/client.svg) · [Studio](docs/design/assets/studio.svg)

## 环境

| 组件 | 版本 |
| --- | --- |
| Java / Maven | JDK 21，Maven 3.9.x |
| 工程 | `1.0.0-SNAPSHOT`，版本由根 `pom.xml` 的 `${revision}` 统一管理 |
| Spring Boot | 3.5.15 |
| Spring AI | 1.1.8 |
| Spring AI Alibaba | 1.1.2.2；Extensions BOM 1.1.2.3 |
| Sa-Token | 1.46.0 |
| 前端 | Node.js 22.12 及以上且属于 22.x、npm、Vue 3.5.24、Vite 7.2.2、Vue Flow 1.48.2 |
| 数据库 | PostgreSQL 16 与 pgvector；Docker Compose v2 |

默认 `local` Profile 启动时不需要模型 API Key、Redis、Nacos 或 Docker。依赖版本集中在根 POM。约定见[仓库说明](AGENTS.md)。

## 快速开始

在仓库根目录执行：

```bash
mvn -B -ntp clean verify
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

健康检查：`http://127.0.0.1:8080/actuator/health`。启动成功时返回 `{"status":"UP"}`。

在仓库根目录启动界面：

```bash
cd asterloom-ui
npm ci
npm run dev
```

打开 `http://127.0.0.1:5173/`，在 AI Client 和 Studio 之间切换。健康状态经 Vite 代理访问后端。后端端口变更时，同步修改 `asterloom-ui/vite.config.ts`。

要把界面打进同一个 JAR，先构建前端，再回到仓库根目录：

```bash
cd asterloom-ui
npm ci
npm run build
cd ..
mvn -B -ntp -Pweb-assets -pl asterloom-server -am clean package
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

打开 `http://127.0.0.1:8080/`。界面使用 hash 路由。

## 配置

| 配置 | 默认值 |
| --- | --- |
| `AGENT_BIND_ADDRESS` | `127.0.0.1` |
| `AGENT_PORT` | `8080` |
| `SPRING_PROFILES_ACTIVE` | 未设置时为 `local`；使用数据库时选 `postgres` |
| `AGENT_DB_URL` | `jdbc:postgresql://127.0.0.1:5432/asterloom`（`postgres` Profile） |
| `AGENT_DB_USER` | `asterloom`（`postgres` Profile） |
| `AGENT_DB_PASSWORD` | `postgres` Profile 必填 |

可选数据库，在 `deploy/` 目录执行：

```bash
cp .env.example .env
docker compose up -d
```

Windows PowerShell：

```powershell
Copy-Item .env.example .env
docker compose up -d
```

启动前在 `deploy/.env` 中填写 `AGENT_DB_PASSWORD`。Compose 将 PostgreSQL 发布在 `127.0.0.1:5432`。首个迁移会启用 `vector` 扩展。

| Maven Profile | 用途 |
| --- | --- |
| `graph-spike` | Alibaba Agent Framework 与 Graph Core |
| `dashscope-spike` | DashScope 模型库 |
| `document-parsers` | PDF、Tika 与网页解析 |
| `auth-spike` | Sa-Token Boot 3 Starter |
| `web-assets` | 将构建好的界面打进服务端 JAR |

默认构建使用 Spring AI 核心库。可选 Profile 把对应依赖加入构建。

## 开发

- [产品路线图](docs/roadmap_zh-CN.md)
- [详细设计](docs/design/Agent-Platform-V3-Complete-Design.md)
- [仓库说明](AGENTS.md)

```bash
mvn -B -ntp clean verify
```

前端在 `asterloom-ui` 目录执行：

```bash
npm ci
npm run build
```

`npm run build` 包含 TypeScript 检查。改了可选 Maven Profile 后，同时验证该 Profile 和默认构建。改了 PostgreSQL 结构后，用 `postgres` Profile 执行迁移。本文与 `README.md` 保持同步，两份路线图也保持同步。
