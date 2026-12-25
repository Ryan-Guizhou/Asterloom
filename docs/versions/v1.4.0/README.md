# v1.4.0 · Intelligence

设计待评审 · 业务任务 0/27 · 未验收

从错误回答创建脱敏样本，对比两个应用版本，审核候选经验并由用户手动发布，再用外部身份登录验证权限。不建设自动发布质量门禁，不迁移为微服务，不强制依赖 Peach。

[设计导航](../../README.md) · [全局架构与协议](../../ARCHITECTURE.md) · [增量 SQL](database.sql) · [OpenAPI](openapi.json)

**验收目标**　固定数据、资源和模型快照复算指标，低分展示警告但不自动阻止发布。

## 研发顺序

依赖 [v1.3.0](../v1.3.0/README.md) 的已验收契约，表和接口逐版累积。 各阶段按表中顺序实施。点击功能进入对应任务与验收。

| 阶段 | 任务卡，含接口、页面与失败路径 | 退出检查示例 |
|---|---|---|
| S0 | [历史样本兼容](#inventory) | 历史缺少模型版本报 SAMPLE_INCOMPLETE，仅隔离该样本 |
| S1 | [数据集与评测器](#dataset) | 隐含私人凭证报 SAMPLE_SENSITIVE，修改标签产生新版本 |
| S2 | [专项评测](#score) | 无证据时忠实度显示不可评估，裁判输出非法报 JUDGE_INVALID，不作零分 |
| S3 | [版本实验](#experiment) | 两侧标签版本不同报 DATASET_DRIFT；低分仅给建议仍可人工发布 |
| S4 | [链路回放与导出](#replay) | 模拟无记录结果报 FIXTURE_MISSING；导出故障不阻塞线上任务 |
| S5 | [候选经验提取](#propose-experience) | 含用户私密内容报 PRIVATE_SOURCE；未批准经验不得召回 |
| S6 | [策略优化建议](#optimize) | 无可比候选返回 NO_COMPARABLE_SAMPLE；建议不改当前发布指针 |
| S7 | [Peach单点登录](#bind-identity) | 同邮箱不同主体报 LINK_REQUIRED；SSO 中断时本地管理员仍能登录 |
| S8 | [治理闭环验收](#audit-cycle) | 删除原证据后只显示失效标记；跨空间导出报 LINEAGE_DENIED |

## 线上反馈转评测

反馈绑定 runId、评分、纠错、授权用途。管理员不能因排障权直接将私人会话收入共享样本。筛选已授权样本，去标识后按输入摘要分组拆分训练与保留集，冻结 datasetVersion、releaseDigest、promptVersion、modelRevision、indexId、seed、judgeVersion。来源撤回阻断后续读取与导出，保留脱敏计数。历史版本缺失进入排除列表，展示原因。

| 对象 | 判定 | 反例 |
|---|---|---|
| Agent / Skill | 成功条件逐项验证，比较工具名、规范化参数及实际回执 | 声称成功却未生成文件 |
| AgentFlow | 按输入 fixture 校验路径、分支集合与最终 schema | 汇合缺失一支 |
| 检索 / Embedding / Rerank | 相同标注集比较 Recall、Precision、MRR、NDCG 和拒答 | 无答案题命中错误证据 |
| 引用 / Prompt / 模型 | 逐句标注支撑证据，固定裁判量表及人工复核 | 引用存在但不支持结论 |

```text
for case in frozenDataset:
  run both variants with same permitted fixture and separate budget
  score rules → actual outcome → optional judge → human dispute
  keep invalid, timeout and skipped counts separate
report paired delta, success over all attempted cases, p50/p95, cost per success
```

Recall 为命中相关项数除以全部相关项数，Precision 分母固定 k，MRR 未命中计 0。DCG 使用 (2^rel−1)/log2(rank+1)，理想值为零单列。无答案准确率仅看无答案样本，引用准确率按可核对引用对计算。裁判输出 score、reason、evidenceIds，校验范围和引用，失败不隐式补分。只在有效配对样本上计算差异，同时展示缺失数量。评测与在线任务隔离额度，工具默认回放。

## 可观测性与优化

以 runId 对齐 Trace，节点尝试单独 Span，时间用单调时钟算时长。历史模式只读，模拟模式仅使用录制结果，真实模式新建 Run 并再次审批。OTel 批量导出设有界队列，积压记录丢弃计数，业务审计仍持久化。摘要、原文、凭证分别治理。候选经验包含前提、步骤、反例、证据和有效期，按空间内相似度及来源合并。人工确认后写 PROCEDURAL。优化建议只产生草稿，显示基线、样本量、成本和回退目标。没有基于评分的自动发布或自动拦截。

## 身份集成

先核实 Peach 实例的身份协议、签发者与组织标识；若支持 OIDC 授权码流程，使用成熟客户端校验 state、nonce、issuer、audience 和签名，主体唯一键 (issuer,subject)。其他协议经同一身份契约映射，未验证适配器默认关闭。禁止仅按邮箱合并账号。组织映射只授予显式配置的 Viewer 或 Editor，不映射平台管理员。撤销映射只删除来自该映射的授权并使旧缓存失效。演练外部身份不可用时的本地管理员应急登录。

### 质量、经验与企业集成的上线边界

| 功能 | 交付条件 |
|---|---|
| 实验 | 对比报告显示按任务成功率、工具选择及参数准确率、步骤数、费用、P95、召回与引用指标分组的有效样本及差异。无有效配对不输出优劣结论。 |
| 观测 | Basic 只看状态和用量，Standard 展示步骤和摘要，Debug 临时授权并设独立保留期限。断开 OTel 接收器后仍可从内部查看 Run 和安全审计。 |
| 经验 | 反馈 → 候选 → 去重与冲突 → 人工确认 → 受权检索 → 效果跟踪。允许生成 Prompt、Skill、流程模板和工具策略草稿，禁止直接替换发布指针。 |
| 企业身份 | Peach 外部主体初次绑定需本地验证，移除外部组织映射不撤销本地独立授权。关闭 SSO 后用户仍能按本地身份登录。 |

发布操作由用户决定。评测分数只提供建议；权限、配置及工具安全检查仍须通过。

## 执行与数据契约

### 调用顺序

```mermaid
sequenceDiagram
    Feedback->>Dataset: authorize and resolve
    Dataset->>Experiment: validate pinned input
    Experiment->>Reviewer: execute with budget
    Reviewer-->>Feedback: result or durable handle
```

### 状态迁移

```mermaid
stateDiagram-v2
    [*] --> CANDIDATE
    CANDIDATE --> REVIEWED
    REVIEWED --> APPROVED
    APPROVED --> AVAILABLE
    AVAILABLE --> RETIRED
    REVIEWED --> REJECTED
```

### 核心关系

```mermaid
erDiagram
    eval_dataset ||--o{ eval_experiment : freezes
    eval_dataset ||--o{ eval_score : scores
```

### 配置或测试样例

```json
{
  "metrics": [
    "recall@2",
    "mrr"
  ],
  "cases": [
    {
      "query": "差旅标准",
      "relevantChunkIds": [
        "a",
        "c"
      ],
      "observed": [
        "b",
        "a"
      ],
      "expected": {
        "recall": 0.5,
        "mrr": 0.5
      }
    }
  ],
  "seed": 41
}
```

### 评测血缘和外部成员

eval_evaluator 的 rubric 固化裁判版本、打分区间及引用规则。eval_trial 绑定样本、候选和 Run，eval_dispute 保留争议复核，不覆盖原始得分。memory_adoption 只在审批后建引用。外部组织授予的空间成员记录独立保存在 space_external_membership，不覆盖本地主动加入的 space_member。obs_export 的异常仅存脱敏错误码。

## 功能、接口与任务

每项按契约、服务、联调顺序完成。后一项默认依赖前一项联调完成，可提前准备独立夹具。任务号全局唯一。失败路径要求同时核查响应、状态与外部调用次数。

### S0

<a id="inventory"></a>

#### 历史样本兼容 · P0

- 调用边界　平台管理员。主表 `eval_inventory`。
- `POST /api/v1/quality/inventory`　sourceVersion、runIds → eligible、rejected
- `InventoryResult inventory(ActorContext actor, InventoryCommand command)`

- [ ] V140-INVENTORY-001　确定 eval_inventory 读写范围、输入校验和 SAMPLE_INCOMPLETE 失败夹具。
- [ ] V140-INVENTORY-002　`asterloom-quality` 接入 `inventory`。质量管理页检查历史 Run 的快照、授权、同意范围和证据版本，逐项标注缺失字段。
- [ ] V140-INVENTORY-003　`/studio/quality` · InventoryPanel 联调。历史缺少模型版本报 SAMPLE_INCOMPLETE，仅隔离该样本。

### S1

<a id="dataset"></a>

#### 数据集与评测器 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `eval_dataset`。
- `POST /api/v1/quality/dataset`　name、cases、evaluators → datasetId、revision
- `DatasetResult dataset(ActorContext actor, DatasetCommand command)`

- [ ] V140-DATASET-001　确定 eval_dataset 读写范围、输入校验和 SAMPLE_SENSITIVE 失败夹具。
- [ ] V140-DATASET-002　`asterloom-quality` 接入 `dataset`。标注台将脱敏反馈、标准答案、预期工具参数和授权证据冻结成新版本，选择规则、人工、模型或真实结果验证器。
- [ ] V140-DATASET-003　`/studio/quality` · DatasetPanel 联调。隐含私人凭证报 SAMPLE_SENSITIVE，修改标签产生新版本。

### S2

<a id="score"></a>

#### 专项评测 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `eval_score`。
- `POST /api/v1/quality/score`　datasetId、targetId、metrics → scores
- `ScoreResult score(ActorContext actor, ScoreCommand command)`

- [ ] V140-SCORE-001　确定 eval_score 读写范围、输入校验和 JUDGE_INVALID 失败夹具。
- [ ] V140-SCORE-002　`asterloom-quality` 接入 `score`。详情页分 Agent、流程、模型、Prompt、Skill、知识召回和引用展示逐例命中、成本、延迟；固定裁判模型版本和量表。
- [ ] V140-SCORE-003　`/studio/quality` · ScorePanel 联调。无证据时忠实度显示不可评估，裁判输出非法报 JUDGE_INVALID，不作零分。

### S3

<a id="experiment"></a>

#### 版本实验 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `eval_experiment`。
- `POST /api/v1/quality/experiment`　datasetId、candidates、seed → experimentId、pairs
- `ExperimentResult experiment(ActorContext actor, ExperimentCommand command)`

- [ ] V140-EXPERIMENT-001　确定 eval_experiment 读写范围、输入校验和 DATASET_DRIFT 失败夹具。
- [ ] V140-EXPERIMENT-002　`asterloom-quality` 接入 `experiment`。实验页对相同样本和随机种子做成对比较，记录失败数、均值、分位、成本及差异样本，独立队列限制并发。
- [ ] V140-EXPERIMENT-003　`/studio/quality` · ExperimentPanel 联调。两侧标签版本不同报 DATASET_DRIFT；低分仅给建议仍可人工发布。

### S4

<a id="replay"></a>

#### 链路回放与导出 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `obs_replay`。
- `POST /api/v1/quality/replay`　runId、mode、fromStep → replayId
- `ReplayResult replay(ActorContext actor, ReplayCommand command)`

- [ ] V140-REPLAY-001　确定 obs_replay 读写范围、输入校验和 FIXTURE_MISSING 失败夹具。
- [ ] V140-REPLAY-002　`asterloom-quality` 接入 `replay`。观测中心区分历史查看、模拟重放和授权重跑。关联模型和检索 Span，脱敏后异步发送 OTel，显示导出积压。
- [ ] V140-REPLAY-003　`/studio/quality` · ReplayPanel 联调。模拟无记录结果报 FIXTURE_MISSING；导出故障不阻塞线上任务。

### S5

<a id="propose-experience"></a>

#### 候选经验提取 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `memory_candidate`。
- `POST /api/v1/memory/propose-experience`　runId、feedbackId、summary → candidateId
- `ProposeExperienceResult proposeExperience(ActorContext actor, ProposeExperienceCommand command)`

- [ ] V140-PROPOSE-EXPERIENCE-001　确定 memory_candidate 读写范围、输入校验和 PRIVATE_SOURCE 失败夹具。
- [ ] V140-PROPOSE-EXPERIENCE-002　`asterloom-memory` 接入 `proposeExperience`。反馈页筛选成功与失败案例，按来源与相似度去重，展示适用范围、反例和依赖，人工确认后新增程序性记忆。
- [ ] V140-PROPOSE-EXPERIENCE-003　`/studio/memory` · ProposeExperiencePanel 联调。含用户私密内容报 PRIVATE_SOURCE；未批准经验不得召回。

### S6

<a id="optimize"></a>

#### 策略优化建议 · P1

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `model_suggestion`。
- `POST /api/v1/model/optimize`　experimentId、objective、constraints → proposalId
- `OptimizeResult optimize(ActorContext actor, OptimizeCommand command)`

- [ ] V140-OPTIMIZE-001　确定 model_suggestion 读写范围、输入校验和 NO_COMPARABLE_SAMPLE 失败夹具。
- [ ] V140-OPTIMIZE-002　`asterloom-model` 接入 `optimize`。建议面板按质量下限、成本、延迟排序，生成路由、Prompt、Skill 或流程的独立草稿，附实验样本与回退目标。
- [ ] V140-OPTIMIZE-003　`/studio/model` · OptimizePanel 联调。无可比候选返回 NO_COMPARABLE_SAMPLE；建议不改当前发布指针。

### S7

<a id="bind-identity"></a>

#### Peach单点登录 · P1

- 调用边界　已绑定一次性登录事务的浏览器。主表 `sys_identity`。
- `POST /api/v1/platform/bind-identity`　issuer、callbackId → userId
- `BindIdentityResult bindIdentity(ActorContext actor, BindIdentityCommand command)`

- [ ] V140-BIND-IDENTITY-001　确定 sys_identity 读写范围、输入校验和 LINK_REQUIRED 失败夹具。
- [ ] V140-BIND-IDENTITY-002　`asterloom-platform` 接入 `bindIdentity`。登录页保留本地入口。服务端验证受信颁发者、受众和一次性事务，用主体绑定本地账号，外部组织仅通过管理员映射加入空间。
- [ ] V140-BIND-IDENTITY-003　`/studio/platform` · BindIdentityPanel 联调。同邮箱不同主体报 LINK_REQUIRED；SSO 中断时本地管理员仍能登录。

### S8

<a id="audit-cycle"></a>

#### 治理闭环验收 · P0

- 调用边界　平台管理员。主表 `eval_cycle`。
- `POST /api/v1/quality/audit-cycle`　feedbackId、experimentId、releaseId → lineage
- `AuditCycleResult auditCycle(ActorContext actor, AuditCycleCommand command)`

- [ ] V140-AUDIT-CYCLE-001　确定 eval_cycle 读写范围、输入校验和 LINEAGE_DENIED 失败夹具。
- [ ] V140-AUDIT-CYCLE-002　`asterloom-quality` 接入 `auditCycle`。审计页从反馈定位样本、候选、确认记录、优化草稿和人工发布版本，逐段验证访问权限。
- [ ] V140-AUDIT-CYCLE-003　`/studio/quality` · AuditCyclePanel 联调。删除原证据后只显示失效标记；跨空间导出报 LINEAGE_DENIED。

## 部署与验收

遵循[全局部署顺序](../../ARCHITECTURE.md)。新增配置目标 ASTERLOOM_EVALUATION_ENABLED，演练时先关后开。前提为隔离评测池、OTel 接收器、Peach 测试身份。未满足时保持功能关闭并记录具体诊断。

1. 在还原副本执行[增量设计](database.sql)对应的已评审迁移，比较前版关键行数、授权与版本摘要。
2. 仅对测试空间开放，复测以下场景。从错误回答创建脱敏样本，对比两个应用版本，审核候选经验并由用户手动发布，再用外部身份登录验证权限。
3. 注入故障并核对结果。固定数据、资源和模型快照复算指标，低分展示警告但不自动阻止发布。
4. 回退时停评测队列与外部登录，恢复本地入口及模型路由快照，不删除标注。变更前后记录镜像 digest、活动配置版本与未完成任务。

- [ ] 在前版数据副本及全新环境执行升级，保留迁移前后行数和校验摘要。
- [ ] 从错误回答创建脱敏样本，对比两个应用版本，审核候选经验并由用户手动发布，再用外部身份登录验证权限。
- [ ] 固定数据、资源和模型快照复算指标，低分展示警告但不自动阻止发布。
- [ ] 本版所有联调断言通过，补充越权、撤销和重复提交用例。
- [ ] 演练上文部署与回退步骤，确认前版主场景仍可执行。
- [ ] 附构建提交、环境版本、报告路径、阻塞项和验收人确认记录。

未满足的项保持未勾选。

**变更记录**　未发布。验收后补充提交、镜像、迁移、用例结果、回滚入口与用户确认。
