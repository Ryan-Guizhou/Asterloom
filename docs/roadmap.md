# Asterloom product roadmap

English | [简体中文](roadmap_zh-CN.md)

The target product version is **1.0.0**. The repository is at S0 initialization (`1.0.0-SNAPSHOT`); this roadmap describes planned scope, not released capabilities. Add later capabilities under a new version heading.

Detailed design: [Agent Platform V3](design/Agent-Platform-V3-Complete-Design.md).

## 1.0.0

A self-hosted platform with two entries and one runtime.

| Role | Entry | Outcome |
| --- | --- | --- |
| End user | AI Client | Choose an application, state a goal, approve actions, and use the answer or artifact |
| Application developer | Studio | Create an Agent, Workflow, or Chatflow, then configure, debug, evaluate, and release it |
| Operator | Studio | Update knowledge, maintain templates, evaluate results, and review experience |
| Extension developer | Studio | Import or package a capability, test it, review it, and publish a version |
| Workspace admin | Studio settings | Members, permissions, credentials, quotas, and audit |
| External system | OpenAPI / MCP Server | Call a published application and read run progress and results |

### AI Client

- New chat, history, published applications, tasks, authorized knowledge and files, and personal settings
- Modes: Auto, Chat, Plan, and Agent, plus an entry that runs a published Workflow or Chatflow
- Multiline input, completion, templates, resource mentions, attachments, and prompt optimization
- Streaming answers, citations, plan cards, approval cards, and file cards
- Long-running tasks can continue after the page is left, then be reconnected, cancelled, or resumed

### Studio

- Workbench, applications, resource center, marketplace, quality, runs, and workspace settings
- Application pages for configuration, debug, evaluation, run history, versions, and release
- Workflow and Chatflow canvas on Vue Flow, with draft and published revisions kept apart
- Triggers, debug, and failure location for repeated automation

### Intelligence

- Model gateway, usage, and model capability
- Prompt templates, variables, completion, and optimization
- Intent, slots, clarification, and routing
- Context assembly, memory, and project rules compatible with `AGENTS.md`, `AGENT.md`, `CLAUDE.md`, and `CLOUD.md`

### Knowledge

- Multi-source ingestion, document versions, and incremental sync
- Hybrid retrieval, rerank, and query preprocessing
- Evidence packs, citations, and authorized file preview or download
- Answers without supporting evidence say so, and do not invent a source location

### Extension

- Tool, Skill, and MCP under one capability registry
- Marketplace install, authorization, upgrade, and revoke
- Sandboxed execution for side effects

### Runtime

- Session, run, step, budget, approval, cancel, and resume
- ReAct, editable plans, task breakdown, and multi-agent delegation
- Workflow and Chatflow share run infrastructure and keep graph execution separate from dynamic ReAct
- Task workspace and artifacts

### Quality

- Evaluation sets, experiments, and release checks
- Trace, replay, and failure diagnosis
- Feedback turned into reviewed experience, then into a skill or knowledge update

### Platform and delivery

- Account, workspace, resource permissions, environments, and release
- Credentials stored outside the repository
- REST, SSE, and a published application API
- One Spring Boot process, Vue 3 Client and Studio, PostgreSQL 16 with pgvector
- JDK 21, Spring Boot 3.5, Spring AI 1.1, and Spring AI Alibaba 1.1

### Outside 1.0.0

Training a foundation model, loading arbitrary JARs at runtime, splitting the backend into microservices, building a general BPM or ETL product, unbounded self-approval, unreviewed self-modification, billing and revenue share, and first-party desktop or browser control. Additional models, document formats, and external systems are added when a real scenario needs them.

## Later versions

The long-term product direction is one shared runtime across Web, CLI, IDE extensions and APIs. Asterloom CLI, Asterloom for IntelliJ IDEA / VS Code and Asterloom SDK are future directions. Their authentication, local execution boundaries, shared resource contracts and delivery scope require technical review before assigning a version. These are not 1.0.0 commitments.

Add new product capabilities here under their own version headings after review.
