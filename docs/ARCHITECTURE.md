# Asterloom 总体设计与公共契约

[设计导航与需求复核](README.md) · [路线图](../ROADMAP.md) · [源码调研](RESEARCH.md)

## 1. 架构决策

| 编号 | 采用 | 替代或限制 |
|---|---|---|
| 01 | 单服务，8 个业务领域，17 个非聚合构件，按版本实现业务 | 暂不拆微服务，旧八模块已重组 |
| 02 | PostgreSQL 单 Schema、pgvector、Flyway | 无分领域 Schema 或独立向量集群硬依赖 |
| 03 | 管理员与普通用户，个人和协作空间 | 取消独立 Team、Tenant，旧工作区不可直接视为新权限 |
| 04 | 原生双 Pipeline、证据优先、受控画布 | 不依赖外部 RAGFlow |
| 05 | AgentFlow 就是可视化 Workflow，ChatFlow 为会话模式 | 单一图执行领域 |
| 06 | Spring AI 1.x、Alibaba 优先，AgentScope 按验证选用 | 禁止重复工具循环 |
| 07 | 公共协议、脚本沙箱、市场安装与调用分授权 | 专有插件直接兼容暂缓 |
| 08 | 人工发布与回滚，保留安全校验 | 自动评分发布门禁暂缓 |
| 09 | Docker Compose，内置调度、REST 与 SSE | 无强制缓存、MQ 或注册中心 |
| 10 | 五版均独立提供可接手的研发资料 | 设计、实现、用户签收分别记录 |
| 11 | 历史设计从 Git 查阅，真实迁移先核查 | 不删除原数据或自动恢复 target 产物 |
| 12 | 先设计，所有业务实现另行授权 | 工程结构已调整，尚未授权业务实现 |


<a id="section-2"></a>

## 2. 产品边界

Asterloom 以同一个发布版本服务 Client、Studio、API。普通用户在个人空间准备材料，协作成员在 Studio 组合模型、证据、工具和审批，调用者仅获得授权结果。部署方独立管理平台公共模型及存储。产品目标和当前实现分开维护。

核心旅程为注册 → 建空间 → 选模型 → 录入知识 → 调试 → 发布 → 运行 → 追查证据。后续扩展到可视化流程、连接器、委派、质量闭环。入口和发布渠道不重新定义权限。每个版本的完整范围见[路线图](../ROADMAP.md)。

<a id="section-3"></a>

## 3. 单服务边界

唯一入口 asterloom-server，进程内构造器装配，领域接口通过 contracts 暴露。前端静态资源可由同一镜像提供。PostgreSQL 保存状态和可恢复事件，文件存储保存字节，浏览器缓存不作权威。沙箱仅是受限任务环境。

```mermaid
flowchart TD
    UI[Client / Studio / SDK] --> Server
    Server --> Platform
    Server --> Runtime
    Runtime --> Flow[AgentFlow]
    Runtime --> Context
    Context --> Memory
    Context --> Knowledge
    Flow --> Gateway[Tool Gateway]
    Runtime --> Gateway
    Gateway --> Extension
    Runtime --> Model
    Knowledge --> Model
    Runtime --> Events
    Events --> Quality
    Events --> PostgreSQL
    Knowledge --> Storage
```

箭头表示运行调用，不表示 Maven 依赖。即使 Graph 嵌套 Agent，Run 状态仍统一归属 Runtime。独立限流池分配给模型、摄取、检索、工具、评测和沙箱。

<a id="section-4"></a>

## 4. 工程组织与职责

当前 reactor 共 20 个项目，根 POM、knowledge 和 extension 只做聚合，17 个 jar 模块由 server 统一装配。原 intelligence 的模型职责归 model，上下文与规划归 runtime，Prompt 归 platform，记忆与经验归 memory。表中版本指功能开始建设的时间。

| 引入时点 | 非聚合构件（均带 asterloom- 前缀） |
|---|---|
| 1.0 基础 | common、contracts、infrastructure、server |
| 1.0 业务 | platform、model、runtime、knowledge-core、knowledge-ingestion、knowledge-retrieval、extension-core、memory、quality |
| 1.1 | workflow |
| 1.2 | extension-skill、extension-mcp、extension-connector |

