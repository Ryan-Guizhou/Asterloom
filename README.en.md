<div align="center">

![Asterloom — Weave Intelligence. Create Possibilities.](docs/brand/banner.svg)

**A unified agent development and runtime platform.**

[简体中文](README.md) | English · [Quick start](QUICKSTART.md) · [Roadmap](ROADMAP.md) · [Design](docs/design/Agent-Platform-V1-Complete-Design.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-6366F1)](LICENSE)

</div>

<!-- doc-section:overview -->
## Overview

Asterloom is an open-source, self-hosted agent development platform for AI application developers and enterprise engineering teams. Its goal is to connect models, knowledge, memory, skills and tools through a shared runtime so developers can create autonomous agents, deterministic workflows and evidence-grounded applications without rebuilding the same infrastructure.

**One intelligent core. Multiple execution modes. Every workspace.**

> **Development status — S0 / project initialization.** The Maven reactor, Spring Boot startup and health endpoint, Vue Client/Studio shell and Vue Flow rendering example are in the repository. The product target is 1.0.0; the build version is `1.0.0-SNAPSHOT`. Actual model conversations, agent execution, RAG, application publishing and workspace authentication are not implemented yet. CLI and IDE clients are future product directions, not installed clients.

<!-- doc-section:story -->
## Why Asterloom?

The name combines *Aster* (star) and *Loom* (a weaving instrument). Individual stars shine on their own, but their connections form constellations that help people navigate the unknown. Likewise, a model can reason, knowledge provides evidence, memory preserves context, skills encode expertise, and tools enable action. Asterloom aims to weave these independent capabilities into a coherent intelligent system.

The star at the center of the logo represents the shared runtime; intersecting ribbons represent orchestration and context; orbiting nodes represent reusable capabilities. **Weave Intelligence. Create Possibilities.**

Our design principles are composability, a unified runtime, an open ecosystem, context and evidence first, controlled autonomy, and reuse across clients.

<!-- doc-section:capabilities -->
## Product direction

The following capabilities are **design targets for 1.0.0**, not a release checklist of implemented features.

| Capability | Target |
| --- | --- |
| Chat / Auto | Conversational interaction, retrieval and intent-based routing |
| Plan | Goal clarification, editable plans and task decomposition |
| Agent | Dynamic ReAct, capability selection, delegation, approval and verification |
| Workflow / Chatflow | Visual graph authoring, deterministic execution and conversational flows |
| RAG | Multi-source ingestion, versioned indexing, query rewriting/decomposition, multi-route recall, fusion, rerank and authorized evidence |
| Intelligence | Model abstraction, prompt and context engineering, memory and project rules (AGENTS.md, AGENT.md, CLAUDE.md, CLOUD.md) |
| Extensions | Skill, MCP and tools, controlled execution and capability reuse |
| Governance | Workspace permissions, human approval, execution traces, evaluation and reviewed feedback |

AI Client is intended for consuming published applications and collaborating with agents; Studio is for designing, debugging, evaluating and publishing them. Workflow and Chatflow share run infrastructure with Agent while retaining distinct deterministic graph and dynamic ReAct execution semantics. See the [roadmap](ROADMAP.md) for scope and the [RAG design diagram](docs/design/assets/rag-evidence.svg) for the evidence-first pipeline.

<!-- doc-section:quick-start -->
## Quick start

Step-by-step setup, the optional database and common problems are in [QUICKSTART.md](QUICKSTART.md). The commands below follow the checked-in build and configuration; they are for the initialization shell, not a functional AI application.

**Prerequisites:** JDK 21, Maven 3.9.x, Node.js 22.12+ on the 22.x line, npm. The default `local` profile does not require a model key, database, Redis, Nacos or Docker.

Clone the repository:
```bash
git clone https://github.com/Ryan-Guizhou/Asterloom.git
cd Asterloom
```

From the repository root, build and start the backend:
```bash
mvn -B -ntp clean verify
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Open [the health endpoint](http://127.0.0.1:8080/actuator/health). Expected response: `{"status":"UP"}`. Keep the backend running.

In another terminal, from the repository root:
```bash
cd asterloom-ui
npm ci
npm run dev
```

Open [http://127.0.0.1:5173/](http://127.0.0.1:5173/). Switch between AI Client (`/#/client`) and Studio (`/#/studio`). The UI shows backend health and a draggable sample graph; it does not invoke a model or execute a workflow. If you change the backend port, adjust the proxy in [vite.config.ts](asterloom-ui/vite.config.ts). If either default port is occupied, stop the conflicting process or adjust the corresponding configuration.

### Package the Web UI with the server (optional)

