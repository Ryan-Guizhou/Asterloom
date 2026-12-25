# v1.1.0 · AgentFlow

设计待评审 · 业务任务 0/33 · 未验收

编辑文档审核流，复用检索、已发布 Agent 和子流程，人工批准后生成文件，失败节点可重跑。不增加第二套 Workflow 引擎，外部市场节点留待 1.2。

[设计导航](../../README.md) · [全局架构与协议](../../ARCHITECTURE.md) · [增量 SQL](database.sql) · [OpenAPI](openapi.json)

**验收目标**　用同一图分别运行一次性任务与连续两轮会话，流程版本相同但会话变量互不污染。

## 研发顺序

依赖 [v1.0.0](../v1.0.0/README.md) 的已验收契约，表和接口逐版累积。 各阶段按表中顺序实施。点击功能进入对应任务与验收。

| 阶段 | 任务卡，含接口、页面与失败路径 | 退出检查示例 |
|---|---|---|
| S0 | [图编译验证](#compile) | 普通回边报 GRAPH_CYCLE；同图不同节点输入顺序编译摘要一致 |
| S1 | [草稿及变量绑定](#save-flow) | 两标签页保存旧版本报 STALE_DRAFT 并显示差异；缺端口引用定位对应字段 |
| S2 | [单节点调试](#debug-node) | 缺少必填变量报 PORT_REQUIRED 且未扣模型配额；模拟写入无真实动作 |
| S3 | [子流程与会话发布](#publish-flow) | 子流程间接引用父级报 RECURSIVE_FLOW；发布后子版本升级不漂移 |
| S4 | [分支循环及人工暂停](#execute-flow) · [沙箱执行](#sandbox) | 未启用隔离报 SANDBOX_DISABLED；超时回收工作目录，主进程保持可用 |
| S5 | [模板片段与对比](#prompt) · [上下文组装与压缩](#context) | 必要项超过窗口报 CONTEXT_OVERFLOW；工具请求与结果不会拆开 |
| S6 | [多模态知识增强](#enrich) | 模型失败保留文本索引，标注 ENRICH_PARTIAL；点击图文证据定位原页区域 |
| S7 | [兼容调用与JavaSDK](#completions) | 未授予别名返回 ALIAS_DENIED；流结束只有一个结束标记 |
| S8 | [断点与流程验收](#replay-flow) | 模拟模式审批与外部写入次数均为零；快照缺失报 FRAME_GONE |

## 单一 AgentFlow 语义

Workflow 是实现领域。definition.mode=ONCE 时无跨轮变量，CHAT 时按 (owner,space,conversation,release) 恢复白名单变量。二者使用同一个 GraphCompiler。Agent 由框架独占自动工具循环，图调用已发布 Agent 后只观察结果。自然语言生成的草稿同样要过校验，不自动发布。

| 节点族 | 必需配置与输入 | 输出及失败行为 |
|---|---|---|
| Start / End / Answer | inputSchema、bindings；Chat 可流式 Answer | 类型化变量或文本增量；终点未覆盖时报错 |
| Assign / Aggregate / Extract / Template | source、目标类型及缺值策略 | 只读读取上游，明示默认值才允许空值 |
| LLM / VLM / Classify / Summary | groupId、promptVersion、可选 fileRefs | text 或 schema 对象；解析失败最多修正一次 |
| Retrieve / Rerank / Cite / Ingest | 授权数据集、query 或 fileId | evidence、files 或异步句柄 |
| Agent / SubFlow | releaseId、inputMapping、outputSchema | 子 Run 结果或 WAITING，父任务接管取消 |
| If / Switch / Loop / Iterate / Parallel / Join | 条件、items、maxIterations、joinPolicy | 分支选择、按输入序号聚合，显式分支失败策略 |
| Code / JSON / Filter / Sort / File | 受限表达式或镜像摘要、输入引用 | JSON 或安全文件引用，超时清理 |
| Human / Wait / Tool | 审批人范围、期限、动作与映射 | 决策或回执，超时走声明的错误边 |

节点附带 timeoutMs、attempts、onError，不用手工串联重试节点。仅开放字面量、对象字段、数组下标、布尔比较与白名单纯函数，禁止反射和执行任意表达式。变量使用 nodeId.port 引用，映射校验支配关系，分支外必须经 Join 归并。节点名不参与引用。

## 编译与执行

```text
validate(id uniqueness, port schema, required inputs, reference permissions)
resolve pinned releases recursively, reject cycles and depth > 5
for each nested scope: topologicalSort(ready ordered by nodeId)
compile bounded loop body separately, require exit and iteration cap
persist digest(canonical DSL + resolved versions)
dispatch frame(runId, nodePath, iteration, branch, attempt)
join only when all required branch keys have a terminal result
```

默认最大迭代 20、并行 4、单节点 60 秒，受平台上限约束。路径包含子流程与迭代序号。分支写入独立命名空间，重复提交使用同帧版本 CAS。断点在发起外部动作前保存，恢复重新授权。代码节点默认 1 CPU、256 MiB、10 秒、禁网，无沙箱不可用。人工等待保存业务 Checkpoint 与 Graph 位置引用。

## 提示词和上下文

Prompt 编辑器左侧消息与片段树、中部变量定义、右侧两个固定模型并排响应。变量 schema 使用 JSON Schema 子集，片段按固定版本递归展开，深度上限 5，禁止循环。历史内联模板升级后对相同 fixture 做逐字符对比。上下文顺序为安全规则、角色和目标、计划、历史、记忆、证据、Skill 与工具定义。输入可用量 = window − reserve − 协议开销 − 安全余量。预算不足依次去重、移除无关工具、将大结果变引用、裁剪证据、摘要历史。保留完整工具对和审批来源，必要项仍超限则停止。面板逐段显示 sourceRef、trust、tokens 和裁剪理由。

## 多模态、接口与交付

modes 支持 vision、semanticChunk、questionExpansion。按 (documentId,page,bbox) 建立稳定 regionId。VLM 和 OCR 分开记来源与模型，冲突保留两者并送审。图文向量分空间召回后按块融合。Java SDK 模块独立分发，提供 agents.run、flows.run、events.resume、files.upload、knowledge.retrieve。兼容层只接受 model、messages 和 stream，消息含 role 与 content，图片通过受权引用。同步返回 id、choices；流按 choices[].delta.content 推送，末帧 [DONE]。复杂审批用原生接口。

### 节点落地清单

节点库分为基础变量、模型、智能体、知识、逻辑控制、数据处理、工具、人工与治理。1.1 首批交付 Start、End、Answer、Input、Assign、Aggregate、Template、Extract、StructuredOutput，模型与 VLM、分类、摘要、问题改写，已发布 Agent 与子 AgentFlow，检索与入库、Rerank、Citation，IF、Switch、Loop、Iteration、Break、Continue、Parallel、Join、Wait，受限 Code、JSON、列表过滤排序、文件读写、HTTP、审批。超时与重试是节点策略。1.2 增加 Skill、MCP、Connector，1.3 增加委派、规划、验证和记忆节点。

| 衔接点 | 行为与验收 |
|---|---|
| Agent → 子 AgentFlow | 节点选择已发布版本，输出 Schema 可传给后续节点。A 引用 B 再引用 A 时显示完整环路径。若子图等待，父帧只保存 childRunId，不持有线程。 |
| 画布 → 调试 | 右栏预览实际变量，底部显示路径、耗时和结果。复制多个节点要重写内部引用，外部缺失引用必须高亮。调试不能改变线上会话。 |
| Trigger → Run | 支持手动、API 和 Quartz 调度。唯一键由 releaseId、triggerId、scheduledAt 组成，同一触发只建一次 Run。 |
| Context → 模型 | 每次组装按来源去重。手动压缩只新增摘要，不删除原消息；工具对、系统约束和原始定位可回查。 |
| SDK → API | Java SDK 必须用同一组 SSE 断线与任务取消用例验证。模型别名不泄露内部资源，未支持的兼容请求明确返回错误。 |

自然语言生成的流程草稿只能使用已授权节点和端口。生成后先执行相同的 compile 校验，用户检查差异并确认才允许保存和发布。

## 执行与数据契约

### 调用顺序

```mermaid
sequenceDiagram
    Canvas->>Compiler: authorize and resolve
    Compiler->>Graph: validate pinned input
    Graph->>RunDispatcher: execute with budget
    RunDispatcher-->>Canvas: result or durable handle
```

### 状态迁移

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> COMPILED
    COMPILED --> PUBLISHED
    PUBLISHED --> RUNNING
    RUNNING --> WAITING
    WAITING --> RUNNING
    RUNNING --> SUCCEEDED
    RUNNING --> FAILED
```

### 核心关系

```mermaid
erDiagram
    flow_definition ||--o{ flow_revision : versions
    flow_revision ||--o{ flow_release : publishes
```

### 配置或测试样例

```json
{
  "mode": "ONCE",
  "nodes": [
    {
      "id": "start",
      "type": "Start",
      "outputs": {
        "question": "string"
      }
    },
    {
      "id": "agent",
      "type": "Agent",
      "bindings": {
        "message": "start.question"
      },
      "config": {
        "releaseId": "11111111-1111-4111-8111-111111111111"
      }
    },
    {
      "id": "end",
      "type": "End",
      "bindings": {
        "answer": "agent.text"
      }
    }
  ],
  "edges": [
    [
      "start",
      "agent"
    ],
    [
      "agent",
      "end"
    ]
  ],
  "context": {
    "stages": [
      "Policy",
      "Goal",
      "History",
      "Memory",
      "Evidence",
      "Tools",
      "Budget",
      "Compress"
    ],
    "reserve": 4096
  }
}
```

### 复用与版本

flow_node_type.descriptor 具备 category、inputSchema、outputSchema、configSchema、requiredPermissions 和 executionPolicy。flow_chat_state 仅保存声明的持久变量。flow_test 按修订隔离调试数据，禁止记录真实凭证。prompt_dependency 是发布版本与固定片段的边。run_context_profile.pipeline 保存阶段顺序与预算，运行快照固定版本。kb_media_vector 的 region_id 关联同一索引版本的媒体区域，禁止跨向量空间直接排序。

## 功能、接口与任务

每项按契约、服务、联调顺序完成。后一项默认依赖前一项联调完成，可提前准备独立夹具。任务号全局唯一。失败路径要求同时核查响应、状态与外部调用次数。

### S0

<a id="compile"></a>

#### 图编译验证 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `flow_definition`。
- `POST /api/v1/workflow/compile`　graph、mode → definitionId、order
- `CompileResult compile(ActorContext actor, CompileCommand command)`

- [ ] V110-COMPILE-001　确定 flow_definition 读写范围、输入校验和 GRAPH_CYCLE 失败夹具。
- [ ] V110-COMPILE-002　`asterloom-workflow` 接入 `compile`。画布校验器解析 JSON DSL，检查端口类型和可达性，嵌套循环体单独拓扑排序，输出稳定顺序和节点错误位置。
- [ ] V110-COMPILE-003　`/studio/workflow` · CompilePanel 联调。普通回边报 GRAPH_CYCLE；同图不同节点输入顺序编译摘要一致。

### S1

<a id="save-flow"></a>

#### 草稿及变量绑定 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `flow_revision`。
- `POST /api/v1/workflow/save-flow`　definitionId、graph、baseRevision → revision
- `SaveFlowResult saveFlow(ActorContext actor, SaveFlowCommand command)`

- [ ] V110-SAVE-FLOW-001　确定 flow_revision 读写范围、输入校验和 STALE_DRAFT 失败夹具。
- [ ] V110-SAVE-FLOW-002　`asterloom-workflow` 接入 `saveFlow`。画布支持分组、撤销、复制、自动布局和导入导出，复制时重写内部 ID 与引用，禁止导入凭证。保存按基线版本 CAS。
- [ ] V110-SAVE-FLOW-003　`/studio/workflow` · SaveFlowPanel 联调。两标签页保存旧版本报 STALE_DRAFT 并显示差异；缺端口引用定位对应字段。

### S2

<a id="debug-node"></a>

#### 单节点调试 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `flow_debug`。
- `POST /api/v1/workflow/debug-node`　revisionId、nodeId、inputs → outputs、elapsedMs
- `DebugNodeResult debugNode(ActorContext actor, DebugNodeCommand command)`

- [ ] V110-DEBUG-NODE-001　确定 flow_debug 读写范围、输入校验和 PORT_REQUIRED 失败夹具。
- [ ] V110-DEBUG-NODE-002　`asterloom-workflow` 接入 `debugNode`。节点面板按 Schema 渲染表单，注入测试变量，模型和检索复用现有网关，工具默认模拟，展示输出类型和耗时。
- [ ] V110-DEBUG-NODE-003　`/studio/workflow` · DebugNodePanel 联调。缺少必填变量报 PORT_REQUIRED 且未扣模型配额；模拟写入无真实动作。

### S3

<a id="publish-flow"></a>

#### 子流程与会话发布 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `flow_release`。
- `POST /api/v1/workflow/publish-flow`　revisionId、bindings → releaseId
- `PublishFlowResult publishFlow(ActorContext actor, PublishFlowCommand command)`

- [ ] V110-PUBLISH-FLOW-001　确定 flow_release 读写范围、输入校验和 RECURSIVE_FLOW 失败夹具。
- [ ] V110-PUBLISH-FLOW-002　`asterloom-workflow` 接入 `publishFlow`。发布时递归解析 Agent 与子流程版本，检测跨应用循环和授权收窄，固化子版本；ChatFlow 会话变量按用户与会话读写。
- [ ] V110-PUBLISH-FLOW-003　`/studio/workflow` · PublishFlowPanel 联调。子流程间接引用父级报 RECURSIVE_FLOW；发布后子版本升级不漂移。

### S4

<a id="execute-flow"></a>

#### 分支循环及人工暂停 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `flow_frame`。
- `POST /api/v1/workflows/runs`　releaseId、inputs → runId
- `ExecuteFlowResult executeFlow(ActorContext actor, ExecuteFlowCommand command)`

- [ ] V110-EXECUTE-FLOW-001　确定 flow_frame 读写范围、输入校验和 LOOP_LIMIT 失败夹具。
- [ ] V110-EXECUTE-FLOW-002　`asterloom-workflow` 接入 `executeFlow`。执行页按节点路径显示扇出和汇合，迭代输出按输入下标归并。人工等待保存栈帧释放线程，恢复只执行尚未成功分支。
- [ ] V110-EXECUTE-FLOW-003　`/studio/workflow` · ExecuteFlowPanel 联调。并行逆序完成仍按输入顺序输出；超循环上限报 LOOP_LIMIT。

<a id="sandbox"></a>

#### 沙箱执行 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `infra_sandbox`。
- `POST /api/v1/infrastructure/sandbox`　language、sourceRef、inputRefs → artifactIds
- `SandboxResult sandbox(ActorContext actor, SandboxCommand command)`

- [ ] V110-SANDBOX-001　确定 infra_sandbox 读写范围、输入校验和 SANDBOX_DISABLED 失败夹具。
- [ ] V110-SANDBOX-002　`asterloom-infrastructure` 接入 `sandbox`。Code 节点选择已签名镜像，临时挂载只读输入、受限输出，默认无网络，超时销毁后扫描产物。
- [ ] V110-SANDBOX-003　`/studio/infrastructure` · SandboxPanel 联调。未启用隔离报 SANDBOX_DISABLED；超时回收工作目录，主进程保持可用。

### S5

<a id="prompt"></a>

#### 模板片段与对比 · P1

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `prompt_version`。
- `POST /api/v1/platform/prompt`　name、body、schema → versionId
- `PromptResult prompt(ActorContext actor, PromptCommand command)`

- [ ] V110-PROMPT-001　确定 prompt_version 读写范围、输入校验和 PROMPT_CYCLE 失败夹具。
- [ ] V110-PROMPT-002　`asterloom-platform` 接入 `prompt`。Prompt Studio 使用角色消息及类型变量，解析固定片段版本，预览转义结果；并排调试固定样本，两次调用分开计量。
- [ ] V110-PROMPT-003　`/studio/platform` · PromptPanel 联调。循环片段报 PROMPT_CYCLE；未声明变量阻断发布。

<a id="context"></a>

#### 上下文组装与压缩 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_context`。
- `POST /api/v1/runtime/context`　runId、window、reserve → segments、tokens
- `ContextResult context(ActorContext actor, ContextCommand command)`

- [ ] V110-CONTEXT-001　确定 run_context 读写范围、输入校验和 CONTEXT_OVERFLOW 失败夹具。
- [ ] V110-CONTEXT-002　`asterloom-runtime` 接入 `context`。上下文面板显示来源与预算。先保留安全规则、目标及工具对，再去重裁剪证据和旧历史；摘要保留来源，手动压缩可恢复。
- [ ] V110-CONTEXT-003　`/studio/runtime` · ContextPanel 联调。必要项超过窗口报 CONTEXT_OVERFLOW；工具请求与结果不会拆开。

### S6

<a id="enrich"></a>

#### 多模态知识增强 · P1

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `kb_enrichment`。
- `POST /api/v1/knowledge/enrich`　documentId、modelId、modes → regionIds
- `EnrichResult enrich(ActorContext actor, EnrichCommand command)`

- [ ] V110-ENRICH-001　确定 kb_enrichment 读写范围、输入校验和 ENRICH_PARTIAL 失败夹具。
- [ ] V110-ENRICH-002　`asterloom-knowledge-ingestion` 接入 `enrich`。页图框选表格和图片，OCR 保留坐标，VLM 生成带来源的描述；语义切片和模拟问题写入影子索引，发布后联合检索。
- [ ] V110-ENRICH-003　`/studio/knowledge` · EnrichPanel 联调。模型失败保留文本索引，标注 ENRICH_PARTIAL；点击图文证据定位原页区域。

### S7

<a id="completions"></a>

#### 兼容调用与JavaSDK · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `app_alias`。
- `POST /v1/chat/completions`　model、messages、stream → id、choices
- `CompletionsResult completions(ActorContext actor, CompletionsCommand command)`

- [ ] V110-COMPLETIONS-001　确定 app_alias 读写范围、输入校验和 ALIAS_DENIED 失败夹具。
- [ ] V110-COMPLETIONS-002　`asterloom-platform` 接入 `completions`。开发者页映射可见模型别名到固定发布版本。支持同步与流式，SDK 实现取消、续读、上传和检索；复杂审批转原生 Run 接口。
- [ ] V110-COMPLETIONS-003　`/studio/platform` · CompletionsPanel 联调。未授予别名返回 ALIAS_DENIED；流结束只有一个结束标记。

### S8

<a id="replay-flow"></a>

#### 断点与流程验收 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `flow_breakpoint`。
- `POST /api/v1/workflow/replay-flow`　runId、nodeId、mode → replayId
- `ReplayFlowResult replayFlow(ActorContext actor, ReplayFlowCommand command)`

- [ ] V110-REPLAY-FLOW-001　确定 flow_breakpoint 读写范围、输入校验和 FRAME_GONE 失败夹具。
- [ ] V110-REPLAY-FLOW-002　`asterloom-workflow` 接入 `replayFlow`。调试时间线按断点前的帧复制隔离运行，展示变量差异，真实重跑须重新授权。
- [ ] V110-REPLAY-FLOW-003　`/studio/workflow` · ReplayFlowPanel 联调。模拟模式审批与外部写入次数均为零；快照缺失报 FRAME_GONE。

## 部署与验收

遵循[全局部署顺序](../../ARCHITECTURE.md)。新增配置目标 ASTERLOOM_WORKFLOW_ENABLED，演练时先关后开。前提为Graph 兼容性、可选沙箱镜像、模型组。未满足时保持功能关闭并记录具体诊断。

1. 在还原副本执行[增量设计](database.sql)对应的已评审迁移，比较前版关键行数、授权与版本摘要。
2. 仅对测试空间开放，复测以下场景。编辑文档审核流，复用检索、已发布 Agent 和子流程，人工批准后生成文件，失败节点可重跑。
3. 注入故障并核对结果。用同一图分别运行一次性任务与连续两轮会话，流程版本相同但会话变量互不污染。
4. 回退时禁用新发布，排空有界循环和人工等待，旧应用读原快照。变更前后记录镜像 digest、活动配置版本与未完成任务。

- [ ] 在前版数据副本及全新环境执行升级，保留迁移前后行数和校验摘要。
- [ ] 编辑文档审核流，复用检索、已发布 Agent 和子流程，人工批准后生成文件，失败节点可重跑。
- [ ] 用同一图分别运行一次性任务与连续两轮会话，流程版本相同但会话变量互不污染。
- [ ] 本版所有联调断言通过，补充越权、撤销和重复提交用例。
- [ ] 演练上文部署与回退步骤，确认前版主场景仍可执行。
- [ ] 附构建提交、环境版本、报告路径、阻塞项和验收人确认记录。

未满足的项保持未勾选。

**变更记录**　未发布。验收后补充提交、镜像、迁移、用例结果、回滚入口与用户确认。