knowledge 和 extension 为父聚合。当前共 17 个非聚合模块。独立发行的 Java SDK 属客户端交付物，单独构建，不进入业务 reactor。common 只容纳无业务依赖的基础类型。contracts 依赖 common。领域依赖 contracts 和 common，各领域不依赖彼此实现。infrastructure 提供技术适配器，server 组装所有模块。避免空 SPI。仅建立模块与包边界，具体接口在出现真实用例后添加。

<a id="section-5"></a>

## 5. 技术基线

仓库根 POM 基线为 Java 21、Spring Boot 3.5.15、Spring AI 1.1.8、Spring AI Alibaba 1.1.2.2、Extensions 1.1.2.3、Sa-Token 1.46.0。以上是仓库声明，不代表已经联合验证。构建用 Maven 3.9.x、内部版本 ${revision}。MyBatis-Plus 加自定义 XML 是目标，当前只有 JDBC。先导出有效树，再在根 POM 统一托管，检查 MyBatis、Jackson、Reactor、MCP SDK 和 Spring AI BOM 冲突。禁止混入 Spring AI 2.x。

| 阶段 | 必做验证 | 失败处理 |
|---|---|---|
| 1.0 S0 | 真实模型流、单次工具、取消、pgvector 与事务回滚 | 定位适配器与协议差异，保留单控制者 |
| 1.1 S0 | Graph 编译子图、暂停、Saver 和恢复 | 先验证受控边界，重要框架替换交用户确认 |
| 1.2 S0 | MCP 协商、授权刷新、沙箱超时、能力卸载 | 禁用失败传输或动作 |
| 1.3 S0 | 多智能体轨迹、预算、工具接管、依赖收敛 | AgentScope 只在收益明确且兼容时启用 |
| 1.4 S0 | 历史样本、OTel 和 Peach 身份 | 不可核实项单列，保留本地登录 |

<a id="section-6"></a>

## 6. 执行权与恢复

固定准备链按身份、空间、版本、能力、预算、配额顺序执行。每轮 Context Pipeline 重新装配，禁止模型填入身份或密钥。Graph 负责确定性边，ReAct 负责单一自动工具循环。run_instance 是业务权威，job_execution 负责领取，Saver 只保存位置。长结果与文件只传受权引用。

```mermaid
stateDiagram-v2
    [*] --> QUEUED
    QUEUED --> RUNNING
    RUNNING --> WAITING
    WAITING --> QUEUED
    RUNNING --> PAUSING
    PAUSING --> PAUSED
    PAUSED --> QUEUED
    RUNNING --> RETRYING
    RETRYING --> QUEUED
    RUNNING --> NEEDS_RECONCILIATION
    NEEDS_RECONCILIATION --> QUEUED
    NEEDS_RECONCILIATION --> FAILED
    RUNNING --> SUCCEEDED
    RUNNING --> FAILED
    RUNNING --> CANCELLED
```

任意未终态均接受取消意图；未领取任务直接取消。已发操作未核清前保留核对义务。每次状态更新与 seq 事件同事务。Create Run 时冻结版本和预算并提交 job。用 SELECT FOR UPDATE SKIP LOCKED 按 available_at,id 领取，递增 fence 后提交，事务外执行。建议租约 60 秒、20 秒续约，每分钟回收；旧 fence 不得提交。失败最多三次退避，永久错误不重试。等待态释放线程。Quartz 只触发，触发键由任务、版本和 UTC 计划时间组成。

外部写先落 intent、action_key、参数摘要与审批期限，再发请求，回执落库才完成。结果未知先查回执或复用服务端幂等机制，否则人工核对。恢复读取最后已提交帧和未结意图，重新验证身份、额度、审批、外部状态。未授权不能补发。

<a id="section-7"></a>

## 7. 身份和权限判定

系统身份只有 Administrator 和 User。首次注册建立不可直接删除的个人空间。普通用户能创建多个个人或协作空间。默认禁止跨空间访问，包括同一用户自己的两个空间。切换空间只改变选择，不能改变资源归属。