Stop the previous backend before launching the packaged application. From the repository root:
```bash
cd asterloom-ui
npm ci
npm run build
cd ..
mvn -B -ntp -Pweb-assets -pl asterloom-server -am clean package
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Open [http://127.0.0.1:8080/](http://127.0.0.1:8080/). Hash routing keeps both entry pages available.

<!-- doc-section:architecture -->
## Architecture

The diagram below describes the **target logical architecture**, not deployed services or currently implemented endpoints. Dotted arrows identify future client/API access and cross-cutting governance. The current backend is one modular Spring Boot process, not a microservice system.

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

The six domain modules compile against `asterloom-common`, not one another; `asterloom-server` composes them. The current POM structure follows these boundaries.

| Module | Responsibility (target unless noted) |
| --- | --- |
| [asterloom-common](asterloom-common/) | Shared contracts, value objects and errors |
| [asterloom-platform](asterloom-platform/) | Accounts, workspaces, permissions, applications, releases, credentials and file metadata |
| [asterloom-intelligence](asterloom-intelligence/) | Models, prompts, intent, context, memory and rules |
| [asterloom-knowledge](asterloom-knowledge/) | Ingestion, indexing, retrieval, evidence and citations |
| [asterloom-extension](asterloom-extension/) | Tools, Skills, MCP, plugins, marketplace and sandbox |
| [asterloom-runtime](asterloom-runtime/) | Sessions, runs, planning, ReAct, delegation, workflows and Chatflow |
| [asterloom-quality](asterloom-quality/) | Evaluation, tracing, feedback and experience reuse |
| [asterloom-server](asterloom-server/) | Only executable Spring Boot module; composition, REST and SSE boundary |
| [asterloom-ui](asterloom-ui/) | Vue 3 Client and Studio |
| [deploy](deploy/) | Optional local PostgreSQL infrastructure |
| [docs](docs/) | Design, diagrams, roadmap and brand assets |

[Detailed architecture](docs/design/assets/architecture.svg) · [Module dependencies](docs/design/assets/flows/07-module-dependencies.svg) · [1.0.0 design](docs/design/Agent-Platform-V1-Complete-Design.md)

<!-- doc-section:ecosystem -->
## Product ecosystem

| Product | Scope |
| --- | --- |
| Asterloom Client | Web AI Client shell exists; intelligent interaction planned |
| Asterloom Studio | Web Studio shell and canvas example exist; authoring and publishing planned |
| Asterloom Runtime | Maven module exists; shared execution engine planned |
| Asterloom Hub | Planned capability registry / marketplace in Studio |
| Asterloom CLI | Future command-line client |
| Asterloom for IntelliJ IDEA / VS Code | Future IDE extensions |
| Asterloom SDK | Future developer-facing integration toolkit |

The goal is to reuse application definitions, permissions and runtime capabilities across clients. CLI/IDE/SDK interfaces, authentication, local execution boundaries and delivery schedules require separate technical review. They are not part of the current 1.0.0 commitment.

<!-- doc-section:configuration -->
## Configuration and optional PostgreSQL

Pinned technology versions are defined in [pom.xml](pom.xml) and [package.json](asterloom-ui/package.json). Optional libraries are dependencies, not evidence of finished integrations.

| Component | Configured version |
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

| Environment variable | Default / options | Notes |
| --- | --- | --- |
| `AGENT_BIND_ADDRESS` | `127.0.0.1` | Local-only bind |
| `AGENT_PORT` | `8080` | Backend HTTP port |
| `SPRING_PROFILES_ACTIVE` | `local` / `postgres` | Choose one profile; default local |
| `AGENT_DB_URL` | `jdbc:postgresql://127.0.0.1:5432/asterloom` | Postgres profile only |
| `AGENT_DB_USER` | `asterloom` | Postgres profile only |
| `AGENT_DB_PASSWORD` | — | Required with postgres; no default |

PostgreSQL is optional; use Docker with Compose v2 and the checked-in [compose.yml](deploy/compose.yml).

From the repository root, copy the environment template (Bash):
```bash
cd deploy
cp .env.example .env
```

Or on Windows PowerShell:
```powershell
cd deploy
Copy-Item .env.example .env
```

**Before starting Compose**, edit `deploy/.env` and set a unique local `AGENT_DB_PASSWORD`. Do not commit the file. From `deploy/`:
```bash
docker compose up -d
```

PostgreSQL binds to `127.0.0.1:5432`. Stop the local-profile backend, return to the repository root, and set the password for the Java process separately (Compose does not export its .env into your terminal). Replace the placeholder with the same local password. Bash:
```bash
export SPRING_PROFILES_ACTIVE=postgres
export AGENT_DB_PASSWORD='<your-local-password>'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Or PowerShell:
```powershell
$env:SPRING_PROFILES_ACTIVE = 'postgres'
$env:AGENT_DB_PASSWORD = '<your-local-password>'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

The first Flyway migration enables the `vector` extension only; domain schemas are not yet present. If custom database name/user values are used, set `AGENT_DB_URL` and `AGENT_DB_USER` to match. Do not combine `local` and `postgres`.

### Optional Maven profiles

| Profile | Purpose |
| --- | --- |
| `graph-spike` | Alibaba Agent Framework and Graph Core |
| `dashscope-spike` | DashScope model library |
| `document-parsers` | PDF, Tika and webpage parsers |
| `auth-spike` | Sa-Token Boot 3 starter |
| `web-assets` | Embed the built UI in the server JAR |

<!-- doc-section:development -->
## Development and contribution

- Start with [AGENTS.md](AGENTS.md), the [roadmap](ROADMAP.md) and [1.0.0 design](docs/design/Agent-Platform-V1-Complete-Design.md).
- Use one issue and one pull request for a coherent change. Review and merge through the repository workflow; keep implementation and documentation aligned.
- Backend verification is the Maven command in Quick start. Frontend verification from the repository root:

```bash
cd asterloom-ui
npm ci
npm run build
```

- The [CI workflow](.github/workflows/ci.yml) verifies the backend reactor and frontend build. After changing a Maven profile, verify both that profile and the default build. After changing PostgreSQL schema, validate a real migration with the postgres profile.
- Keep [README.md](README.md), [README.en.md](README.en.md) and [ROADMAP.md](ROADMAP.md) synchronized. A health check does not validate agent functionality.

<!-- doc-section:license -->
## License

[MIT License](LICENSE).
