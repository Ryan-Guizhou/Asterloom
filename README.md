# Asterloom

English | [简体中文](README_zh-CN.md)

Asterloom is a self-hosted platform for AI application developers and enterprise engineering teams. One runtime and a shared set of resources are used to build autonomous agents, deterministic workflows, and knowledge applications grounded in evidence.

**Version:** 1.0.0 (`1.0.0-SNAPSHOT`). Product scope is recorded in the [roadmap](docs/roadmap.md). The detailed design is in [Agent Platform V3](docs/design/Agent-Platform-V3-Complete-Design.md).

## Product

| Area | 1.0.0 |
| --- | --- |
| AI Client | Auto, Chat, Plan, and Agent; workflow entry, attachments, and citations |
| Studio | Agent, Workflow, and Chatflow; Vue Flow canvas; application versions and release |
| Intelligence | Model routing, prompts, intent, context, memory, and project rules |
| Knowledge | Ingestion and retrieval, multi-source sync, evidence, citation, and file references |
| Extension | Tool, Skill, MCP, marketplace, and sandbox |
| Runtime | ReAct, planning, scheduling, multi-agent, checkpoint, approval, and workflow execution |
| Quality | Evaluation, replay, trace, feedback, and experience reuse |
| Platform | Account, workspace, permission, application, release, credentials, and files |

Two entries share one sign-in session and one workspace: AI Client for using published applications, Studio for building and operating them.

## Architecture

![Architecture](docs/design/assets/architecture.svg)

One Spring Boot process, eight backend Maven modules, and one Vue 3 application with Client and Studio routes. The six domain modules compile against `asterloom-common` and do not depend on each other. `asterloom-server` composes them. Repository directories use the `asterloom-*` names.

| Module | Responsibility |
| --- | --- |
| `asterloom-common` | Shared contracts, value objects, and errors |
| `asterloom-platform` | Account, workspace, permission, application, release, credentials, and file metadata |
| `asterloom-intelligence` | Model, prompt, intent, context, memory, and rules |
| `asterloom-knowledge` | Source, parser, ingestion, index, retrieval, evidence, and citation |
| `asterloom-extension` | Tool, Skill, MCP, plugin, marketplace, and sandbox |
| `asterloom-runtime` | Session, run, ReAct, planning, task, delegation, checkpoint, Workflow, and Chatflow |
| `asterloom-quality` | Evaluation, trace query, feedback, and experience |
| `asterloom-server` | Boot, REST, SSE, and composition; the only executable backend module |
| `asterloom-ui` | Vue 3, TypeScript, Client, Studio, and Vue Flow |
| `deploy` / `docs` | Local PostgreSQL and documentation |

[Roadmap](docs/roadmap.md) · [RAG](docs/design/assets/rag-evidence.svg) · [Client](docs/design/assets/client.svg) · [Studio](docs/design/assets/studio.svg)

## Requirements

| Component | Version |
| --- | --- |
| Java / Maven | JDK 21, Maven 3.9.x |
| Application | `1.0.0-SNAPSHOT`, `${revision}` in the root `pom.xml` |
| Spring Boot | 3.5.15 |
| Spring AI | 1.1.8 |
| Spring AI Alibaba | 1.1.2.2; Extensions BOM 1.1.2.3 |
| Sa-Token | 1.46.0 |
| Frontend | Node.js 22.12+ on the 22.x line, npm, Vue 3.5.24, Vite 7.2.2, Vue Flow 1.48.2 |
| Database | PostgreSQL 16 with pgvector; Docker Compose v2 |

The default local profile starts without a model API key, Redis, Nacos, or Docker. Dependency versions live in the root POM. See [repository instructions](AGENTS.md).

## Quick start

From the repository root:

```bash
mvn -B -ntp clean verify
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Health check: `http://127.0.0.1:8080/actuator/health`. A successful start returns `{"status":"UP"}`.

Start the UI from the repository root:

```bash
cd asterloom-ui
npm ci
npm run dev
```

Open `http://127.0.0.1:5173/` and switch between AI Client and Studio. The health indicator uses the Vite proxy. If the backend port changes, update `asterloom-ui/vite.config.ts`.

To serve the UI from the same JAR, build the frontend first, then return to the repository root:

```bash
cd asterloom-ui
npm ci
npm run build
cd ..
mvn -B -ntp -Pweb-assets -pl asterloom-server -am clean package
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Open `http://127.0.0.1:8080/`. The UI uses hash routing.

## Configuration

| Setting | Default |
| --- | --- |
| `AGENT_BIND_ADDRESS` | `127.0.0.1` |
| `AGENT_PORT` | `8080` |
| `SPRING_PROFILES_ACTIVE` | `local` when unset; use `postgres` for the database |
| `AGENT_DB_URL` | `jdbc:postgresql://127.0.0.1:5432/asterloom` (`postgres` profile) |
| `AGENT_DB_USER` | `asterloom` (`postgres` profile) |
| `AGENT_DB_PASSWORD` | Required for the `postgres` profile |

Optional database, from `deploy/`:

```bash
cp .env.example .env
docker compose up -d
```

On Windows PowerShell:

```powershell
Copy-Item .env.example .env
docker compose up -d
```

Set `AGENT_DB_PASSWORD` in `deploy/.env` before starting. Compose publishes PostgreSQL on `127.0.0.1:5432`. The first migration enables the `vector` extension.

| Maven profile | Purpose |
| --- | --- |
| `graph-spike` | Alibaba Agent Framework and Graph Core |
| `dashscope-spike` | DashScope model library |
| `document-parsers` | PDF, Tika, and webpage parsers |
| `auth-spike` | Sa-Token Boot 3 starter |
| `web-assets` | Package the built UI into the server JAR |

The default build uses Spring AI core libraries. Optional profiles add those dependencies to the build.

## Development

- [Product roadmap](docs/roadmap.md)
- [Detailed design](docs/design/Agent-Platform-V3-Complete-Design.md)
- [Repository instructions](AGENTS.md)

```bash
mvn -B -ntp clean verify
```

Frontend, from `asterloom-ui`:

```bash
npm ci
npm run build
```

`npm run build` includes the TypeScript check. After changing an optional Maven profile, verify that profile and the default build. After changing the PostgreSQL schema, run the migration with the `postgres` profile. Keep this file and `README_zh-CN.md` in sync, and keep the roadmap pair in sync.