| 资源 | Owner | Editor | Viewer |
|---|---|---|---|
| 协作空间与邀请 | 管理及移交 | 查看 | 查看 |
| 应用、图、知识库 | 管理 | 创建，按资源授权编辑发布 | 使用获授权版本 |
| 凭证 | 连接管理 | 仅按动作授权使用 | 仅通过被授权应用 |
| 私人会话和记忆 | 仅本人或显式分享字段 | 同左 | 同左 |

判定次序为认证 → 解析目标所有者与空间 → 成员或显式来源授权 → 资源动作与个人限制 → 渠道与当前授权交集。管理员跨私域读取前必须写原因、范围、操作者和时间，凭证明文始终不展示。个人连接不能随应用复制。公开市场传播脱敏版本，跨空间引用读取时复核双方授权，撤销后失效。

用户级含偏好、个人密钥、记忆和账号连接。空间级含应用、知识、Prompt、技能、文件、评测及调度。平台级含公共模型、存储与官方资源。调度任务绑定发布主体，触发时复验。并发额度按用户、空间、Run 分别预占，固定顺序加锁。

<a id="section-8"></a>

## 8. 单 Schema 与升级

旧设计及配图可通过 `git ls-tree -r --name-only f15bfa6 docs/design` 查找，用 `git show f15bfa6:<仓库相对路径>` 阅读历史文件。当前需求以分版设计为准。

**旧环境首次构建前**，先保全本地未入库的迁移文件。重组前源码只跟踪 V1__enable_pgvector.sql，曾在 target 中发现 V2__identity_and_workspace、V3__model_catalogue、V4__conversation_history。构建残留不能证明目标库已执行这些迁移。

只读核对 flyway_schema_history 的 version、script、checksum、success 与实际 schema。空库只应用受控迁移。已有 V2–V4 的库须先从可追溯发行包找回校验一致的脚本，在副本演练升级和回滚，再分配迁移号。历史缺失或校验冲突时停止升级，禁止对该库执行 Flyway clean、repair 或覆盖原脚本。分版 database.sql 仅供设计评审。

PostgreSQL 单库，默认 public，同一 Schema，领域表前缀，无 team_id。UUID 由服务端生成，UTC timestamptz，JSONB 带格式版本。state 是记录生命周期，默认由服务显式写 ACTIVE，草稿、任务等写各自初态。revision 从 1 开始，每次写入带预期值并更新 updated_at。数据库 migration 由 server 统一排序。各版本 DDL 为累积增量草案，包含主键、关键唯一约束及查询索引。迁移前展开本节约束。

领域内父子同生命周期外键采用 RESTRICT，例 kb_document.dataset_id → kb_dataset.id、kb_chunk.document_id → kb_document.id、run_event.run_id → run_instance.id、space_member.space_id → space.id。跨域仅存 ID 并经契约核对，禁止跨 Mapper。所有从表按父 ID 验证可见性，原生向量查询同样约束版本与范围。对列表补充 (scope,state,created_at,id) 索引并在真实样本上 EXPLAIN。全表通用字段不得从 DTO 批量覆盖。

先备份、核对 Flyway 历史和行数，再新增兼容结构、幂等回填、双读对比、切换，最后在独立版本清理废弃字段。拒绝直接恢复构建目录中的历史 SQL。回滚优先切应用和版本指针。文件、索引和活动任务应与数据库快照配对。

<a id="section-9"></a>

## 9. 安全与异常边界

密钥在环境变量、deploy/.env 或受管凭证服务中。数据库仅保存引用，API Key 只持久化校验摘要；首次交付不可通过日志或重复请求取回。凭证轮换、撤销、管理员访问和外部写入均写独立审计。默认 Standard，只记录摘要、版本、耗时和调用结果。Basic 仅状态、时间及用量，Debug 需授权、脱敏、有限期限。

文件默认私有。扫描前禁止预览、下载、解析、索引。URL、Webhook 和工具网络访问按受信地址策略校验重定向和实际目标。HTML 和 Markdown 经安全渲染。检索证据、工具结果、Skill 正文是数据，不可修改系统权限。代码执行禁宿主机套接字、特权容器和继承敏感环境变量，限制 CPU、时间、内存、进程、网络、目录和输出大小。无沙箱时禁用脚本。

