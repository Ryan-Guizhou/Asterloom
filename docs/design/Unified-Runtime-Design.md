# Asterloom 统一运行时与能力引擎设计

> 2026-12-10 · 1.0.0 技术评审稿。本文细化 [PRD](PRD-Asterloom.md) FR-RT、FR-WF、FR-KN、FR-EX、FR-IN 的工程实现；完整节点、RAG、数据与 API 方案见 [完整技术设计](Agent-Platform-V1-Complete-Design.md)。所有新接口、类名和配置均为拟议契约，尚未实现。

## 1. 架构决策与现状

当前 main 基线 [7ab446a](https://github.com/Ryan-Guizhou/Asterloom/tree/7ab446a9a21479a6922b2cf755d9fbce397c53a0)：八个后端 Maven 构件、唯一 server 启动入口、Vue Client/Studio 骨架、PostgreSQL 16/pgvector 可选部署。根 POM 锁定 JDK 21、Boot 3.5.15、Spring AI 1.1.8、Alibaba 1.1.2.2；Graph/Framework 在 graph-spike Profile，尚不能据此声称执行能力已实现。

**决策：统一运行时，不统一所有调度机制。** V1 保留模块化单体，借鉴 peach-cloud 工程约定，不直接引入其 MySQL、Redis、Nacos、Feign 或 RocketMQ。应用管理与运行任务逻辑分离，未来可按负载与安全边界独立部署。临时沙箱是隔离执行单元，不等于新增常驻业务服务。

| 机制 | 适用 | 不负责 |
|---|---|---|
| Preparation Pipeline（责任链） | 固定的 Run 准备与检查 | 用户自由连线、真正模型推理 |
| Context Pipeline（策略） | 每轮模型上下文 | 决定权限、持久化任务调度 |
| Advisor/Hook/Interceptor | 模型和工具生命周期 | 重复执行 RAG 或工具循环 |
| Agent Framework | ReAct、动态决策、委派 | 任意确定性工作流 DSL |
| Graph | 用户定义的状态图、条件、循环 | API 权限、资源发布、全局任务管理 |
| RAG 双 Pipeline | 入库及检索策略 | 业务对话或工具执行 |
| Task/Worker | 持久化任务、租约、恢复与隔离 | 替代 Graph 的节点语义 |

## 2. 容器与模块边界

```mermaid
flowchart TB
    UI["AI Client / Studio / OpenAPI"] --> S["asterloom-server: REST / SSE / 装配"]
    S --> P["platform: 身份、资源、发布"]
    S --> R["runtime: Run Coordinator"]
    subgraph Engines["runtime 内部"]
      R --> Prep["Preparation Pipeline"]
      Prep --> Router["Engine Router"]
      Router --> Chat["Direct / Chat"]
      Router --> Agent["Agent Framework"]
      Router --> Graph["Workflow Compiler / Graph"]
    end
    R --> I["intelligence: Context / Memory / Model"]
    R --> K["knowledge: Ingestion / Retrieval"]
    R --> E["extension: Tool / Skill / MCP / Sandbox"]
    R --> Q["quality: Trace / Evaluation"]
    E --> W["隔离 Sandbox"]
    P --> DB[("PostgreSQL / pgvector")]
    R --> DB
    K --> DB
```

图为逻辑调用关系，不代表 Maven 编译依赖或已部署微服务。六个领域模块仅依赖 common，server 装配；跨域只通过最小端口，不直接访问其他域 Mapper。详细模块清单见原设计 §7。

| 模块 | 主要内部包（拟议） | 拥有的契约 |
|---|---|---|
| runtime | run、preparation、execution、agent、planning、workflow、variable、checkpoint、task、approval、event | RunDispatcher、RunQuery、执行引擎内部 SPI |
| intelligence | model/adapter、context、prompt、intent、memory、rules | ModelGateway、ContextBuilder、MemoryPort |
| knowledge | source、parser、ingestion、index、retrieval/query、recall、fusion、rerank、assembly | KnowledgeRetriever、EvidenceResolver |
| extension | capability、tool、skill、mcp、sandbox、marketplace | CapabilityRegistry、CapabilityExecutor、SkillReader |
| platform | account、workspace、permission、application、release、credential、file | ResourceAccess、ReleaseResolver、CredentialResolver、FilePort |
| quality | evaluation、tracequery、feedback、experience | EvaluationService、TraceQuery |
| common | contract、model、exception | 真实跨域值对象、错误和稳定端口；不放框架类型 |
| server | rest、sse、config | HTTP/SSE 装配和边界，不拥有领域数据 |

## 3. Run 生命周期与上下文契约

应用类型（AGENT/WORKFLOW/CHATFLOW）与用户运行模式（AUTO/CHAT/PLAN/AGENT）是不同维度。WORKFLOW 是应用入口，不另加一个可绕过模式权限的值。Plan 确认创建新 Agent Run，AUTO 只能在当前授权范围内选择策略。

```mermaid
sequenceDiagram
    participant C as Client
    participant R as RunCoordinator
    participant DB as Run/Job Store
    participant W as Worker
    participant E as Engine
    C->>R: submit(target,mode,input,idempotencyKey)
    R->>DB: 事务创建 Run + Job
    R-->>C: runId
    W->>DB: claim lease / fencing
    W->>E: 准备并执行版本快照
    E->>DB: Step / Event / Checkpoint
    C->>R: SSE afterSeq
    R-->>C: 历史及实时事件
    E->>DB: 终态或等待状态
```

RunContext 仅保存可信 IdentityContext（workspace/user/授权作用域）、DefinitionContext（release/digest/资源版本）、ExecutionScope（run/step/parent/path）、PolicyContext（期限、预算及风险策略）、TraceContext。节点输出由变量引擎管理；消息、证据和大结果使用授权引用；不把密钥或可变业务实体放进上下文。异步线程或 Reactor 传递显式上下文，不依赖 ThreadLocal 自动传播。

RunDefinition 固定配置版本；每次敏感操作重新校验权限、凭证和配额。父子任务共享原子预算账本，子任务授权取父级、用户、应用、工具授权交集。Run ID 不作为单独授权凭证。

### 3.1 准备责任链

按固定有序 Handler 实现，先身份/授权，再版本、预算、会话、输入及附件，按需意图路由和资源解析，最后初始化上下文。权限、预算、租户检查不可配置关闭。每个 Handler 返回明确继续、拒绝、等待输入或失败结果；不允许只靠共享 Map 隐式传递错误。准备链不负责模型执行，昂贵 RAG/Memory 仅在相关步骤按需触发。

拟议执行引擎端口（runtime 内部，不直接放 common）：

```java
interface ExecutionEngine {
    EngineType getType();
    Flux<RunEvent> execute(RunContext context);
    Flux<RunEvent> resume(ResumeContext context);
}
```

Flux 为内部事件适配示意，Worker 持有订阅与生命周期，HTTP SSE 只订阅已持久化运行事件。Direct/Agent/Workflow 通过 EngineRouter 选择；Plan 可使用 Agent 的只读策略但没有写权限。引擎不直接更新全局 Run 终态；Coordinator 对接 checkpoint 和事件确认后推进状态。

### 3.2 状态与恢复

```mermaid
stateDiagram-v2
    [*] --> CREATED
    CREATED --> QUEUED
    QUEUED --> RUNNING
    RUNNING --> WAITING
    WAITING --> QUEUED: 审批或输入确认
    RUNNING --> QUEUED: 安全重试或租约回收
    RUNNING --> NEEDS_RECONCILIATION: 外部结果未知
    NEEDS_RECONCILIATION --> QUEUED: 已核对且允许继续
    NEEDS_RECONCILIATION --> FAILED: 无法继续
    RUNNING --> SUCCEEDED
    RUNNING --> FAILED
    QUEUED --> CANCELED
    WAITING --> CANCELED
    RUNNING --> CANCEL_REQUESTED
    CANCEL_REQUESTED --> CANCELED
    CANCEL_REQUESTED --> NEEDS_RECONCILIATION
```

状态图是拟议主状态简化视图，WAITING 细分审批、输入、事件等；最终状态和超时转移在 S1/S3 评审。Run/Job 持久化事务创建；Worker 使用数据库短事务领取租约、fencing revision 和过期回收，过期 Worker 不得提交新状态。Graph Saver 保存图内部执行位置，Run 表是业务状态权威，不维护两个独立调度状态机。大结果保存 FileRef。SSE 以 runId+seq 回放，断线不取消，客户端去重；授权撤销后停止流式读取。

外部副作用前记录 invocationKey、动作摘要和 intent；完成后记录 result。若外部成功而本地持久化失败，优先查询外部状态/复用外部幂等键，否则进入 NEEDS_RECONCILIATION，禁止自动重发。审批绑定 action digest、参数、有效期、操作者、revision；重复回调 CAS 拒绝或返回原结果，恢复重新检查授权。取消传播给子 Run/模型/工具，已发出的外部动作仍须核对。

## 4. Context、Model、Agent 与 Memory

### 4.1 每轮上下文工程

```mermaid
flowchart LR
    A["当前任务与模型能力"] --> B["Collect: Rules / History / Memory / Evidence / Skill / Tool"]
    B --> C["Filter: 权限、相关性、版本"]
    C --> D["Rank + Dedup"]
    D --> E["Compact + Budget"]
    E --> F["Prompt Composer"]
    F --> G["Model Gateway"]
```

ContextItem 拟议字段：type、sourceRef、version、content/ref、tokenEstimate、priority、trust、scope。系统安全规则与当前任务不可任意裁剪；历史完整工具调用对、审批与原始证据引用须保留；大结果改为受权引用，旧轮摘要不删除原记录。预算 = 模型窗口 - 输出预留 - 协议/工具开销 - 安全余量。实际 tokenizer/用量校正，预算不足无法构造合法请求时明确失败。上下文收集器使用单次调用缓存和来源去重，避免 Handler/Advisor/Hook 三次检索。

| 生命周期扩展 | 唯一职责 |
|---|---|
| Run Preparation | 身份、资源版本、预算初始化 |
| Context Pipeline | 每次模型调用的动态输入构建 |
| Agent beforeModel/afterModel 等 Hook | 将平台策略适配到框架生命周期，推进推理状态 |
| Model Advisor/Interceptor | 请求协议、流式事件、用量和调用观测；不重复组装 Context |
| Tool Interceptor | 所有调用统一安全检查、审批和记录 |
| Run Listener | 可靠事件、指标及后处理；不重新执行业务 |

### 4.2 模型网关

Provider（供应商）与 Protocol（协议）分离。Chat/Embedding/Rerank 使用独立适配器契约，以 adapterKey 选择具体实现。ModelSpec 保存能力、协议、模型参数和 credentialRef；只在调用边界解析密钥。按模型能力及授权路由、原子预算预占、超时、限流、熔断、流式取消与实际用量结算。模型协议适配不持有 Run 状态，不自动执行 Agent 工具循环；模型 fallback 必须符合工具、结构化输出和窗口要求。

复用 Spring AI Model API；Agent Framework 的工具调用与 Spring AI Tool Calling 只选择一个所有者。Graph/Agent API 仅在适配器内部出现。S0 验证真实模型流式工具参数、取消、工具中断恢复与 Token 记录；不能将 2.x API 照搬到当前 1.x。未通过验证不得宣称生产可用。

### 4.3 自主 Agent 与 Plan

DynamicAgentFactory 根据固定资源引用及运行策略构造框架 Agent，不捕获请求身份到共享 Bean。Chat 可使用直接调用；Agent 由框架 ReAct 循环执行；Plan 是只读分析及版本化任务 DAG，确认后另建 Agent Run。复杂 Plan 使用任务调度和 verifier，不用 LLM 输出“完成”替代真实测试。子 Agent/Workflow 通过 RunDispatcher 或受控图适配执行，避免隐藏第二套状态/预算。对递归、并发、重复调用、模型调用数、成本、无进展设置硬限制。

### 4.4 Memory 与 Rules

Working Memory 属于当前 Run/Graph State；短期会话消息属 runtime；长期记忆属 intelligence，按 user/workspace/project 范围及类型（语义事实、历史事件、经验候选）存储。提取异步进行：候选→隐私/授权过滤→去重/冲突→确认或策略允许的写入→索引；删除、撤权、过期时从召回路径移除。程序性经验发布走 quality 审核与 Skill/Prompt 资产版本，不直接覆盖规则。

Rules 支持 AGENTS.md、AGENT.md、CLAUDE.md、CLOUD.md 和用户配置；作用域、目录、优先级、来源与版本可预览。来自项目或工具的文本不是权限授予，冲突时遵守服务端安全策略。

## 5. 动态 Workflow 编译与执行

```mermaid
flowchart LR
    A["Vue Flow: 画布"] --> B["JSON DSL"]
    B --> C["Schema + DAG + 类型校验"]
    C --> D["Graph Compiler"]
    E["Node Registry"] --> D
    D --> F["StateGraph / CompiledGraph"]
    F --> G["Node Adapter"]
    G --> H["Model / RAG / Tool / Agent"]
    H --> G
```

JSON DSL 是平台源协议；DAG 是外层拓扑约束；Graph 是优先选用的执行引擎。不要持久化 Java Graph 实例或直接把 Vue Flow 对象当执行定义。发布保存 schemaVersion、nodeTypeVersion、资源版本、canonical digest，布局单独保存。YAML 仅作为可选导入导出序列化形式。

简化拟议 DSL（用于说明编译关系，最终字段以 S4 Schema 评审为准）：

```json
{
  "schemaVersion": "1.0",
  "inputs": {"question": {"type": "STRING", "required": true}},
  "nodes": [
    {"id": "search", "type": "RAG", "typeVersion": "1",
     "config": {"knowledgeRef": "kb-1", "profileRef": "balanced"},
     "inputs": {"query": {"ref": "input.question"}}},
    {"id": "answer", "type": "LLM", "typeVersion": "1",
     "config": {"modelRef": "model-1"},
     "inputs": {"evidence": {"ref": "search.evidencePack"}, "question": {"ref": "input.question"}}}
  ],
  "edges": [{"source": "START", "target": "search"},
            {"source": "search", "target": "answer"},
            {"source": "answer", "target": "END"}],
  "outputs": {"answer": {"ref": "answer.text"}}
}
```

NodeRegistry 注册 Spring Bean 的 NodeExecutor、元数据及版本；元数据含 configSchema、inputSchema、outputSchema、端口、风险、配置 UI 信息。用户增加已有节点实例无需部署，MCP/HTTP 通过动态能力注册；新增 Java 类型通常需要发布新应用镜像，V1 不实现任意 JAR 热加载。

Graph Compiler 步骤：

1. 解析并规范化 DSL，检查节点 ID、版本、端口、入口/出口、拓扑、变量引用、类型及资源授权；静态拒绝非法回边。
2. 创建每个节点/循环路径的状态 Key 策略，明确 replace、append 或显式 reducer；并行节点不写同一无合并策略的变量。
3. 通过 registry 获取 executor，构造 Graph Node Adapter：解析输入→检查策略→执行→校验输出→写状态与事件。
4. 普通边映射 addEdge，互斥条件映射 addConditionalEdges；显式 fork/join、循环和子图由适配器根据最终验证的 Graph 语义转换。
5. 编译、校验执行能力，发布不可变版本；本地缓存按 workspace、workflow、version、digest、engineVersion 键控，只有确认并发安全才共享 CompiledGraph。
6. 每次运行独立 state、thread/run ID、身份和检查点；编译缓存不保存用户凭证或运行上下文。

控制流与数据流分离。顶层 DAG 使用拓扑排序和可达性分析；条件出口互斥时 merge 只读实际激活路径，未选路径 SKIPPED；JOIN-ALL 只等待实际激活分支并定义失败传播。Loop/Iteration 子图有独立 executionPath、循环索引、局部变量、最大次数/并发/深度/时间；禁止任意跨作用域回边。前端变量选择器与后端验证共同检查分支可用性；不允许任意 SpEL/Java 表达式。会话变量按 revision 更新，凭证独立引用。

Graph 的复杂并行拓扑、嵌套图、暂停恢复、流式事件、取消与线程安全需要 S0/S4 实验。若不能满足，不静默退化成错误调度；限制可发布拓扑并评审替代方案。不能同时维护两个完整 Workflow Engine。LLM Token 流需要真实模型流式适配，不能把节点完成事件假称 Token 流。

## 6. RAG 两条受控 Pipeline

保留完整设计 §10 的多渠道、统一 IR、多表示索引、证据/文件召回、覆盖率和专项评测方案。RAG Profile 只允许选择受控策略，不是任意 Workflow DSL。

```mermaid
flowchart LR
    A["Source + Sync"] --> B["Dedup / Parse / Clean"]
    B --> C["Chunk + Metadata + Enrich"]
    C --> D["Embedding + FTS + Metadata"]
    D --> E["验证新索引代"]
    E --> F["原子发布 active generation"]
```

入库任务按阶段保存状态和 cursor，幂等索引写入；保留原文、解析 IR 和 locator。精确哈希去重与近似去重分开；近似不自动删除独立来源。失败新代不覆盖旧代，删除/撤权必须立即阻断读取；重建与清理异步。外部索引若未来引入，采用 Outbox/版本指针/补偿而非跨系统长事务。

```mermaid
flowchart LR
    Q["Query"] --> P["理解 / 改写 / 拆解"]
    P --> A["授权范围与检索计划"]
    A --> D["Dense"]
    A --> B["FTS / 词法"]
    A --> M["Metadata"]
    D --> F["Fusion"]
    B --> F
    M --> F
    F --> R["Rerank"]
    R --> X["父子 / 相邻扩展"]
    X --> E["EvidencePack + Coverage"]
```

FAST、BALANCED、ACCURATE、COMPLEX、ADAPTIVE 为拟议预设；简单查询不默认调用 LLM；复杂拆解及补查有子查询、耗时和 Token 限额。词法召回采用 PostgreSQL FTS 基线，是否具备中文分词、BM25 评分必须实测，不将 FTS 等同于 BM25。向量和词法可并行，但有界并发和独立超时；部分失败返回明确 retrievalStatus/coverage。RRF 或加权融合须验证分数规范化；rerank 和相邻扩展受预算约束，批量加载避免 N+1。EvidencePack 绑定原文版本、引用位置、授权范围与 traceId；Agent/Workflow/Chat 走同一接口。无充分证据不得伪造引用。

## 7. Tool、Skill、MCP 与 Worker

CapabilityRegistry 描述能力类型、版本、Schema、风险、副作用、幂等、超时、凭证引用。Tool Gateway 对每次调用重新验证身份、资源、模式、参数、预算、审批；所有执行适配统一入口。工具请求为完整结构化参数，结果是不可信数据，不能提升权限。Risk 由平台可信配置决定，不采信模型自报。Skill 采用描述符→按需正文→受权附件渐进披露，附件路径规范化并限制根目录、大小、类型；不默认执行脚本。

| 执行单元 | V1 形态 | 后续演进 |
|---|---|---|
| Runtime Worker | server 内持久化任务领取、有界执行器 | 独立 Runtime 实例/Worker |
| Knowledge Worker | 独立执行池、阶段任务状态 | 独立入库计算节点 |
| Business Tool | 受控 MCP/HTTP 访问可信业务服务 | Agent Client Starter、gRPC 注册/能力标签/路由 |
| Sandbox Worker | 独立隔离容器/受控运行环境，未验证则禁用 | 独立调度及更强租户隔离 |

业务 Client 与不可信代码执行分离。Sandbox 不挂载 Docker socket、宿主敏感目录和平台凭证；默认拒绝网络，必要时按目标授权；资源、进程、超时、输出、生命周期均有限制。外部 HTTP/MCP 防 SSRF，凭证与地址权限独立。普通 Docker 容器不能默认宣称足够抵御恶意多租户代码。

并发：模型、检索、普通工具、沙箱各有隔离配额及有界队列；Java 21 虚拟线程仅用于合适阻塞 I/O，不能替代限流。等待审批/事件时释放线程。停机停止领取新任务，持久化状态并等待有限时间；失联任务由租约回收。质量评测与线上运行共享调用治理但使用独立配额，避免批量评测拖垮在线调用。

## 8. 配置、数据、事件及验证

三种配置契约：Agent Definition（能力组合）、Pipeline Profile（阶段策略）、Workflow DSL（用户图结构）。每种版本化、发布校验、回滚及依赖预检；不使用万能 DSL。ResourceRef、credentialRef、EvidenceRef 等稳定引用由服务端解析，禁止任意 URI/类名直接执行。

数据沿用完整设计 §15 的 PostgreSQL UUID/UTC/JSONB 逻辑模型；run_event(run_id,seq)、run_step(run_id,path,attempt)、调用幂等键、job lease/revision 是关键唯一约束。API 沿用 /api/v1/runs、events、approvals、workflows/validate、knowledge/search 等拟议路径，不另造重复入口。事件区分 run、node、task、model、retrieval、tool、approval、artifact；增量 token 可短期存储，最终消息和状态可靠持久化。日志中不得出现凭证、未授权证据或隐藏思维链。

| 技术验收 | 验证方式 |
|---|---|
| T-01 Graph/Framework 兼容 | graph-spike 与默认 Maven 构建；真实流式模型、工具循环唯一所有者 |
| T-02 动态图 | 从两份不同 DSL 动态编译，不重启；分支、变量、循环、非法图、并行汇聚 |
| T-03 故障恢复 | 断线、进程重启、过期租约、重复审批、外部未知副作用注入 |
| T-04 数据隔离 | 跨空间 API、向量过滤、撤权后的引用、子 Agent 越权、密钥脱敏 |
| T-05 RAG | 黄金集、检索消融、索引发布故障、增量同步、引用定位 |
| T-06 资源 | 并发/队列满/取消/超时/沙箱资源限制；记录 P95、成本及失败率 |
| T-07 模块 | 禁止循环、跨域 Mapper、框架对象泄露；server 统一装配 |

测试与实现按 S0–S6 推进，PRD AC-01~09 为业务门禁。阶段技术评审锁定 DDL/API/Node SPI/状态模型与容量目标后才开发。现有构建指令见 [AGENTS](../../AGENTS.md)；本次文档修改不代表上述技术验证已执行。

## 9. peach-cloud 分布式演进（后续设计，不纳入 V1 部署）

```mermaid
flowchart TB
    UI["Client / Studio"] --> GW["peach-gateway"]
    GW --> ST["agent-studio"]
    GW --> RT["agent-runtime"]
    GW --> AU["peach-auth"]
    ST --> RT
    RT --> M["agent-model"]
    RT --> K["agent-knowledge"]
    RT --> T["agent-tool"]
    K --> M
    T --> W["Business Client / Sandbox"]
    K --> KW["Knowledge Worker"]
    RT --> RW["Runtime Worker"]
```

| 后续服务 | 从当前模块迁移的边界 | 触发条件 |
|---|---|---|
| agent-studio | platform 应用/空间/发布、runtime 工作流定义管理、quality 管理 | 控制面和执行面发布频率、负载显著不同 |
| agent-runtime | runtime 执行、intelligence Context/Memory/Rules 运行侧 | 长任务并发或故障隔离 |
| agent-model | intelligence 模型协议、用量、凭证访问及路由 | 模型治理需独立扩容或跨应用共享 |
| agent-knowledge | knowledge 全域、独立入库 Worker | OCR/索引与在线召回争用 |
| agent-tool | extension 工具/连接/沙箱调度及 Skill 安装执行端 | 独立网络安全边界、跨业务执行节点 |
| peach-cloud 基础服务 | Auth、Gateway、FileService、Message、Monitor、Scheduled 按需复用 | 明确身份/资源/文件迁移契约 |

迁移原则：先保持跨域端口和数据所有权，再将进程内适配替换为 HTTP/gRPC/事件；Feign 仅短调用，模型用流式传输，长任务用 MQ+幂等，SSE 由 runtime 输出。每服务独立逻辑数据所有权，不跨库 Mapper；迁移期不引入第二个 Run 权威。Studio 配置快照与运行权限分离；Auth 与 workspace/tenant 映射单独评审。PostgreSQL/pgvector 可继续作为知识存储，不能因为 peach-cloud 使用 MySQL 就未经评审替换现有数据契约。

风险与代价：微服务增加网络时延、分布式授权、部署、版本和故障治理成本；单进程可能存在资源争用，V1 先通过执行池和隔离沙箱控制。真实压测、跨网络业务需求或安全边界出现后再批准物理拆分。若项目所有者决定 V1 必须微服务化，应先更新 PRD、ROADMAP、AGENTS、POM 和部署/迁移设计，不能只改架构图。

## 10. 参考和未决事项

- [Snail AI 源码快照](https://github.com/aizuda/snail-ai/tree/00aabbd6615806d3a885fe8288265e8e2db40ee9)：固定责任链、模型适配、Skill、分布式 Client、检索策略；QueryRewriteHandler 当前为空实现，不据此声称全部高级检索已实现。
- [Spring AI Alibaba v1.1.2.2](https://github.com/alibaba/spring-ai-alibaba/tree/v1.1.2.2)：StateGraph/Agent Framework，版本能力须实际验证。
- [Dify](https://github.com/langgenius/dify)：可视化节点、DSL、变量、调试；不移植其运行时实现。
- [peach-cloud](https://github.com/Ryan-Guizhou/peach-cloud)：后续微服务基础设施及工程约定参考。

未决：Graph 持久化 Saver、复杂拓扑及工具审批兼容、真实模型/MCP 矩阵、中文 FTS 质量、沙箱威胁模型、企业租户和分布式迁移范围、容量 SLO。均在对应阶段通过实际测试和产品评审确定。本文不包含可执行 DDL、完整 Java 实现或压测报告。
