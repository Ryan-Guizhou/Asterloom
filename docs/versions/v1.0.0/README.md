# v1.0.0 · Foundation

设计待评审 · 业务任务 0/66 · 未验收

在个人空间上传制度 PDF，完成双流水线发布，创建并发布带检索工具的 Agent，在独立页面追问并定位原文。不提供通用流程画布、外部 Skill 安装或自主重规划。

[设计导航](../../README.md) · [全局架构与协议](../../ARCHITECTURE.md) · [增量 SQL](database.sql) · [OpenAPI](openapi.json)

**验收目标**　直接调用未授权文件应失败，重启后恢复至最后成功批次，失败索引不影响在线回答。

## 研发顺序

先核对[历史迁移](../../ARCHITECTURE.md#section-8)，再在独立数据库副本中分配正式迁移号。 各阶段按表中顺序实施。点击功能进入对应任务与验收。

| 阶段 | 任务卡，含接口、页面与失败路径 | 退出检查示例 |
|---|---|---|
| S0 | [校验部署基线](#baseline) | 同一库重复核对摘要一致；V3 校验冲突返回 HISTORY_DRIFT，禁止写库 |
| S1 | [创建账号及默认空间](#register) · [邀请协作成员](#invite) · [跨空间显式授权](#grant) | 撤销引用后已打开页面重新取数返回 GRANT_REVOKED；复制品无源密钥 |
| S2 | [登记并探测模型](#deploy-model) · [预算与模型调用](#invoke-model) · [定时与异步调度](#schedule) · [暂存与分片上传](#start-upload) | 中断后列出缺片重传；同号不同摘要报 PART_CONFLICT |
| S3 | [扫描隔离与晋升](#scan-file) · [清理与对象核对](#sweep) · [双流水线版本](#save-pipeline) · [文档解析清洗](#parse) · [切片向量化及恢复](#index-batch) | 重放第三批块数不变；模型版本不同报 VECTOR_SPACE_MISMATCH |
| S4 | [在线切换索引](#publish-index) · [混合检索与原文证据](#retrieve) · [召回基准](#benchmark) | 相关集 A、C，前二 B、A 时三项均为 0.5；无标注集报 LABELS_REQUIRED |
| S5 | [创建及发布智能体](#release-agent) · [对话及单智能体执行](#run) · [工具审批及核对](#approve) | 篡改参数报 ACTION_CHANGED；重复同意不重复写外部系统 |
| S6 | [独立页面与开放调用](#issue-key) | 撤销后新请求报 KEY_REVOKED；刷新列表不返回明文 |
| S7 | [执行链路及脱敏](#trace) | 注入测试凭证不会出现在导出结果；缺少审计原因报 AUDIT_REASON_REQUIRED |
| S8 | [部署验收](#readiness) | 健康接口成功但扫描离线标记 SCANNER_OFFLINE；恢复后真实上传问答通过 |

## 先跑通最短垂直路径

管理员在空库初始化本地账号，用户甲创建“制度”空间并邀请乙为 Viewer。甲绑定模型和已扫描的 PDF，以标题切片创建索引 A。甲在 Agent 草稿中绑定知识库，发布后乙询问差旅制度。先验收乙能看答案、定位原页、没有下载权时不能获得链接，再测试撤销成员后的事件续读。管理员诊断只读，history 为部署清单对照项，服务端重查实际值。

## 账号、模型、发布

注册事务使用规范化 login 的唯一约束，用户默认空间以部分唯一索引保证唯一。空间 kind 为 PERSONAL 或 COLLAB，个人空间禁止邀请。邀请码由站内身份和 invitationId 绑定，有效 48 小时，接受 CAS 后写成员。撤销最后一个 Owner 前必须移交。创建者可以在资源页复制草稿或授权 USE、VIEW、EDIT、PUBLISH、DOWNLOAD，显式收回后递增权限代次。

供应商适配器按 definition.kind 选择。登记实例时 providerId + kind 在只有一个定义时自动解析，否则选择定义后调用实例 CRUD。模型探针使用固定无敏感输入，CHAT 验证流结束，EMBEDDING 校验有限向量和维度，RERANK 校验合法原序号，OCR 校验页框，IMAGE/TTS 校验文件类型，ASR 校验转写与语言，VISION 用样例图问答。每种至少一个真实成功探针。模型分组绑定同类实例，优先级升序，同级按权重选取，失败前检查调用是否已产生外部动作。向量空间由模型、版本、维度、归一化方式及预处理摘要组成，任何变更重建索引。

应用草稿持有 modelGroupId、promptVersion、datasetIds、toolBindings、maxSteps 和响应策略。1.0 的 Prompt 版本保存于应用快照，1.1 升级时逐个提取并校验展开后文本。发布事务 CAS 修改活动指针，历史 Run 读取原版本，权限读取当前值。Auto 首版按明确应用、只读问答、可用工具顺序选择，无隐式提权。

## 文件处理与治理

默认 8 MiB 分片，末片可短，限制单文件 100 MiB、展开后 512 MiB、2000 页，可按空间向下调。先保留额度，客户端按缺片列表重传。完成请求锁 upload，逐段核对字节数、顺序与摘要。安全扫描使用对固定对象版本的只读流；禁止按可变路径先扫后替换。禁止可执行附件、宏、路径逃逸及嵌套压缩。URL 来源经受限下载器重新走同一入口。定时清理须与晋升共用 CAS。

| 状态 | 条件与动作 |
|---|---|
| UPLOADING → STAGED | 全部片号连续，摘要通过，冻结版本 |
| STAGED → SCANNING | 扫描器取得租约，离线保持阻断 |
| SCANNING → QUARANTINED | 风险命中，撤销任何解析与下载资格，默认删除样本留审计 |
| SCANNING → PROMOTING → SAFE | 正式对象 stat 复核，提交引用后释放暂存 |
| EXPIRED → DELETING → DELETED | 无有效租约、无引用且无晋升，删除指定版本后再次核对 |

每 30 分钟回收超过 24 小时的中断上传，每小时核对废弃分片和隔离对象，每日双向核对数据库与存储清单。对象无业务记录先登记，第二次扫描且超过宽限期再删。临时会话附件只随授权转为正式文档。去重在 space_id、可见范围、摘要相同时生效，按摘要事务锁串行建引用，最后一个引用消失后进入清理队列。

## 双画布的受控节点

入库固定 Source → Guard → Parse → Clean → Review → Chunk → Enrich → Embed/FTS → Verify → Publish。检索固定 Scope → Query → Retrieve → Fuse → Rank → Expand → Evidence。仅放开解析路由、增强、改写、分支召回与重排策略。禁用可选阶段仍检查输入输出类型。画布保存的是节点及配置，系统注入不可删除的守卫。版本一经绑定不修改，变更生成新 series 版本。

解析适配器输出 Block{id,type,text,page,bbox,headingPath,tableCells,sourceOffsets,confidence}。PDF/Office 按页和结构抽取，CSV/Excel 保留工作表与表头，HTML 去脚本导航，Markdown 保留代码围栏。扫描页走 OCR。统一换行和控制符，按跨页频率标出页眉，保留清洗前后位置区间。代码与表格不合并空白。低置信、隐藏指令和异常重复送 REVIEW，审查结论绑定原始摘要。标题分段后递归切分，初值 512 tokens、重叠 64，父段保留章节引用。切片键含文档版本、策略摘要和 ordinal。

批次默认 32 个块，先校验所有向量再提交。检索用绑定版本的授权文档 ID 集合作为各路候选约束，中文分词结果与原始类名、字段标识符并存。初期以 pgvector 精确余弦排序作基线，按维度固定后验证分区 ANN 召回损失。全文 GIN 与原词精确匹配分别计分。推荐默认值如下。

```text
scope = authorized(actor, requestedDatasets, activeIndexVersions)
for query in distinct(original, optionalRewrites):
  for channel in lexical, vector, exact:
    for rank, hit in enumerate(channel.top(scope, query, 40), start=1):
      score[hit.versionedChunkId] += weight[channel] / (60 + rank)
candidates = stableSort(score DESC, chunkId ASC).take(30)
hits = optionalRerank(candidates).take(limit)
return reauthorize(expandSameDocument(hits), actor)
```

简单精确查询可以跳过向量，禁止在无命中时放宽授权。证据含 chunkId、documentVersion、page、bbox、quote、score、sourceRef。模型只引用已有证据编号，服务端验证绑定，无证据时明确未找到。下载与预览分别校验。benchmark.cases 是 query、relevantChunkIds 的数组，空相关集单列拒答样本。

## 调试界面

左栏资源树，中间双流水线画布，右栏节点参数，下方按页切换原文、清洗差异、切片与召回分数。失败节点显示批次与可重试状态。发布索引前显示文档差异和未通过复核的条目。Run 详情按模型、证据、审批、工具分段，独立 Web App 不展示编辑入口。

### 对照首版需求后补充的交付路径

| 所属任务 | 实现约束 | 额外验收 |
|---|---|---|
| REGISTER / INVITE | 登录按用户建立会话，普通用户创建空间、切换、移交和销户均保留审计。管理员访问私人记录先填原因，管理模型可重置密钥，不能取明文。 | 两个账号、两个空间、同一 Agent，乙只能看到自己会话；切换时丢弃甲的迟到事件。 |
| GRANT | 每次下载按 file_reference 反查资源，文件物理去重不合并 ACL。清理引用后只有最后一个业务引用消失才回收对象。 | 同内容跨空间各自授权，撤销协作空间访问不影响个人副本。 |
| DEPLOY-MODEL | 三类所有权为公共、个人、空间。供应商下配置定义，实例固定定义和凭证，分组选实例。七类最低要求分别做真实 Chat、Rerank、Embedding、Image、OCR、ASR、TTS 调用与用量断言。 | ASR 提交受权语音，TTS 产生可审阅音频引用；Vision 以图片问答探针核定。 |
| START-UPLOAD / SWEEP | 存储实例通过 Local、MinIO、S3 适配器统一读写、stat、分片、按版本删。staging、quarantine、originals、processed、temporary、artifacts 分开授权。 | 清理前台账含候选数、过期、租约跳过数、回收容量和失败列表。模拟对象已删而 DB 更新失败后重试。 |
| SAVE-PIPELINE / PARSE | 两张受控画布支持默认模板、版本绑定、局部覆盖、单节点试跑、查看中间产物及批次重试。支持 TXT、Markdown、HTML、PDF、Word、Excel、CSV、PPT、OCR、批量文件和受控 URL。 | 用代码、表格、乱码、重复页眉及疑似提示注入夹具，检查原文位置、清洗差异和人工审核。 |
| RUN / RELEASE-AGENT | 建立短期会话记忆与可变 Prompt 草稿，调试不修改已发布应用。基础工具支持只读时间、检索、文件预览和需人确认的受控写操作。 | SSE 断线重连、流取消、工具结果未知、旧版本回放及审批失效各一例。 |
| TRACE / BENCHMARK | Studio 提供风险、重复、失败、索引、清理和容量治理列表。召回按版本显示 Recall、Precision、MRR，失败通道不计为正常无命中。 | 点击低分用例可追踪到文档版本、授权、各路分数与原页。 |

### 双流水线的发布事务

开始构建时把解析、清洗、切片、向量空间、文件版本和检索配置分别计算摘要。只改召回阈值时复用索引，切片或向量参数变化必须重建。所有批次成功后先比对 manifest，再在短事务中核对当前指针和 revision、设置新指针、记录审计。已有请求读取固定的 index_id，回复前再次排除已经撤权或删除的文档。失效版本在无读取租约且无保留引用后回收。

## 执行与数据契约

### 调用顺序

```mermaid
sequenceDiagram
    Client->>Runtime: authorize and resolve
    Runtime->>Knowledge: validate pinned input
    Knowledge->>Model: execute with budget
    Model-->>Client: result or durable handle
```

### 状态迁移

```mermaid
stateDiagram-v2
    [*] --> UPLOADING
    UPLOADING --> STAGED
    STAGED --> SCANNING
    SCANNING --> PROMOTING
    PROMOTING --> SAFE
    SCANNING --> QUARANTINED
```

### 核心关系

```mermaid
erDiagram
    space ||--o{ kb_dataset : owns
    kb_dataset ||--o{ kb_document : includes
    kb_document ||--o{ kb_chunk : segments
```

### 配置或测试样例

```json
{
  "kind": "INGEST",
  "nodes": [
    "Source",
    "Guard",
    "Parse",
    "Clean",
    "Review",
    "Chunk",
    "Enrich",
    "Embed",
    "Verify",
    "Publish"
  ],
  "params": {
    "chunk": {
      "size": 512,
      "overlap": 64
    },
    "batch": 32
  },
  "retrieval": {
    "nodes": [
      "Scope",
      "Query",
      "Retrieve",
      "Fuse",
      "Rank",
      "Expand",
      "Evidence"
    ],
    "params": {
      "channels": [
        "vector",
        "lexical",
        "exact"
      ],
      "rrfK": 60
    }
  }
}
```

### 归属、文件与执行的辅助表

sys_resource 是授权目录，业务主键作为 resource_id；visibility 取 PRIVATE、SPACE 或 SPECIFIED。sys_resource_acl 只记录例外授权，跨空间授权还要求 space_grant。resource 与业务记录同事务或经 outbox 建立，未完成登记前拒绝读取。sys_session 存撤销记录，sys_preference 存语言、主题及长期记忆开关。sys_share 仅显式分享指定字段，不转让原始凭证。

file_scan 按不可变上传版本与扫描引擎版本记录，file_promotion 以 upload_id 去重。visibility_key 由服务端计算，去重命中仍新建业务引用。kb_source 的地址不得含密钥。kb_review 以文档摘要约束复核；kb_pipeline_binding 为绑定事实，dataset 的 ingestion_id、retrieval_id 与 overrides 是同事务更新的当前投影。kb_citation 仅引用本次检索的块。job_history 固化调度版本，job_outbox 仅在消费确认后标记送达。基础审批与产物由 run_approval、run_artifact 管理。

## 功能、接口与任务

每项按契约、服务、联调顺序完成。后一项默认依赖前一项联调完成，可提前准备独立夹具。任务号全局唯一。失败路径要求同时核查响应、状态与外部调用次数。

### S0

<a id="baseline"></a>

#### 校验部署基线 · P0

- 调用边界　平台管理员。仅执行只读诊断。
- `POST /api/v1/platform/baseline`　profile、history → report
- `BaselineResult baseline(ActorContext actor, BaselineCommand command)`

- [ ] V100-BASELINE-001　确定只读诊断范围、输入校验和 HISTORY_DRIFT 失败夹具。
- [ ] V100-BASELINE-002　`asterloom-platform` 接入 `baseline`。管理员在启动诊断查看迁移差异。比对受控脚本清单、向量扩展和 schema_history，缺失历史只出报告，禁止自动修复。
- [ ] V100-BASELINE-003　`/studio/platform` · BaselinePanel 联调。同一库重复核对摘要一致；V3 校验冲突返回 HISTORY_DRIFT，禁止写库。

### S1

<a id="register"></a>

#### 创建账号及默认空间 · P0

- 调用边界　允许注册的匿名访客。主表 `sys_user`。
- `POST /api/v1/platform/register`　login、password → userId、spaceId
- `RegisterResult register(ActorContext actor, RegisterCommand command)`

- [ ] V100-REGISTER-001　确定 sys_user 读写范围、输入校验和 LOGIN_TAKEN 失败夹具。
- [ ] V100-REGISTER-002　`asterloom-platform` 接入 `register`。注册页规范登录名，凭证走密码编码器，单事务插入用户、个人空间、Owner 和配额。并发同名由唯一索引裁决。
- [ ] V100-REGISTER-003　`/login` · RegisterPanel 联调。两个同名请求仅产生一个用户和一个默认空间，冲突 LOGIN_TAKEN。

<a id="invite"></a>

#### 邀请协作成员 · P0

- 调用边界　源空间 Owner。主表 `space_invitation`。
- `POST /api/v1/platform/invite`　spaceId、inviteeId、role → invitationId
- `InviteResult invite(ActorContext actor, InviteCommand command)`

- [ ] V100-INVITE-001　确定 space_invitation 读写范围、输入校验和 INVITEE_MISMATCH 失败夹具。
- [ ] V100-INVITE-002　`asterloom-platform` 接入 `invite`。Owner 在成员页选择 Editor 或 Viewer，生成一次性有期邀请，受邀人登录后确认；成员关系变化递增授权代次，清空旧缓存。
- [ ] V100-INVITE-003　`/studio/platform` · InvitePanel 联调。非本人接受返回 INVITEE_MISMATCH；撤销成员后 SSE 与下载立即失效。

<a id="grant"></a>

#### 跨空间显式授权 · P0

- 调用边界　源空间 Owner。主表 `space_grant`。
- `POST /api/v1/platform/grant`　resourceId、targetSpaceId、actions → grantId
- `GrantResult grant(ActorContext actor, GrantCommand command)`

- [ ] V100-GRANT-001　确定 space_grant 读写范围、输入校验和 GRANT_REVOKED 失败夹具。
- [ ] V100-GRANT-002　`asterloom-platform` 接入 `grant`。资源面板选择复制或引用。引用每次求源权限与目标权限交集；复制重建资源 ID，清除凭证和会话，记录来源版本。
- [ ] V100-GRANT-003　`/studio/platform` · GrantPanel 联调。撤销引用后已打开页面重新取数返回 GRANT_REVOKED；复制品无源密钥。

### S2

<a id="deploy-model"></a>

#### 登记并探测模型 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `model_instance`。
- `POST /api/v1/model/deploy-model`　providerId、kind、endpoint、credentialId → instanceId、capabilities
- `DeployModelResult deployModel(ActorContext actor, DeployModelCommand command)`

- [ ] V100-DEPLOY-MODEL-001　确定 model_instance 读写范围、输入校验和 CAPABILITY_MISMATCH 失败夹具。
- [ ] V100-DEPLOY-MODEL-002　`asterloom-model` 接入 `deployModel`。模型中心按供应商、定义、实例和组编辑。校验地址与凭证作用域，用类型专属最小输入探测，保存实测能力，未就绪实例不参与路由。
- [ ] V100-DEPLOY-MODEL-003　`/studio/model` · DeployModelPanel 联调。OCR 请求不会送入 Chat-only 实例，不支持时 CAPABILITY_MISMATCH；凭证不回显。

<a id="invoke-model"></a>

#### 预算与模型调用 · P0

- 调用边界　内部受控主体，用户仅可通过上层授权操作发起。主表 `model_usage`。
- `POST /api/v1/model/invoke-model`　groupId、input、maxOutput → usageId、output
- `InvokeModelResult invokeModel(ActorContext actor, InvokeModelCommand command)`

- [ ] V100-INVOKE-MODEL-001　确定 model_usage 读写范围、输入校验和 BUDGET_EXCEEDED 失败夹具。
- [ ] V100-INVOKE-MODEL-002　`asterloom-model` 接入 `invokeModel`。调试器展示候选与费用。按能力过滤，预占用户与 Run 预算，首包前仅无副作用请求可降级一次，首包后中断标记不完整，按实际用量结算。
- [ ] V100-INVOKE-MODEL-003　`/studio/model` · InvokeModelPanel 联调。并发最后一份额度仅一方成功，另一方 BUDGET_EXCEEDED；流中断不拼接第二个模型。

<a id="schedule"></a>

#### 定时与异步调度 · P0

- 调用边界　平台管理员。主表 `job_definition`。
- `POST /api/v1/infrastructure/schedule`　handler、cron、zone → jobId
- `ScheduleResult schedule(ActorContext actor, ScheduleCommand command)`

- [ ] V100-SCHEDULE-001　确定 job_definition 读写范围、输入校验和 STALE_LEASE 失败夹具。
- [ ] V100-SCHEDULE-002　`asterloom-infrastructure` 接入 `schedule`。管理员在任务页保存白名单处理器和时区，Quartz 只投递触发记录；按任务版本和计划时间唯一认领，Worker 写租约代次与重试记录。
- [ ] V100-SCHEDULE-003　`/studio/infrastructure` · SchedulePanel 联调。同一触发两次仅一条执行，旧 Worker 提交报 STALE_LEASE。

<a id="start-upload"></a>

#### 暂存与分片上传 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `file_upload`。
- `POST /api/v1/files/uploads`　spaceId、name、bytes → uploadId、partBytes
- `StartUploadResult startUpload(ActorContext actor, StartUploadCommand command)`

- [ ] V100-START-UPLOAD-001　确定 file_upload 读写范围、输入校验和 PART_CONFLICT 失败夹具。
- [ ] V100-START-UPLOAD-002　`asterloom-infrastructure` 接入 `startUpload`。上传抽屉展示分片进度。检查配额后生成随机对象键，分片记录校验值，完成时流式复核总长度和摘要后冻结对象版本。
- [ ] V100-START-UPLOAD-003　`/studio/infrastructure` · StartUploadPanel 联调。中断后列出缺片重传；同号不同摘要报 PART_CONFLICT。

### S3

<a id="scan-file"></a>

#### 扫描隔离与晋升 · P0

- 调用边界　内部受控主体，用户仅可通过上层授权操作发起。主表 `file_object`。
- `POST /api/v1/infrastructure/scan-file`　uploadId → fileId、verdict
- `ScanFileResult scanFile(ActorContext actor, ScanFileCommand command)`

- [ ] V100-SCAN-FILE-001　确定 file_object 读写范围、输入校验和 SCAN_PENDING 失败夹具。
- [ ] V100-SCAN-FILE-002　`asterloom-infrastructure` 接入 `scanFile`。完成上传自动触发。扫描固定对象版本并校验实际类型和解压限制。安全文件复制到正式区后核对摘要再提交引用；风险样本仅允许管理员查看审计摘要。
- [ ] V100-SCAN-FILE-003　`/studio/infrastructure` · ScanFilePanel 联调。扫描超时 SCAN_PENDING 不可预览，命中恶意样本只进入隔离区，不生成解析任务。

<a id="sweep"></a>

#### 清理与对象核对 · P0

- 调用边界　平台管理员。主表 `file_cleanup`。
- `POST /api/v1/infrastructure/sweep`　area、before → deleted、retained
- `SweepResult sweep(ActorContext actor, SweepCommand command)`

- [ ] V100-SWEEP-001　确定 file_cleanup 读写范围、输入校验和 DELETE_UNKNOWN 失败夹具。
- [ ] V100-SWEEP-002　`asterloom-infrastructure` 接入 `sweep`。治理页预演到期对象。后台按过期时间分页，锁定后复核租约、引用、晋升标记，按对象版本删除，记录删除回执再释放额度。
- [ ] V100-SWEEP-003　`/studio/infrastructure` · SweepPanel 联调。清理与晋升并发只允许一方认领；存储超时报 DELETE_UNKNOWN 并先查对象版本。

<a id="save-pipeline"></a>

#### 双流水线版本 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `kb_pipeline`。
- `POST /api/v1/knowledge/save-pipeline`　kind、graph → pipelineId、revision
- `SavePipelineResult savePipeline(ActorContext actor, SavePipelineCommand command)`

- [ ] V100-SAVE-PIPELINE-001　确定 kb_pipeline 读写范围、输入校验和 REQUIRED_STAGE 失败夹具。
- [ ] V100-SAVE-PIPELINE-002　`asterloom-knowledge-core` 接入 `savePipeline`。知识画布切换入库或检索，验证节点类型、必经阶段和参数覆盖白名单，存不可变图版本。绑定数据集时解析全部默认值。
- [ ] V100-SAVE-PIPELINE-003　`/studio/knowledge` · SavePipelinePanel 联调。删除权限阶段报 REQUIRED_STAGE；编辑草稿不会改变已绑定版本。

<a id="parse"></a>

#### 文档解析清洗 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `kb_document`。
- `POST /api/v1/knowledge/parse`　datasetId、fileId、pipelineId → documentId、irRef
- `ParseResult parse(ActorContext actor, ParseCommand command)`

- [ ] V100-PARSE-001　确定 kb_document 读写范围、输入校验和 UNSAFE_SOURCE 失败夹具。
- [ ] V100-PARSE-002　`asterloom-knowledge-ingestion` 接入 `parse`。文档页展示原文与清洗结果。按真实类型选解析器，保留页码、标题、表格、代码和位置映射，低置信 OCR 或疑似注入转人工复核。
- [ ] V100-PARSE-003　`/studio/knowledge` · ParsePanel 联调。未通过扫描报 UNSAFE_SOURCE；含代码缩进的样本清洗后仍能定位原行。

<a id="index-batch"></a>

#### 切片向量化及恢复 · P0

- 调用边界　内部受控主体，用户仅可通过上层授权操作发起。主表 `ingest_batch`。
- `POST /api/v1/knowledge/index-batch`　documentId、indexId、batch → written、nextBatch
- `IndexBatchResult indexBatch(ActorContext actor, IndexBatchCommand command)`

- [ ] V100-INDEX-BATCH-001　确定 ingest_batch 读写范围、输入校验和 VECTOR_SPACE_MISMATCH 失败夹具。
- [ ] V100-INDEX-BATCH-002　`asterloom-knowledge-ingestion` 接入 `indexBatch`。切片预览支持标题、递归、定长、父子模式。按文档版本和批号持久化中间结果，校验向量空间后原子写入块与索引，失败仅回收缺失批次。
- [ ] V100-INDEX-BATCH-003　`/studio/knowledge` · IndexBatchPanel 联调。重放第三批块数不变；模型版本不同报 VECTOR_SPACE_MISMATCH。

### S4

<a id="publish-index"></a>

#### 在线切换索引 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `kb_index`。
- `POST /api/v1/knowledge/publish-index`　datasetId、indexId、expectedRevision → activeId
- `PublishIndexResult publishIndex(ActorContext actor, PublishIndexCommand command)`

- [ ] V100-PUBLISH-INDEX-001　确定 kb_index 读写范围、输入校验和 INDEX_INCOMPLETE 失败夹具。
- [ ] V100-PUBLISH-INDEX-002　`asterloom-knowledge-core` 接入 `publishIndex`。发布对话框比对预期文档、块、向量和复核状态，锁数据集后按版本交换活动指针，保留旧版。回滚仍过滤失效文档。
- [ ] V100-PUBLISH-INDEX-003　`/studio/knowledge` · PublishIndexPanel 联调。缺一批报 INDEX_INCOMPLETE；两人同时发布只有一个活动指针。

<a id="retrieve"></a>

#### 混合检索与原文证据 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `retrieval_trace`。
- `POST /api/v1/knowledge/retrieve`　datasetIds、query、limit → evidence、files
- `RetrieveResult retrieve(ActorContext actor, RetrieveCommand command)`

- [ ] V100-RETRIEVE-001　确定 retrieval_trace 读写范围、输入校验和 SCOPE_DENIED 失败夹具。
- [ ] V100-RETRIEVE-002　`asterloom-knowledge-retrieval` 接入 `retrieve`。检索测试页按原始问题与可选改写并行召回，先授权再取候选，融合去重、可选重排、扩展相邻块，返回来源版本及定位。
- [ ] V100-RETRIEVE-003　`/studio/knowledge` · RetrievePanel 联调。关闭改写和重排时无生成调用；撤销授权后证据与下载均不可得，越界请求 SCOPE_DENIED。

<a id="benchmark"></a>

#### 召回基准 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `eval_retrieval`。
- `POST /api/v1/quality/benchmark`　datasetId、cases、k → recall、precision、mrr
- `BenchmarkResult benchmark(ActorContext actor, BenchmarkCommand command)`

- [ ] V100-BENCHMARK-001　确定 eval_retrieval 读写范围、输入校验和 LABELS_REQUIRED 失败夹具。
- [ ] V100-BENCHMARK-002　`asterloom-quality` 接入 `benchmark`。测试页导入问题与相关块集合，固定索引版本和参数，逐题记录排名与耗时，再计算宏平均。
- [ ] V100-BENCHMARK-003　`/studio/quality` · BenchmarkPanel 联调。相关集 A、C，前二 B、A 时三项均为 0.5；无标注集报 LABELS_REQUIRED。

### S5

<a id="release-agent"></a>

#### 创建及发布智能体 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `app_release`。
- `POST /api/v1/platform/release-agent`　appId、draftRevision → releaseId、digest
- `ReleaseAgentResult releaseAgent(ActorContext actor, ReleaseAgentCommand command)`

- [ ] V100-RELEASE-AGENT-001　确定 app_release 读写范围、输入校验和 REVISION_CONFLICT 失败夹具。
- [ ] V100-RELEASE-AGENT-002　`asterloom-platform` 接入 `releaseAgent`。编辑器绑定模型组、Prompt、知识和工具，右侧调试用草稿快照。发布校验引用及授权，固化配置摘要并原子替换当前发布指针。
- [ ] V100-RELEASE-AGENT-003　`/studio/platform` · ReleaseAgentPanel 联调。修改模板不影响线上版本；并发旧草稿发布报 REVISION_CONFLICT。

<a id="run"></a>

#### 对话及单智能体执行 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `run_instance`。
- `POST /api/v1/agents/runs`　releaseId、conversationId、message → runId
- `RunResult run(ActorContext actor, RunCommand command)`

- [ ] V100-RUN-001　确定 run_instance 读写范围、输入校验和 STEP_LIMIT 失败夹具。
- [ ] V100-RUN-002　`asterloom-runtime` 接入 `run`。Client 选择 Chat、Agent、Auto。按调用者权限装配快照，登记 Run 与首事件，异步推进单一 ReAct 循环，按轮记录上下文、工具对、证据和用量。
- [ ] V100-RUN-003　`/client/tasks` · RunPanel 联调。断线重连序列连续；工具超预算报 STEP_LIMIT，收到取消后不再发起新调用。

<a id="approve"></a>

#### 工具审批及核对 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `ext_invocation`。
- `POST /api/v1/extension/approve`　invocationId、decision、digest → outcome
- `ApproveResult approve(ActorContext actor, ApproveCommand command)`

- [ ] V100-APPROVE-001　确定 ext_invocation 读写范围、输入校验和 ACTION_CHANGED 失败夹具。
- [ ] V100-APPROVE-002　`asterloom-extension-core` 接入 `approve`。审批卡展示动作目标及参数差异，校验审批者和绑定摘要，持久化意图后执行。未获回执转核对，不自动重发。
- [ ] V100-APPROVE-003　`/studio/extension` · ApprovePanel 联调。篡改参数报 ACTION_CHANGED；重复同意不重复写外部系统。

### S6

<a id="issue-key"></a>

#### 独立页面与开放调用 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `sys_api_key`。
- `POST /api/v1/platform/issue-key`　releaseId、scopes、expiresAt → keyId、secret
- `IssueKeyResult issueKey(ActorContext actor, IssueKeyCommand command)`

- [ ] V100-ISSUE-KEY-001　确定 sys_api_key 读写范围、输入校验和 KEY_REVOKED 失败夹具。
- [ ] V100-ISSUE-KEY-002　`asterloom-platform` 接入 `issueKey`。发布页生成受限密钥，仅创建响应展示一次。独立 Web App 走用户会话，API 走限定发布版本和范围的 Bearer，两者复用 Run。
- [ ] V100-ISSUE-KEY-003　`/studio/platform` · IssueKeyPanel 联调。撤销后新请求报 KEY_REVOKED；刷新列表不返回明文。

### S7

<a id="trace"></a>

#### 执行链路及脱敏 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `obs_span`。
- `POST /api/v1/quality/trace`　runId、level → spans、usage
- `TraceResult trace(ActorContext actor, TraceCommand command)`

- [ ] V100-TRACE-001　确定 obs_span 读写范围、输入校验和 AUDIT_REASON_REQUIRED 失败夹具。
- [ ] V100-TRACE-002　`asterloom-quality` 接入 `trace`。运行详情以父子时间线关联检索、模型和工具，默认 Standard，仅授权调试临时读取脱敏输入，访问私人数据须写审计。
- [ ] V100-TRACE-003　`/studio/quality` · TracePanel 联调。注入测试凭证不会出现在导出结果；缺少审计原因报 AUDIT_REASON_REQUIRED。

### S8

<a id="readiness"></a>

#### 部署验收 · P0

- 调用边界　平台管理员。仅执行只读诊断。
- `POST /api/v1/infrastructure/readiness`　profile → checks、ready
- `ReadinessResult readiness(ActorContext actor, ReadinessCommand command)`

- [ ] V100-READINESS-001　确定只读诊断范围、输入校验和 SCANNER_OFFLINE 失败夹具。
- [ ] V100-READINESS-002　`asterloom-infrastructure` 接入 `readiness`。管理员查看只读探针，独立校验迁移、存储读写、扫描、队列领取与 SSE 回放；生产扫描不可达时禁止收新文件。
- [ ] V100-READINESS-003　`/studio/infrastructure` · ReadinessPanel 联调。健康接口成功但扫描离线标记 SCANNER_OFFLINE；恢复后真实上传问答通过。

## 部署与验收

遵循[全局部署顺序](../../ARCHITECTURE.md)。新增配置目标 ASTERLOOM_KNOWLEDGE_ENABLED，演练时先关后开。前提为扫描端点、存储区、模型凭证、pgvector。未满足时保持功能关闭并记录具体诊断。

1. 在还原副本执行[增量设计](database.sql)对应的已评审迁移，比较前版关键行数、授权与版本摘要。
2. 仅对测试空间开放，复测以下场景。个人空间上传制度 PDF，完成双流水线发布，创建并发布带检索工具的 Agent，在独立页面追问并定位原文。
3. 注入故障并核对结果。直接调用未授权文件应失败，重启后恢复至最后成功批次，失败索引不影响在线回答。
4. 回退时停止领取任务，保留未核对回执。空库备份还原演练后恢复旧镜像，不覆盖现存用户库。变更前后记录镜像 digest、活动配置版本与未完成任务。

- [ ] 在前版数据副本及全新环境执行升级，保留迁移前后行数和校验摘要。
- [ ] 个人空间上传制度 PDF，完成双流水线发布，创建并发布带检索工具的 Agent，在独立页面追问并定位原文。
- [ ] 直接调用未授权文件应失败，重启后恢复至最后成功批次，失败索引不影响在线回答。
- [ ] 本版所有联调断言通过，补充越权、撤销和重复提交用例。
- [ ] 演练上文部署与回退步骤，确认前版主场景仍可执行。
- [ ] 附构建提交、环境版本、报告路径、阻塞项和验收人确认记录。

未满足的项保持未勾选。

**变更记录**　未发布。验收后补充提交、镜像、迁移、用例结果、回滚入口与用户确认。