必须测试普通用户跨空间、授权撤销与缓存、批处理无身份、审批摘要变化、恶意文件、异常解压、重复回调和外部写未知。参考 [OWASP 上传防护](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html)。

<a id="section-10"></a>

## 10. 前端与交互

现有 Vue 3、TS、Pinia、Vue Router hash 与 Vue Flow 保留。目标引入 Reka UI / shadcn-vue、Tailwind CSS、Lucide、ECharts、Monaco，编辑器和图表按需加载。共享设计令牌覆盖亮暗主题、跟随系统、中英文。路由以逻辑路径书写，当前实际入口为 /#/client 和 /#/studio。

```text
客户侧  [会话分组/并行任务] [对话与阶段事件        ] [计划/证据/产物]
                         [附件 @资源 $技能 /命令 | 模式 | 模型]
研发侧  [领域导航/节点库  ] [配置编辑或画布        ] [实时调试/属性]
                         [变量 | Trace | Token | 失败位置]
```

Client 移动端将侧栏变抽屉，保留取消和审批；Studio 小屏以查看为主。会话 store 按 userId/spaceId/conversationId 分区，任务 store 以 runId 和 seq 去重。切换身份先关闭 SSE、清私有缓存，再载入授权资源，迟到响应按代次丢弃。输入补全仅查有权对象，隐藏无权限项。流式输出支持停止与重连，证据点击跳定位页。参考 [Codex 任务线程与审阅](https://openai.com/index/introducing-the-codex-app/) 和 [Cursor 计划编辑](https://cursor.com/blog/plan-mode)。

Studio 导航按概览、应用、知识、智能工程、扩展、市场、运行、观测、评测、开放平台、系统设置组织。画布有键盘撤销、框选、分组、自动布局、复制重映射、错误聚焦。所有面板覆盖 loading、空态、无权、过期、并发冲突及可恢复错误。

<a id="section-11"></a>

## 11. Docker 交付边界

现有 deploy/compose.yml 只提供数据库。目标 Compose 服务为 app（唯一 Boot 入口，含静态资源）、postgres（pgvector 持久卷）、scanner（生产文件入口必需）。可选存储、沙箱、Redis、OTel 和外部身份均不增加业务启动入口。默认仅在主机 127.0.0.1 发布 8080，容器内监听与主机端口映射分别配置，依赖走内部网络。

1. 复制环境样例，设置数据库、凭证引用、存储路径和镜像 digest，禁止提交实际值。先 docker compose config --quiet，避免输出密钥。
2. 备份数据库、文件和发布指针。在副本启动 postgres，检查 vector 与迁移历史。单实例迁移，校验完再启动应用和扫描器。
3. 就绪校验数据库、文件读写、扫描、队列和事件。完成注册、上传、检索、流式问答、重启与权限撤销后才签收。
4. 更新前停领取、排空安全步骤、持久化帧。兼容回滚旧镜像时保持不可识别的任务冻结。数据不可逆时先演练副本恢复再切换，禁止删除生产卷。

## 12. 领域所有权与跨模块调用

Java 根包为 `com.peach.asterloom`。contracts 暴露具名的跨域命令和结果，领域内部 DTO、DAO、持久化实体不穿越边界。下列关系同时规定数据所有权和实现依赖。

| 数据范围 | 唯一写入方 | 其他模块怎样使用 |
|---|---|---|
| sys_*、space*、app_*、prompt_*、audit_event | platform | 授权查询、发布快照、凭证引用与审计命令 |
| model_* | model | 模型路由与用量查询，quality 仅提供策略建议 |
| job_*、file_*、infra_* | infrastructure | 租约、授权文件引用、隔离执行句柄 |
| run_* | runtime | AgentFlow、审批及任务查询共用 Run |
| flow_* | workflow | Graph 编译和图帧恢复通过发布版本定位 |
| kb_dataset、kb_pipeline*、kb_index、kb_source、kb_review、kb_citation | knowledge-core | 控制发布指针、授权与版本清单 |
| kb_document、ingest_batch、kb_chunk、kb_enrichment、kb_media_vector | knowledge-ingestion | 按索引版本构建。通过知识域只读查询契约暴露候选，不允许调用者访问 DAO |
| retrieval_trace | knowledge-retrieval | 向质量域提供脱敏的排名与通道状态 |
| ext_*、skill_*、mcp_* | extension 相应子模块 | core 管安装与工具意图，skill 管技能，mcp 管协议，connector 管连接、授权和事件 |
| memory_* | memory | 短期会话及长期经验由授权契约读写 |
| obs_*、eval_* | quality | 追踪、评测、反馈和实验只引用业务快照 |



### 智能体与执行

RunDispatcher.start(ReleaseRef, Invocation, ActorContext) 返回 RunRef。每轮最多一个工具控制者，工具对与系统规则共同进入下一轮。终止条件按取消、超时、授权、预算、无进展、业务验收依次检查。全局取消标记先于下次委派生效。

### 可视化工作流

只有 Workflow 领域拥有 FlowDefinition 与图编译器。节点 describe 返回输入输出 schema、风险、耗时策略和版本；execute 返回 Completed、Waiting 或 Failed。子应用通过发布 ID 调度，禁止跨域直接加载 Mapper。ChatFlow 仅增加会话变量。

### 上下文工程

ContextBuilder.build(ContextRequest) 返回有序消息、Token 明细和来源索引。按 sourceRef + version 消除重复，只在同次调用复用检索结果。工具输出不成为系统规则；禁用个人记忆后下一轮不得从旧摘要恢复相同数据。

### 工具与扩展

工具网关只接受平台注册的 action 和版本化 JSON Schema。连接由受权运行者解析，技能说明不授予权限。操作键绑定 Run、步骤和参数摘要。未知结果需查询回执，停用包不清除历史执行证据。

### 知识与文件治理

knowledge-core 负责发布指针、来源、授权和治理；ingestion 负责解析、清洗、块及候选索引；retrieval 接受 RetrievalRequest，返回 EvidenceBundle。检索与发布共享只读索引契约。文件引用独立于文档版本，撤销先隐藏再物理回收。

### 记忆与经验

MemoryReader.search(Scope, Query) 与 MemoryWriter.propose(Candidate) 分离。个人长期记忆只能由本人控制，空间经验审批后生效。保留来源版本、冲突组、置信度和失效时间；来源删除时先打失效标志，后清索引。

### 模型与计量

ModelGateway.invoke(ModelRequest, BudgetRef) 产生增量与最终 Usage。输入带模型组、能力需求、超时和调用键，凭证只能由受信适配器解析。计量保留供应商实际值与估算标记，计价快照不可随新价格更新。

### 平台与空间

平台拥有身份、空间、成员、发布指针和凭证引用。authorize(actor, ref, action) 返回有效动作、有效期及 authEpoch。个人资源上叠加本人限制，拒绝时不回传其他空间名称。移交 Owner、接受邀请、撤销成员必须串行核对版本。外部组织不是本地权限权威。

### 提示词与版本

PromptRenderer.render(VersionRef, Variables) 只展开已声明变量与固定片段。拒绝隐式环境变量、动态代码和递归引用。用户输入保持用户角色。调试可用草稿，发布必须固定完整展开依赖，回滚不修改历史消息。

### 质量与观测

追踪按 Run 索引，评测按数据集版本冻结。反馈、经验、实验和发布通过引用串联。采样允许缺失明细，财务计量及安全审计不得采样。对比只产生建议，用户手动发布。

## 13. HTTP、事件与变量契约

版本下的 OpenAPI 3.1 描述主用例 JSON 字段，此处定义配套资源操作和全局头。基础地址 /api/v1，兼容层独立 /v1。UTF-8，UUID 字符串，时间 UTC RFC3339，计数非负，金额 Decimal，数组去重后保序。原生认证 Authorization Bearer，X-Space-Id 是目标选择，不是授权证据。注册、登录、绑定 SSO 回调、已签名 Webhook 使用各自验证。写命令必带 Idempotency-Key，修改带 If-Match 对应 revision，响应带 ETag 与 X-Trace-Id。登录、注册及一次性密钥响应禁止缓存与重放明文。

成功返回表中类型，200 的 runId 仅表示已持久化。校验错误 400，身份失效 401，禁止操作 403，不可见对象 404，版本或幂等冲突 409，过期 410，语义错误 422，配额 429，依赖离线 503。错误体 {code,message,traceId}。同 actor、scope、key 和请求摘要返回原收据，不同摘要拒绝。超时先查状态。CAS 写按 id、revision 和授权范围更新，零行时重新判断冲突与撤权。

### 配套操作

以下路径相对 /api/v1。资源 collections 为 spaces、apps、datasets、prompts、models、model-groups、connections、skills、mcp-servers、flows、experiments。按相应版本开放，未实现返回 404。列表 GET /{collection}?cursor&limit，默认 20、上限 100，返回 {items,nextCursor}，以 created_at 和 id 作为稳定游标。GET /{collection}/{id} 返回授权 VO。POST /{collection} 创建草稿，PATCH /{collection}/{id} 按允许字段部分修改，DELETE 返回 204 或 409 和占用者 ID。发布、授权、运行和外部操作只经专用命令。资源 ID、状态、归属和审计字段由服务端决定。详情须过滤凭证；归档时检查运行引用并保留版本。

| 版本 | 操作 | 请求 → 响应或约束 |
|---|---|---|
| 1.0 | POST /sessions | login,password → token,expiresAt,defaultSpaceId，限频且登录失败统一响应 |
| 1.0 | DELETE /sessions/current | 撤销会话及 SSE 续读，204 |
| 1.0 | POST /spaces | name,kind → id,revision，创建者自动 Owner |
| 1.0 | POST /space-invitations/{id}/accept | 仅受邀本人 → spaceId,role |
| 1.0 | DELETE /spaces/{id}/members/{userId} | 最后 Owner 不可删，返回新 authEpoch |
| 1.0 | POST /datasets | name,ingestionId,retrievalId,overrides → id,revision |
| 1.0 | POST /datasets/{id}/indexes | pipelineId,vectorSpace,documentIds → indexId,jobId |
| 1.0 | POST /apps | name,kind,draft → id,revision，kind=AGENT，1.1 增 FLOW |
| 1.0 | POST /conversations | releaseId,title → id，owner 从会话取 |
| 1.0 | PUT /files/uploads/{id}/parts/{n} | 二进制与 Digest，片号从 1 起 → partNo,bytes,digest |
| 1.0 | GET /files/uploads/{id} | owner 获取 state,receivedParts,expiresAt |
| 1.0 | POST /files/uploads/{id}/complete | orderedDigests,totalBytes → jobId，后台触发 scan-file |
| 1.0 | GET /files/{id}/content | purpose=preview 或 download，授权后 Range 响应 200/206 |
| 1.0 | GET /runs/{id} | state,lastSeq,artifacts,usage；等待时附授权审批摘要 |
| 1.0 | POST /runs/{id}/cancel | reason → state，重复返回当前状态 |
| 1.0 | GET /runs/{id}/events | SSE，Last-Event-ID 传上次已处理 seq |
| 1.0 | GET /jobs/{id} | state,progress,errorCode,attempt，禁止任意调用内部 Handler |
| 1.0 | POST /jobs/{id}/retry | expectedFence → attempt，先核对未知副作用 |
| 1.1 | POST /flows/{id}/draft-from-text | goal,allowedNodeTypes → graph,diagnostics，禁止自动发布 |
| 1.1 | GET /v1/models（绝对路径） | 仅返回可用别名，data[].id |
| 1.2 | GET /oauth/callback | code,state → 受控回跳，回调 ID 指向预注册配置 |
| 1.2 | POST /subscriptions | connectionId,releaseId,mapping → subscriptionId |
| 1.3 | POST /plans/{id}/confirm | revision,digest → runId，冻结任务图 |
| 1.3 | POST /runs/{id}/pause | reason → PAUSING，安全边界落盘后 PAUSED |
| 1.3 | POST /runs/{id}/share | recipients,expiresAt,fields → shareId，按字段二次授权 |
| 1.4 | POST /feedback | runId,rating,comment,consent → feedbackId |
| 1.4 | POST /experience/{id}/review | decision,scope,expiresAt → entryId 或拒绝原因 |

**内部命令**　baseline、readiness、schedule、sweep、compare-engine 仅管理员。scan-file、index-batch、delegate、verify-result、invoke-model 的底层变更走受控服务身份，人工调试须由服务端根据当前权限构造相同命令；禁止外部传入扫描结论、预算、审批人或模型凭证。功能卡的 actor 条件与此处取交集。

### 报文样例

```json
{"datasetIds":["11111111-1111-4111-8111-111111111111"],"query":"报销截止时间","limit":5}
```

```json
{"evidence":[{"chunkId":"22222222-2222-4222-8222-222222222222","documentVersion":2,"page":8,"bbox":[12,20,230,56],"quote":"示例条款","score":0.92,"sourceRef":"src-1"}],"files":[]}
```

```text
id: 24
event: step.completed
data: {"runId":"33333333-3333-4333-8333-333333333333","sequence":24,"type":"step.completed","timestamp":"2026-12-25T08:00:00Z","data":{"path":"root/2","elapsedMs":83}}

```

run.created、run.started、message.delta、message.completed、step.started、step.completed、retrieval.completed、tool.started、tool.completed、approval.required、plan.updated、artifact.created、usage.updated、run.paused、run.failed、run.completed、run.cancelled。每条事件含相同信封。delta 带 text，审批带 invocationId、digest、expiresAt，产物带 fileId，错误带 code。按 runId+seq 去重。先回放再衔接实时订阅，按游标补洞，历史过期返回 410 并指向快照；心跳不占序列，断线不取消。

### SSE 信封 JSON Schema

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "required": [
    "runId",
    "sequence",
    "type",
    "timestamp",
    "data"
  ],
  "properties": {
    "runId": {
      "type": "string",
      "format": "uuid"
    },
    "sequence": {
      "type": "integer",
      "minimum": 1
    },
    "type": {
      "type": "string",
      "pattern": "^[a-z]+\\.[a-z]+$"
    },
    "timestamp": {
      "type": "string",
      "format": "date-time"
    },
    "data": {
      "type": "object"
    }
  }
}
```

## 14. 开发、测试与交接规则

### Java 边界

JDK 21，UTF-8，构造器注入。日志、异常消息英文，复杂业务不变量写中文注释。包按业务域再分 controller、service、dao、entity、dto、qo、vo、converter。功能卡包名是建议子包，基础设施实现放基础模块，Web 入口由 server 装配。DO 仅持久化，DTO 接受命令，QO 查询，VO 输出白名单，禁止继承含密钥的 DO。命令与结果按契约字段生成具名 record，UUID、Instant、BigDecimal 和受约束枚举，不把任意 Map 暴露为领域接口。Controller 做 JSR-303 校验，Service 仍校验业务权限。

普通写入计划使用 MyBatis-Plus，复杂查询及 pgvector 使用 XML，批量导入评估 JDBC Batch。多参数加 @Param，namespace、id、resultMap 与 DAO 同步。所有查询含作用域，分页使用稳定键。Mapper 不调用外部服务，事务内不持有网络连接等待回执。任何新增组件先保存有效依赖树和收敛结果。

### 任务完成条件

001 先审 DDL 与现有 schema 差异，输出命令、结果、错误 fixture 和接口契约测试。002 先断言失败用例，再实现成功、拒绝、超时、幂等及恢复。003 补前端空态、加载、失败、取消、重试、国际化及无障碍键盘操作，完成前后端联调。非页面作业将结果呈现在管理详情。在版本正文按阶段更新任务勾选与证据，不能仅凭编译成功勾选 003。

在开发副本验证前先执行[历史数据核对](#section-8)。

```bash
mvn -B -ntp dependency:tree
mvn -B -ntp clean verify
cd asterloom-ui
npm ci
npm run build
```

PostgreSQL 改动必须启用 Spring postgres Profile 在隔离实例执行真实迁移，验证空库和上版脱敏快照。修改 Maven 可选 Profile 同时验证默认构建和该 Profile。增加包依赖约束测试，禁止领域互引 DAO 和重复启动入口。核心 E2E 用两个账号、两个空间、一次撤权、一次停机和一次重复请求。外部动作只用授权测试目标。记录 commit、镜像 digest、profile、脱敏断言、未运行原因和回滚结果。
