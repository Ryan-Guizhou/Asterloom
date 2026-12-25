# v1.3.0 · Autonomous

设计待评审 · 业务任务 0/27 · 未验收

用户要求分析三份材料，确认计划后并行委派两名研究者，重启后续跑，审核者退回一节并重新验证。不允许经验自动改变授权或无人确认新增外部副作用。

[设计导航](../../README.md) · [全局架构与协议](../../ARCHITECTURE.md) · [增量 SQL](database.sql) · [OpenAPI](openapi.json)

**验收目标**　中途撤销授权只阻止受影响任务，恢复时保留已完成证据，父任务取消后没有新工具调用。

## 研发顺序

依赖 [v1.2.0](../v1.2.0/README.md) 的已验收契约，表和接口逐版累积。 各阶段按表中顺序实施。点击功能进入对应任务与验收。

| 阶段 | 任务卡，含接口、页面与失败路径 | 退出检查示例 |
|---|---|---|
| S0 | [协作框架验证](#compare-engine) | 同一步出现两个工具控制者报 LOOP_CONFLICT，保留原框架 |
| S1 | [只读规划及编辑](#plan) | 确认旧修订报 PLAN_STALE；确认前业务写操作计数为零 |
| S2 | [路由与动态重规划](#replan) | 修改已发动作报 IMMUTABLE_EFFECT；两轮无新证据后暂停等待输入 |
| S3 | [多Agent委派](#delegate) | 递归超限报 DELEGATION_LIMIT；两个子任务不能同时耗尽同一余额 |
| S4 | [人工接管](#intervene) | 过期确认报 WAIT_EXPIRED，重复提交同决策只恢复一次 |
| S5 | [任务树恢复](#resume) | 停机前已发无回执操作报 EFFECT_UNKNOWN；断点前成功分支不重跑 |
| S6 | [长期记忆治理](#remember) | 同名偏好冲突标记 MEMORY_CONFLICT，删除后向量不再命中，旧摘要需失效 |
| S7 | [追加要求及多模态产物](#steer) | 指令在工具执行中到达不会回滚已确认动作；越权附件报 ARTIFACT_DENIED |
| S8 | [交付验证](#verify-result) | 只有助手文本而没有业务回执报 EVIDENCE_MISSING，不标完成 |

## 规划和变更

左侧任务按应用分组，主区域显示问题与可验证的操作摘要，右侧在计划、产物、审批之间切换。Plan 模式只读调研，先消除可通过检索回答的问题，再询问真正影响执行的选择。保存 Markdown 与 tasks[]，每项含 key、dependsOn、goal、capabilities、expectedOutput、criteria、costCeiling。Markdown 只编辑目标与解释，结构化任务约束执行。编辑后必须展示依赖差异并再次确认，摘要覆盖二者。确认由原 Plan 创建新 Agent Run，始终能定位原修订。

路由先按用户选择和权限过滤，再按任务标签、工具 schema、知识范围筛选，语义候选同分按稳定 ID；不确定才调用分类模型。不确定且涉及写入先询问。策略有 DIRECT、REACT、PLAN_EXECUTE、PLAN_EXECUTE_REPLAN、SUPERVISOR。重新规划保留成功步骤、产物及回执；变更已完成动作只能通过新任务申请补偿。新增权限、上调费用或改变目标重新确认。两轮同摘要且无新证据进入 WAITING。

## 委派和人工接管

Sequential 传递明确输出；Parallel 按任务 key 合并；Supervisor 只分配已注册能力；Handoff 转让当前执行权时递增 fence；Review 只能给出通过或带证据的退回。讨论设轮次上限。子任务输入为最小授权引用集，子任务权限为父、用户、发布、工具的交集。默认深度 5、并行 4，父子通过同一预算台账预占和结算。Alibaba 先跑离线委派、重复 tool、取消、恢复四组用例。只有实际缺口和兼容性验证均成立才采用 AgentScope。

```text
onResume(root, revision):
  lock root and compare revision, acquire new lease
  read pinned release, plan version, checkpoint and children
  stop cancelled branches and reauthorize pending references
  reconcile any outstanding external invocation before scheduling it
  restore deepest unresolved frame, recompute joins from unique task keys
  enqueue only missing ready tasks, append recovery event atomically
```

Checkpoint.frame.format=2 增加 planVersion、taskKeys、joinSet、pendingInvocationIds、waitId、usageCursor。旧版 format=1 视为空子树。补充输入、计划确认、工具审批、结果审核、异常裁决、人工接管均写 run_wait，等待期释放线程。恢复校验期限、操作者、摘要和 revision。任务进行中追加指令按序列在下一安全边界消费。取消向下传播，已发送请求仍需核对。

## 记忆与产物

Working 存在帧中，Short-term 保存消息及摘要；Episodic 来源于历史任务，Semantic 表示稳定事实，Procedural 只读经审核经验。存储 scope、来源 ID、时间、可信度、冲突组、失效策略及向量空间。按当前用户、空间、应用、会话权限预过滤，按相关性和新鲜度排序，冲突不自动覆盖；用户可查看、编辑、删除或关闭。删除先阻断召回，再清向量及衍生摘要。产物经扫描后进入版本列表，可比对、下载或授权分享。验收要求引用真实工具回执、文件版本或测试结果，缺证据进入补充或重新规划。

### 长任务场景验收

1. Plan 模式只读检索三份授权材料，提出缺失条件并展示可编辑的计划。用户确认时同时冻结任务图和 Markdown 摘要，修改后旧确认不得使用。
2. 路由同时过滤模型、知识库、工具和子智能体。可使用 Supervisor、顺序、并行、Router、Handoff、Review 或有界讨论，父任务冻结授权上限，子任务拥有独立上下文。
3. 研究任务 A 已成功、B 在外部操作后失联。杀进程后从父子快照恢复，A 不重做，B 先核对。用户追加要求只影响后续未完成步骤。执行期间切换会话不取消任务。
4. 当用户拒绝、修改参数或人工接管时，系统展示差异与受影响分支并重新校验。对无法确认的外部结果保留人工裁决，模型文本不得直接把任务改成成功。
5. 逐项核验文件版本、图文证据、实际回执和审批记录。记忆按用户、空间、应用、Agent、会话和任务分别过滤。新任务不能取回另一成员的历史文件或长期偏好。

## 执行与数据契约

### 调用顺序

```mermaid
sequenceDiagram
    Client->>Planner: authorize and resolve
    Planner->>Dispatcher: validate pinned input
    Dispatcher->>Verifier: execute with budget
    Verifier-->>Client: result or durable handle
```

### 状态迁移

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> CONFIRMED
    CONFIRMED --> RUNNING
    RUNNING --> WAITING
    WAITING --> RUNNING
    RUNNING --> VERIFYING
    VERIFYING --> SUCCEEDED
    VERIFYING --> WAITING
```

### 核心关系

```mermaid
erDiagram
    run_instance ||--o{ run_child : delegates
    run_instance ||--o{ run_checkpoint : persists
```

### 配置或测试样例

```json
{
  "goal": "核对报告",
  "tasks": [
    {
      "key": "review",
      "dependsOn": [],
      "goal": "校验引用",
      "capabilities": [
        "retrieve"
      ],
      "expectedOutput": "evidence",
      "criteria": [
        "引用可访问"
      ],
      "costCeiling": 1
    }
  ]
}
```

### 计划、委派与记忆

run_plan_binding 固定被确认的计划摘要。run_budget 以根 Run 为锁顺序起点，分配子预算时同步扣减可用余额，子项结束只释放未用部分，model_usage 是结算事实。run_handoff 递增 fence 使旧调度者不能继续提交。memory_origin 记录版本证据、置信度及冲突组，向量空间不匹配时禁用该路召回。

## 功能、接口与任务

每项按契约、服务、联调顺序完成。后一项默认依赖前一项联调完成，可提前准备独立夹具。任务号全局唯一。失败路径要求同时核查响应、状态与外部调用次数。

### S0

<a id="compare-engine"></a>

#### 协作框架验证 · P0

- 调用边界　平台管理员。主表 `run_engine_trial`。
- `POST /api/v1/runtime/compare-engine`　fixtureId、engine → metrics
- `CompareEngineResult compareEngine(ActorContext actor, CompareEngineCommand command)`

- [ ] V130-COMPARE-ENGINE-001　确定 run_engine_trial 读写范围、输入校验和 LOOP_CONFLICT 失败夹具。
- [ ] V130-COMPARE-ENGINE-002　`asterloom-runtime` 接入 `compareEngine`。验证页对同一离线工具轨迹比较 Alibaba 与 AgentScope 候选，观察授权、取消、状态和依赖树；不注册第二个自动循环。
- [ ] V130-COMPARE-ENGINE-003　`/studio/runtime` · CompareEnginePanel 联调。同一步出现两个工具控制者报 LOOP_CONFLICT，保留原框架。

### S1

<a id="plan"></a>

#### 只读规划及编辑 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_plan`。
- `POST /api/v1/runtime/plan`　goal、markdown、tasks → planId、revision
- `PlanResult plan(ActorContext actor, PlanCommand command)`

- [ ] V130-PLAN-001　确定 run_plan 读写范围、输入校验和 PLAN_STALE 失败夹具。
- [ ] V130-PLAN-002　`asterloom-runtime` 接入 `plan`。Plan 面板先调研和澄清，再展示 Markdown 与任务图。编辑后重算依赖及验收条件，展示受影响集合，确认固定摘要。
- [ ] V130-PLAN-003　`/client/tasks` · PlanPanel 联调。确认旧修订报 PLAN_STALE；确认前业务写操作计数为零。

### S2

<a id="replan"></a>

#### 路由与动态重规划 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_plan_change`。
- `POST /api/v1/runtime/replan`　planId、reason、proposed → revision、needsApproval
- `ReplanResult replan(ActorContext actor, ReplanCommand command)`

- [ ] V130-REPLAN-001　确定 run_plan_change 读写范围、输入校验和 IMMUTABLE_EFFECT 失败夹具。
- [ ] V130-REPLAN-002　`asterloom-runtime` 接入 `replan`。进度面板按显式选择、规则、语义、模型顺序路由。验证器退回时只重排未完成依赖，新增成本和外部写重新确认。
- [ ] V130-REPLAN-003　`/studio/runtime` · ReplanPanel 联调。修改已发动作报 IMMUTABLE_EFFECT；两轮无新证据后暂停等待输入。

### S3

<a id="delegate"></a>

#### 多Agent委派 · P0

- 调用边界　内部受控主体，用户仅可通过上层授权操作发起。主表 `run_child`。
- `POST /api/v1/runtime/delegate`　parentId、strategy、assignees → children
- `DelegateResult delegate(ActorContext actor, DelegateCommand command)`

- [ ] V130-DELEGATE-001　确定 run_child 读写范围、输入校验和 DELEGATION_LIMIT 失败夹具。
- [ ] V130-DELEGATE-002　`asterloom-runtime` 接入 `delegate`。协作树选择顺序、并行、移交、路由、审核或 Supervisor。原子划拨预算，子任务只读授权材料，按任务 ID 合并结果。
- [ ] V130-DELEGATE-003　`/studio/runtime` · DelegatePanel 联调。递归超限报 DELEGATION_LIMIT；两个子任务不能同时耗尽同一余额。

### S4

<a id="intervene"></a>

#### 人工接管 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_wait`。
- `POST /api/v1/runtime/intervene`　runId、waitId、decision、changes → nextState
- `InterveneResult intervene(ActorContext actor, InterveneCommand command)`

- [ ] V130-INTERVENE-001　确定 run_wait 读写范围、输入校验和 WAIT_EXPIRED 失败夹具。
- [ ] V130-INTERVENE-002　`asterloom-runtime` 接入 `intervene`。待办卡展示缺失输入、审批、异常或交付物，接管时冻结版本，记录操作者和差异，修改参数使旧审批作废。
- [ ] V130-INTERVENE-003　`/client/tasks` · IntervenePanel 联调。过期确认报 WAIT_EXPIRED，重复提交同决策只恢复一次。

### S5

<a id="resume"></a>

#### 任务树恢复 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_checkpoint`。
- `POST /api/v1/runs/resume`　runId、checkpointId、revision → resumed
- `ResumeResult resume(ActorContext actor, ResumeCommand command)`

- [ ] V130-RESUME-001　确定 run_checkpoint 读写范围、输入校验和 EFFECT_UNKNOWN 失败夹具。
- [ ] V130-RESUME-002　`asterloom-runtime` 接入 `resume`。任务详情恢复父子树，核对租约、分支、工具回执和权限，先接管最深未完成帧，再重算汇合计数。
- [ ] V130-RESUME-003　`/client/tasks` · ResumePanel 联调。停机前已发无回执操作报 EFFECT_UNKNOWN；断点前成功分支不重跑。

### S6

<a id="remember"></a>

#### 长期记忆治理 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `memory_entry`。
- `POST /api/v1/memory/remember`　scope、kind、content、sourceId → entryId
- `RememberResult remember(ActorContext actor, RememberCommand command)`

- [ ] V130-REMEMBER-001　确定 memory_entry 读写范围、输入校验和 MEMORY_CONFLICT 失败夹具。
- [ ] V130-REMEMBER-002　`asterloom-memory` 接入 `remember`。个人记忆页允许关闭、编辑、删除；保存事实来源、有效期与冲突组，长期检索按用户、空间、应用作用域过滤后排序。
- [ ] V130-REMEMBER-003　`/client/tasks` · RememberPanel 联调。同名偏好冲突标记 MEMORY_CONFLICT，删除后向量不再命中，旧摘要需失效。

### S7

<a id="steer"></a>

#### 追加要求及多模态产物 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_instruction`。
- `POST /api/v1/runtime/steer`　runId、message、artifactIds → sequence
- `SteerResult steer(ActorContext actor, SteerCommand command)`

- [ ] V130-STEER-001　确定 run_instruction 读写范围、输入校验和 ARTIFACT_DENIED 失败夹具。
- [ ] V130-STEER-002　`asterloom-runtime` 接入 `steer`。左侧任务线程可切换，中间展示步骤，右侧审阅文件、图像和版本差异。追加要求排入下一个安全边界，重算受影响任务。
- [ ] V130-STEER-003　`/client/tasks` · SteerPanel 联调。指令在工具执行中到达不会回滚已确认动作；越权附件报 ARTIFACT_DENIED。

### S8

<a id="verify-result"></a>

#### 交付验证 · P0

- 调用边界　内部受控主体，用户仅可通过上层授权操作发起。主表 `run_verdict`。
- `POST /api/v1/runtime/verify-result`　runId、criteria、evidence → passed、missing
- `VerifyResultResult verifyResult(ActorContext actor, VerifyResultCommand command)`

- [ ] V130-VERIFY-RESULT-001　确定 run_verdict 读写范围、输入校验和 EVIDENCE_MISSING 失败夹具。
- [ ] V130-VERIFY-RESULT-002　`asterloom-runtime` 接入 `verifyResult`。验收面板逐条绑定可核查产物和外部回执；缺少证据时重新规划或询问用户。
- [ ] V130-VERIFY-RESULT-003　`/client/tasks` · VerifyResultPanel 联调。只有助手文本而没有业务回执报 EVIDENCE_MISSING，不标完成。

## 部署与验收

遵循[全局部署顺序](../../ARCHITECTURE.md)。新增配置目标 ASTERLOOM_AUTONOMY_ENABLED，演练时先关后开。前提为子任务额度、计划档案、记忆开关。未满足时保持功能关闭并记录具体诊断。

1. 在还原副本执行[增量设计](database.sql)对应的已评审迁移，比较前版关键行数、授权与版本摘要。
2. 仅对测试空间开放，复测以下场景。用户要求分析三份材料，确认计划后并行委派两名研究者，重启后续跑，审核者退回一节并重新验证。
3. 注入故障并核对结果。中途撤销授权只阻止受影响任务，恢复时保留已完成证据，父任务取消后没有新工具调用。
4. 回退时暂停新委派，先核对已发操作。format=2 任务保持冻结，禁止旧执行器消费。变更前后记录镜像 digest、活动配置版本与未完成任务。

- [ ] 在前版数据副本及全新环境执行升级，保留迁移前后行数和校验摘要。
- [ ] 用户要求分析三份材料，确认计划后并行委派两名研究者，重启后续跑，审核者退回一节并重新验证。
- [ ] 中途撤销授权只阻止受影响任务，恢复时保留已完成证据，父任务取消后没有新工具调用。
- [ ] 本版所有联调断言通过，补充越权、撤销和重复提交用例。
- [ ] 演练上文部署与回退步骤，确认前版主场景仍可执行。
- [ ] 附构建提交、环境版本、报告路径、阻塞项和验收人确认记录。

未满足的项保持未勾选。

**变更记录**　未发布。验收后补充提交、镜像、迁移、用例结果、回滚入口与用户确认。
