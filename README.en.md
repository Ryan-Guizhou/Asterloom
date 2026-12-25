<div align="center">

![Asterloom — Weave Intelligence. Create Possibilities.](docs/brand/banner.svg)

**A unified agent development and runtime platform.**

[简体中文](README.md) | English · [Quick start](QUICKSTART.md) · [Roadmap](ROADMAP.md) · [Design](docs/versions/v1.0.0/README.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-6366F1)](LICENSE)

</div>

<!-- doc-section:overview -->
## Overview

Asterloom is an open-source, self-hosted agent development platform for AI application developers and enterprise engineering teams. Its goal is to connect models, knowledge, memory, skills and tools through a shared runtime so developers can create autonomous agents, deterministic workflows and evidence-grounded applications without rebuilding the same infrastructure.

**One intelligent core. Multiple execution modes. Every workspace.**

<!-- doc-section:story -->
## Why Asterloom?

The name combines *Aster* (star) and *Loom* (a weaving instrument). Individual stars shine on their own, but their connections form constellations that help people navigate the unknown. Likewise, a model can reason, knowledge provides evidence, memory preserves context, skills encode expertise, and tools enable action. Asterloom aims to weave these independent capabilities into a coherent intelligent system.

The star at the center of the logo represents the shared runtime; intersecting ribbons represent orchestration and context; orbiting nodes represent reusable capabilities. **Weave Intelligence. Create Possibilities.**

Our design principles are composability, a unified runtime, an open ecosystem, context and evidence first, controlled autonomy, and reuse across clients.

<!-- doc-section:capabilities -->
## Product direction

**Current checkout** — a single Spring Boot entry point, health endpoint, Vue Client and Studio shells, and optional PostgreSQL with pgvector. The five designs are awaiting review. Business features have not shipped.

| Design | Scope |
|---|---|
| [1.0 Foundation](docs/versions/v1.0.0/README.md) | Users and spaces, agents, file safety, native visual ingestion and retrieval pipelines |
| [1.1 AgentFlow](docs/versions/v1.1.0/README.md) | Visual workflows, prompts, context engineering and multimodal input |
| [1.2 Ecosystem](docs/versions/v1.2.0/README.md) | Skills, MCP, connectors and marketplace |
| [1.3 Autonomous](docs/versions/v1.3.0/README.md) | Editable plans, delegation, durable tasks and memory |
| [1.4 Intelligence](docs/versions/v1.4.0/README.md) | Evaluation, experience review, observability and optional Peach SSO |

[Design index (Chinese)](docs/README.md) · [Roadmap](ROADMAP.md)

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

One modular Java 21 application. The Maven reactor now contains [17 non-aggregator modules](docs/ARCHITECTURE.md). The target uses one PostgreSQL schema, user and space isolation, and Docker Compose. AgentFlow is the visual workflow. ChatFlow uses the same engine with conversation state. [Runtime contract](docs/ARCHITECTURE.md)

<!-- doc-section:ecosystem -->
## Product ecosystem

Client, Studio and the planned API share release snapshots and authorization. Java SDK delivery starts in 1.1. Compose currently starts PostgreSQL only. See [upgrade precautions](docs/ARCHITECTURE.md#section-8) before cleaning an existing checkout.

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

- Start with [AGENTS.md](AGENTS.md), the [roadmap](ROADMAP.md) and [1.0.0 design](docs/versions/v1.0.0/README.md).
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
