# v1.2.0 · Ecosystem

设计待评审 · 业务任务 0/30 · 未验收

安装周报 Skill，连接钉钉，定时读取待办，用户审批后发至指定群，回查回执。不直接运行 Dify 或 n8n 私有插件包，不信任市场上传的任意 Java 代码。

[设计导航](../../README.md) · [全局架构与协议](../../ARCHITECTURE.md) · [增量 SQL](database.sql) · [OpenAPI](openapi.json)

**验收目标**　撤销钉钉授权后旧流程无法发送；重放相同事件仅产生一个任务。

## 研发顺序

依赖 [v1.1.0](../v1.1.0/README.md) 的已验收契约，表和接口逐版累积。 各阶段按表中顺序实施。点击功能进入对应任务与验收。

| 阶段 | 任务卡，含接口、页面与失败路径 | 退出检查示例 |
|---|---|---|
| S0 | [扩展包检查](#inspect) | 越界引用报 PACKAGE_INVALID；未审批包在节点库不可见 |
| S1 | [能力注册及授权](#bind-tool) | 用户只授予读权限，执行 send 返回 ACTION_DENIED；无外部调用 |
| S2 | [SkillHub安装及加载](#install-skill) | 同名不同作者隔离；脚本无权限报 SCRIPT_DENIED，未命中的正文不进入上下文 |
| S3 | [MCPHub与客户端](#discover) | 服务器分页游标循环报 INVALID_CURSOR；新工具默认未授权 |
| S4 | [账号连接](#connect) · [钉钉动作执行](#dispatch) | 发送后超时进入 NEEDS_RECONCILIATION，不盲目切换通道重发 |
| S5 | [事件与定时触发](#receive) | 重复事件返回旧 Run，非法签名报 INVALID_SIGNATURE 且不创建任务 |
| S6 | [资源市场及插件](#publish-package) | 升级新增写权限报 REAPPROVAL_REQUIRED，旧版仍可回滚；卸载前列出引用方 |
| S7 | [对外MCP及SDK](#expose) | 隐藏工具直接调用报 TOOL_NOT_VISIBLE；Python 和 TS 读取同一事件样本结果一致 |
| S8 | [卸载与撤销](#revoke) | 撤销与排队并发，执行时返回 BINDING_REVOKED；不会误删外部数据 |

## 分发和授权

安装向导依次展示来源固定版本、摘要、权限差异、依赖及运行环境。包来源允许手建、ZIP、目录、GitHub/Gitee 固定提交和受限 URL。解析到隔离暂存区，拒绝绝对路径、链接逃逸与超限解压。manifest 包含 name、version、kind、digest、inputSchema、outputSchema、permissions、dependencies、runtime。发布只复制允许分发的定义。各频道共享列表、版本详情、安装、停用、回滚和卸载。来源标记 Official、Space、Platform、External。

```text
DISCOVERED → INSPECTED → AWAITING_CONSENT → INSTALLED → ENABLED
ENABLED → DISABLED → UNINSTALLED
upgrade = compareDigestAndScopes(current, candidate)
if expanded: retain current and request consent
effective = actor ∩ space ∩ app ∩ connection ∩ installedActions ∩ runPolicy
```

工具输入先按 Schema 校验，访问范围按服务端可信配置计算。安装同摘要按空间复用，升级发布新不可变版本，历史引用保留。第三方包不进入应用 classpath。受信 Java 扩展由部署者审核后装配，内置节点与扩展节点使用同一描述符。模型、工具、解析、检索、触发器等扩展点在首个真实实现和替换测试到位后开放。

## Skill 与 MCP

读取 SKILL.md 的 name、description 建立元数据索引；用户显式 $name 优先，否则按授权候选描述筛选前五，再加载选中正文。references 和 assets 按需读取，scripts 只允许在沙箱内按确认版本运行。asterloom.yaml 可声明扩展依赖，不影响标准技能识别。

MCP 首个互操作基线固定 2025-11-25，HTTP 远端采用 Streamable HTTP，stdio 限受控进程。按初始化协商的能力分页调用 tools/list、resources/list、prompts/list，游标去重并设置总页上限。目录变更按工具名及 schema 摘要差异重新授权。tools/call 进入统一工具网关，连接超时按动作性质处理。服务端仅导出管理员允许且当前用户有权的发布版本。测试 Python/TypeScript 客户端的发现、长任务句柄和取消，旧传输只在实际兼容需求出现时启用。

## 钉钉垂直场景

1. 连接页选择 PERSONAL、SPACE 或 APPLICATION，回调地址来自部署白名单。一次性事务绑定账号、空间、客户端、回调和有效期，服务端换取密钥并写入凭证服务。刷新加版本锁，失效引导重连。
2. 发现待办、日志和群消息操作，映射为内部动作 todo.list、log.list、message.send。动作名为平台语义，实际远端方法取自授权目录，未发现时禁用，不猜测接口。
3. 周报技能只取用户授权的时间范围。生成草稿供修改，审批绑定正文摘要、群 ID 和执行者。内容变化必须重新确认，发送后用回执核对。
4. 事件入口校验提供方原始报文及签名，订阅映射决定空间和发布版本。唯一键为 subscriptionId + eventId。重复消息返回原任务，撤销连接同时禁用触发器。定时和手动触发复用同一发布快照。
5. 模式切换、API 导入与 CLI 均需新建可审核动作定义。CLI 受沙箱约束，OpenAPI 仅允许白名单主机与明确 operationId，禁止导入隐含密钥。

### 已有连接器的优先次序

连接器面向用户暴露“连接账号 → 查看授权 → 选择动作 → 试运行 → 绑定应用”。标准 MCP、OpenAPI 3.x、OAuth、受控 CLI 统一映射为 ActionDescriptor，字段含 provider、remoteOperation、inputSchema、outputSchema、risk、idempotency、requiredScopes。优先复用钉钉官方可发现操作。同一动作固定本次调用的传输和账号，写入超时不跨通道重发。缺少权限时显示所需范围并跳转重新授权。

| 功能 | 主验收与反例 |
|---|---|
| SkillHub / MCPHub | 分频道检索、详情、来源、权限、依赖、版本、安装、升级、回滚、卸载。安装新版本不改变既有发布绑定，卸载前提示占用应用。 |
| 外部事件 | 订阅按签名原文验证，事件字段只映射白名单变量，详情页只展示脱敏摘要。断网重投与停用订阅交错时检查唯一触发及撤权。 |
| 插件 | 受信 Java 节点可通过描述生成表单；第三方脚本必须隔离。开放模型、工具、解析、检索、存储、评测和触发器的扩展边界按真实使用建立。 |
| MCP Server | 只展示调用者可访问的工具，支持知识、Agent、AgentFlow。等待审批时返回可查询句柄。个人账号凭证不得随市场资源导出。 |

## 执行与数据契约

### 调用顺序

```mermaid
sequenceDiagram
    Marketplace->>Registry: authorize and resolve
    Registry->>Gateway: validate pinned input
    Gateway->>Connector: execute with budget
    Connector-->>Marketplace: result or durable handle
```

### 状态迁移

```mermaid
stateDiagram-v2
    [*] --> DISCOVERED
    DISCOVERED --> INSPECTED
    INSPECTED --> AWAITING_CONSENT
    AWAITING_CONSENT --> INSTALLED
    INSTALLED --> ENABLED
    ENABLED --> DISABLED
    DISABLED --> UNINSTALLED
    INSPECTED --> REJECTED
```

### 核心关系

```mermaid
erDiagram
    ext_package ||--o{ ext_binding : authorizes
    ext_subscription ||--o{ ext_delivery : receives
```

### 配置或测试样例

```json
{
  "kind": "skill",
  "name": "weekly-report",
  "version": "1.0.0",
  "permissions": [
    "todo.list"
  ],
  "dependencies": [
    "dingtalk"
  ],
  "runtime": "instructions",
  "entry": "SKILL.md"
}
```

### 安装、绑定和执行三层关系

ext_installation 按空间和包锁定授权摘要；ext_capability 的 action 描述单项输入、输出和副作用。ext_binding 是发布版本允许的动作集合。三层状态任意失效均禁止调用。ext_plugin 仅保存受信入口引用。mcp_tool 的 schema_digest 变化使旧授权暂停。skill_resource 路径规范化后唯一，ext_consent 的过期时间限制可调用范围。

## 功能、接口与任务

每项按契约、服务、联调顺序完成。后一项默认依赖前一项联调完成，可提前准备独立夹具。任务号全局唯一。失败路径要求同时核查响应、状态与外部调用次数。

### S0

<a id="inspect"></a>

#### 扩展包检查 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `ext_package`。
- `POST /api/v1/extension/inspect`　fileId、kind → packageId、permissions
- `InspectResult inspect(ActorContext actor, InspectCommand command)`

- [ ] V120-INSPECT-001　确定 ext_package 读写范围、输入校验和 PACKAGE_INVALID 失败夹具。
- [ ] V120-INSPECT-002　`asterloom-extension-core` 接入 `inspect`。安装预览校验摘要、清单、解包路径、总大小及依赖图，拒绝路径逃逸与不支持的运行时。
- [ ] V120-INSPECT-003　`/studio/extension` · InspectPanel 联调。越界引用报 PACKAGE_INVALID；未审批包在节点库不可见。

### S1

<a id="bind-tool"></a>

#### 能力注册及授权 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `ext_binding`。
- `POST /api/v1/extension/bind-tool`　packageId、releaseId、actions → bindingId
- `BindToolResult bindTool(ActorContext actor, BindToolCommand command)`

- [ ] V120-BIND-TOOL-001　确定 ext_binding 读写范围、输入校验和 ACTION_DENIED 失败夹具。
- [ ] V120-BIND-TOOL-002　`asterloom-extension-core` 接入 `bindTool`。应用工具页展示风险和输入输出，安装授权与运行授权求交集，绑定确切版本和动作集合，停用同步失效。
- [ ] V120-BIND-TOOL-003　`/studio/extension` · BindToolPanel 联调。用户只授予读权限，执行 send 返回 ACTION_DENIED；无外部调用。

### S2

<a id="install-skill"></a>

#### SkillHub安装及加载 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `skill_version`。
- `POST /api/v1/extension/install-skill`　packageId、source → versionId、commands
- `InstallSkillResult installSkill(ActorContext actor, InstallSkillCommand command)`

- [ ] V120-INSTALL-SKILL-001　确定 skill_version 读写范围、输入校验和 SCRIPT_DENIED 失败夹具。
- [ ] V120-INSTALL-SKILL-002　`asterloom-extension-skill` 接入 `installSkill`。安装本地包或固定 Git 提交，读取 SKILL.md 头部索引。输入 $ 指定或按描述召回，选中后加载正文，脚本走沙箱。
- [ ] V120-INSTALL-SKILL-003　`/studio/extension` · InstallSkillPanel 联调。同名不同作者隔离；脚本无权限报 SCRIPT_DENIED，未命中的正文不进入上下文。

### S3

<a id="discover"></a>

#### MCPHub与客户端 · P0

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `mcp_server`。
- `POST /api/v1/extension/discover`　transport、endpoint、credentialId → serverId、tools
- `DiscoverResult discover(ActorContext actor, DiscoverCommand command)`

- [ ] V120-DISCOVER-001　确定 mcp_server 读写范围、输入校验和 INVALID_CURSOR 失败夹具。
- [ ] V120-DISCOVER-002　`asterloom-extension-mcp` 接入 `discover`。连接页初始化协商能力，分页发现工具、资源和提示词，记录 schema 摘要，变化后停用受影响绑定并提示重审。
- [ ] V120-DISCOVER-003　`/studio/extension` · DiscoverPanel 联调。服务器分页游标循环报 INVALID_CURSOR；新工具默认未授权。

### S4

<a id="connect"></a>

#### 账号连接 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `ext_connection`。
- `POST /api/v1/extension/connect`　provider、scope、callbackId → connectionId、authorizeUrl
- `ConnectResult connect(ActorContext actor, ConnectCommand command)`

- [ ] V120-CONNECT-001　确定 ext_connection 读写范围、输入校验和 OAUTH_STATE_INVALID 失败夹具。
- [ ] V120-CONNECT-002　`asterloom-extension-connector` 接入 `connect`。连接向导显示个人、空间或应用授权，绑定随机 state、PKCE 与回调白名单。回调仅写密钥引用，刷新令牌时互斥。
- [ ] V120-CONNECT-003　`/studio/extension` · ConnectPanel 联调。跨用户或重复回调报 OAUTH_STATE_INVALID；凭证不进入浏览器列表。

<a id="dispatch"></a>

#### 钉钉动作执行 · P1

- 调用边界　资源本人或取得该动作授权的调用者。主表 `ext_action`。
- `POST /api/v1/extension/dispatch`　connectionId、action、params → invocationId
- `DispatchResult dispatch(ActorContext actor, DispatchCommand command)`

- [ ] V120-DISPATCH-001　确定 ext_action 读写范围、输入校验和 NEEDS_RECONCILIATION 失败夹具。
- [ ] V120-DISPATCH-002　`asterloom-extension-connector` 接入 `dispatch`。节点页按官方可发现能力选择日志、待办、消息；先走官方 MCP，缺口再用经核实的 OpenAPI，发送展示群与正文摘要并审批。
- [ ] V120-DISPATCH-003　`/studio/extension` · DispatchPanel 联调。发送后超时进入 NEEDS_RECONCILIATION，不盲目切换通道重发。

### S5

<a id="receive"></a>

#### 事件与定时触发 · P1

- 调用边界　签名验证后的订阅主体。主表 `ext_delivery`。
- `POST /api/v1/webhooks/delivery`　subscriptionId、eventId、payload → runId
- `ReceiveResult receive(ActorContext actor, ReceiveCommand command)`

- [ ] V120-RECEIVE-001　确定 ext_delivery 读写范围、输入校验和 INVALID_SIGNATURE 失败夹具。
- [ ] V120-RECEIVE-002　`asterloom-extension-connector` 接入 `receive`。事件页配置订阅和字段映射，校验原始请求签名、时间窗和事件来源，先落去重记录和任务再应答，定时触发走 Quartz。
- [ ] V120-RECEIVE-003　`/studio/extension` · ReceivePanel 联调。重复事件返回旧 Run，非法签名报 INVALID_SIGNATURE 且不创建任务。

### S6

<a id="publish-package"></a>

#### 资源市场及插件 · P1

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `ext_listing`。
- `POST /api/v1/extension/publish-package`　packageId、channel、version → listingId
- `PublishPackageResult publishPackage(ActorContext actor, PublishPackageCommand command)`

- [ ] V120-PUBLISH-PACKAGE-001　确定 ext_listing 读写范围、输入校验和 REAPPROVAL_REQUIRED 失败夹具。
- [ ] V120-PUBLISH-PACKAGE-002　`asterloom-extension-core` 接入 `publishPackage`。市场按应用、流程、Prompt、Skill、MCP、Connector 和插件分频道。发布脱敏清单，安装固定摘要。节点配置根据 Schema 动态生成。
- [ ] V120-PUBLISH-PACKAGE-003　`/studio/extension` · PublishPackagePanel 联调。升级新增写权限报 REAPPROVAL_REQUIRED，旧版仍可回滚；卸载前列出引用方。

### S7

<a id="expose"></a>

#### 对外MCP及SDK · P1

- 调用边界　空间 Editor 或 Owner，且拥有目标资源编辑权。主表 `mcp_export`。
- `POST /api/v1/extension/expose`　releaseId、actions → exportId
- `ExposeResult expose(ActorContext actor, ExposeCommand command)`

- [ ] V120-EXPOSE-001　确定 mcp_export 读写范围、输入校验和 TOOL_NOT_VISIBLE 失败夹具。
- [ ] V120-EXPOSE-002　`asterloom-extension-mcp` 接入 `expose`。开发者配置检索、Agent 与流程的可见工具，按来访 token 过滤列表，执行复用网关，长任务只返回任务句柄。
- [ ] V120-EXPOSE-003　`/studio/extension` · ExposePanel 联调。隐藏工具直接调用报 TOOL_NOT_VISIBLE；Python 和 TS 读取同一事件样本结果一致。

### S8

<a id="revoke"></a>

#### 卸载与撤销 · P0

- 调用边界　资源本人或取得该动作授权的调用者。主表 `ext_revocation`。
- `POST /api/v1/extension/revoke`　bindingId、reason → disabled
- `RevokeResult revoke(ActorContext actor, RevokeCommand command)`

- [ ] V120-REVOKE-001　确定 ext_revocation 读写范围、输入校验和 BINDING_REVOKED 失败夹具。
- [ ] V120-REVOKE-002　`asterloom-extension-core` 接入 `revoke`。管理员查看引用树，禁新调用并撤销连接，停止触发器，保留历史审计及待核对动作。
- [ ] V120-REVOKE-003　`/studio/extension` · RevokePanel 联调。撤销与排队并发，执行时返回 BINDING_REVOKED；不会误删外部数据。

## 部署与验收

遵循[全局部署顺序](../../ARCHITECTURE.md)。新增配置目标 ASTERLOOM_EXTENSIONS_ENABLED，演练时先关后开。前提为受信来源、OAuth 回调、事件入口、MCP 服务。未满足时保持功能关闭并记录具体诊断。

1. 在还原副本执行[增量设计](database.sql)对应的已评审迁移，比较前版关键行数、授权与版本摘要。
2. 仅对测试空间开放，复测以下场景。安装周报 Skill，连接钉钉，定时读取待办，用户审批后发至指定群，回查回执。
3. 注入故障并核对结果。撤销钉钉授权后旧流程无法发送；重放相同事件仅产生一个任务。
4. 回退时停订阅并撤销 token，保留去重键和外部回执，切回上版能力绑定。变更前后记录镜像 digest、活动配置版本与未完成任务。

- [ ] 在前版数据副本及全新环境执行升级，保留迁移前后行数和校验摘要。
- [ ] 安装周报 Skill，连接钉钉，定时读取待办，用户审批后发至指定群，回查回执。
- [ ] 撤销钉钉授权后旧流程无法发送；重放相同事件仅产生一个任务。
- [ ] 本版所有联调断言通过，补充越权、撤销和重复提交用例。
- [ ] 演练上文部署与回退步骤，确认前版主场景仍可执行。
- [ ] 附构建提交、环境版本、报告路径、阻塞项和验收人确认记录。

未满足的项保持未勾选。

**变更记录**　未发布。验收后补充提交、镜像、迁移、用例结果、回滚入口与用户确认。
