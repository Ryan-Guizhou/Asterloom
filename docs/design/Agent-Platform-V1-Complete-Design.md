# Asterloom（星织）1.0.0：一体化智能体研发平台与企业级 RAG 知识引擎

> 设计文档 | 2026-12-08 | 产品版本 1.0.0
>
> 本文是 Asterloom 1.0.0 的目标设计。版本范围和完成状态以根目录 [ROADMAP.md](../../ROADMAP.md) 为准。本版包含双入口、提示词工程、意图识别、模型、上下文、记忆、Rules、ReAct、自主规划、Workflow、Skill/MCP、市场、评测、经验闭环，以及 8 个后端 Maven 模块。知识引擎包含多渠道接入、索引前增强、生成前查询预处理、复杂问题拆解、多路召回与融合、证据组装和质量评测。接口、数据表、数值初值与流程是设计建议，随阶段评审和真实业务验证落地。

## 阅读说明

2026-12-10 补充：产品需求与业务验收以 [PRD](PRD-Asterloom.md) 为基线；固定准备责任链、逐轮上下文 Pipeline、Agent Framework、Graph、工具及 Worker 的执行契约见 [统一运行时设计](Unified-Runtime-Design.md)。本文继续作为详细领域设计；两份新增文档不改变 1.0.0 八模块单进程、PostgreSQL 基线及 S0–S6 范围。后续 peach-cloud 分布式演进单独评审。

本方案供产品、架构、研发、测试评审；在仓库中直接阅读本文件，`assets/` 与 `diagrams/` 分别保存设计图和可维护的图源。附带 4 张此前生成的 PNG 概念图、4 张独立绘制的可编辑 SVG（架构、RAG、Client、Studio）及 20 张静态流程 SVG。概念图中的旧布局、示例模型/版本、状态和英文命名不构成已实现事实；文字契约与规范化 SVG/流程图源文件为本轮设计基准。每张流程图都提供独立 SVG，可在支持 Markdown 图片的编辑器正常查看；Mermaid 源文件放在 `diagrams/`，便于后续编辑，不要求阅读器安装 Mermaid 插件。

## 1.0.0 知识引擎

| 范围 | 设计位置 | 原则 |
|---|---|---|
| 多渠道入库、结构及索引增强 | §10.2–10.3 | 复用原入库 Pipeline、统一来源与版本 |
| 生成前预处理、查询计划、多路召回、复杂问题 | §10.4 | 不将所有问题交给 LLM 多步执行；依据场景和预算启用 |
| 证据、文件引用、质量诊断 | §10.5–10.9 | 先验原文与权限、后生成，定位召回和准确率失败原因 |
| 与现有平台联动 | §3、§6–9、§12、§14–16、§18–19 | 复用 API、运行时、评测、配置与任务；不增 Maven 模块和 Workflow 节点 |

## 阅读导航

1. [产品定位、用户与范围](#section-01)
2. [双入口与产品信息架构](#section-02)
3. [AI Client：对话客户端](#section-03)
4. [Prompt Studio 与输入助手](#section-04)
5. [Intent Engine：意图识别与路由](#section-05)
6. [应用、版本及发布](#section-06)
7. [技术架构、模块与技术选型](#section-07)
8. [统一运行时、计划和多 Agent](#section-08)
9. [模型、上下文、记忆和规则](#section-09)
10. [企业级 RAG：证据优先的双 Pipeline](#section-10)
11. [Tool、Skill、MCP 与市场](#section-11)
12. [Workflow / Chatflow Studio](#section-12)
13. [任务工作空间与执行隔离](#section-13)
14. [评测、诊断、反馈与经验沉淀](#section-14)
15. [数据、API、事件与状态](#section-15)
16. [安全、运维、部署及成本](#section-16)
17. [差异化与产品商业策略](#section-17)
18. [分期研发与验收](#section-18)
19. [技术决策、边界及参考](#section-19)

<a id="section-01"></a>

## 1. 产品定位、用户与范围

### 1.1 产品定位

一套面向 AI 应用开发者、企业研发与 IT 团队的可私有化智能体应用平台。不是单纯的模型聊天壳，也不追求无边界的万能低代码平台。产品提供两条互通路径：

- 自主智能体：以自然语言理解目标、查询知识、动态加载 Skill/MCP、执行工具、进行轻量或完整规划并验证交付。
- 确定性自动化：以 Vue Flow 画布配置 Workflow/Chatflow，稳定重复执行、支持 API/定时/Webhook 触发，并可嵌入自主 Agent。

首批市场验证聚焦研发、运维、企业知识与业务自动化。通用底座兼容其他行业。当前产品版本是 1.0.0，包含全部核心域；完成状态见根目录 ROADMAP.md。

| 角色 | 主要入口 | 完成目标 |
|---|---|---|
| 普通用户 | AI Client | 选择应用、提出目标、补全需求、审批、使用答案或产物 |
| 应用开发者 | Studio | 创建 Agent/Workflow → 配置 → 调试 → 评测 → 发布 |
| 业务运营人员 | Studio | 知识更新、模板维护、评测、失败归因、经验审核 |
| 扩展开发者 | Studio | 导入或打包能力、测试、审核、发布、维护版本 |
| 空间管理员 | Studio 设置 | 成员、权限、连接凭证、配额、审计 |
| 外部系统 | OpenAPI / MCP Server | 调用已发布应用，读取执行进度与结果 |

### 1.2 核心场景与产品目标

| 场景 | 用户任务 | 必需能力 | 成功定义 |
|---|---|---|---|
| 企业知识助手 | 根据当前制度和技术资料回答 | RAG、意图、证据与文件召回、ACL | 有原文证据、定位和正确版本；授权文件可预览/下载；无答案明确说明 |
| 研发专家 | 分析代码和 CI，输出解决方案 | Plan、Agent、Skill、MCP、工作空间 | 计划可编辑，真实执行及验证证据可追溯 |
| 自动化日报 | 定时读取 CI/数据并输出报告 | Workflow、连接器、调度、产物 | 稳定重复执行，失败可定位，通知不重复 |
| 客服 Chatflow | 分类、补全订单号、查询并回复 | 意图/槽位、会话变量、RAG、MCP | 多轮正确路由，避免未经授权修改订单 |
| 应用迭代 | 修改提示词或更换模型 | Prompt 优化、版本、回归评测 | 比较同一数据集后确认发布，支持回滚 |

目标指标：首个应用创建耗时、首次成功执行率、应用发布后实际调用率、业务解决率、单次成功任务成本、P95 延迟、知识更新延迟、错误定位耗时、经验复用收益。先记录基线和真实访谈，再确定目标值，不以节点数量或插件数量代替成功指标。

### 1.3 范围与非目标

必须具备：Chat、Plan、Agent、Workflow，Auto 作为可选策略；Prompt 自动补全/模板/生成/优化；意图识别、槽位提取、澄清与路由；Model、Context、Memory、Rules（AGENTS.md/AGENT.md/CLAUDE.md/CLOUD.md 等兼容）、双 RAG Pipeline（证据、文件召回、原文定位、多渠道数据接入、生成前查询增强、复杂问题拆解及分阶段质量回归）、Skill、MCP、Tool、市场、ReAct、自主规划、多 Agent、工作空间、评测、经验沉淀、运行记录、发布及 API。Workflow 也支持会话型 Chatflow。

首版不做：训练基础模型、任意 JAR 热装载、全面微服务化、自研通用 BPM 或 ETL、无限自主授权、所有任务强制 DAG、无审核自我进化、复杂计费分成、默认支持全部模型/文档格式/外部系统。不承诺首版原生桌面控制能力或浏览器自动化；需要时通过受控插件扩展。

<a id="section-02"></a>

## 2. 双入口与产品信息架构

原图是 Studio 的「我的应用」列表，左侧空间切换、工作台、智能体、应用、资源、市场、质量、运行任务、设置适合作为管理侧基线；不照搬到普通使用者客户端。

![流程图 01：产品双入口与应用运行](assets/flows/01-product-entry.svg)

[Mermaid 源文件](diagrams/01-product-entry.mmd)

两入口同一认证会话、同一 workspace 权限和后端。Client 不显示未发布草稿；Studio 调试使用 draft revision 与开发连接。用户有 Studio 权限才显示切换入口。首版一个 Vue3 SPA，两个独立 Layout；可配置登录后的默认入口。客户端优先 Web，响应式和移动端可用，桌面端以后有本地执行需求再评审 Tauri/Electron，不新增一套后端。

### 2.1 AI Client 导航

| 一级 | 内容 |
|---|---|
| 新对话 | 默认助手、快捷模板、应用选择、模式选择 |
| 历史会话 | 按时间、搜索、重命名、置顶、归档、删除、分支对话 |
| 我的应用 | 已发布且有权使用的 Agent / Workflow / Chatflow，收藏与最近使用 |
| 我的任务 | 运行中、等待输入、待审批、已完成/失败任务；继续、取消、查看产物 |
| 知识与文件 | 已授权知识检索、文件搜索、历史引用与上传附件；不是另一个完整管理后台 |
| 设置 | 主题、语言、默认模型（按权限）、输入补全、记忆管理、隐私 |

### 2.2 Studio 导航（调整原图）

| 一级 | 二级/关键能力 |
|---|---|
| 工作台 | 最近应用、待审核、待审批、运行异常、快速创建 |
| 我的应用 | 应用列表、Agent Studio、Workflow/Chatflow Studio、应用详情；不另建重复的独立应用列表 |
| 资源中心 | 模型、提示词库、业务规则/意图库、知识库、记忆、文件、共享 Agent/Workflow 组件 |
| 扩展市场 | 官方精选、企业私有、社区、MCP、Skill、组合插件、应用/提示词模板；我的安装与连接调试 |
| 质量中心 | 评测集、实验、知识缺口、反馈、经验候选、发布门禁 |
| 运行与任务 | Run、任务与审批、调用链、检索追踪、用量、产物、错误归因 |
| 系统设置 | 空间与成员、权限、环境、模型/连接凭证、API Key、配额、审计、市场审核、系统配置 |

应用详情固定标签：配置、调试、评测、运行记录、版本、发布/API。模型、Prompt、Intent、RAG、Skill、MCP 是配置标签或资源中心链接，不要求使用者逐个学习。开发者可从当前应用创建缺失资源，再返回原页面保留未保存配置。资源列表显示被哪些应用引用，删除前检查依赖。

### 2.3 UI 设计原则

国内企业用户常见的左导航、列表/卡片、表单、抽屉、步骤式发布；客户端则简洁、内容居中，发送框固定于可视区域，工作进度在右侧可折叠。主要操作统一主色（例如低饱和青绿），普通按钮中性，删除/撤销使用危险色，不用颜色装饰所有模块。浅色、深色、高对比与中英文 i18n；图标配文字，焦点可见，键盘可操作。默认隐藏高级参数；表单有合理默认值、连接测试、错误定位。避免每次都出现架构解释和空数据指标。

<a id="section-03"></a>

## 3. AI Client：对话客户端

### 3.1 首页及进行中会话

![图 1：AI Client 页面规划（规范化 SVG）](assets/client.svg)

![图 2：此前生成的 AI Client 概念图](assets/client-concept.png)

以上为目标界面。生成概念图展示了欢迎区、对话和上下文抽屉，实际产品区分空会话和进行中会话；右抽屉默认收起。模型名、版本和规则文件均为演示，不代表已接入。以下文字线框为补充交互契约，不是已完成的 UI 截图。参考用户给出的 Studio 左侧结构，但客户端保持类似常见聊天产品的轻量体验。欢迎页中心输入框；发送后输入框移到底部，保留对话历史。任务面板只在复杂运行或用户打开时出现。

```text
┌──────────────────────┬────────────────────────────────────────────────┐
│ Asterloom       [⌄]  │  通用助手  ▾       模型：默认智能  ▾   [Studio] │
│ + 新对话              │                                                │
│ 我的应用              │                今天想完成什么？                 │
│ 我的任务          2   │                                                │
│                      │    [分析项目] [查阅知识] [生成报告] [编写方案]     │
│ 历史会话              │                                                │
│ 今天                 │  ┌───────────────────────────────────────────┐ │
│  CI 故障诊断          │  │ 帮我分析 Jenkins 构建失败…                 │ │
│  技术设计评审         │  │        灰字建议：定位原因并给出验证步骤      │ │
│ 昨天                 │  │ +附件  @资源  /模板   ✨优化提示词           │ │
│  Redis 缓存问题       │  │ Auto ▾   深度思考(可用时)   工具 ▾     ↑发送 │ │
│                      │  └───────────────────────────────────────────┘ │
│ 设置 / 用户头像       │           Tab 接受建议 · Esc 忽略               │
└──────────────────────┴────────────────────────────────────────────────┘
```

进行中会话：用户消息、可折叠行动摘要、工具调用状态、原文引用、计划卡、审批卡、文件卡；不展示模型隐藏推理链。右侧可折叠面板显示计划任务、已完成/阻塞、当前阶段、费用估算与产物。快速对话不显示任务面板。RAG 回答按需展示简洁的「正在检索资料」状态、来源与引用；复杂问题可展开各子问题及缺口。无结果区分资料缺失与来源暂时不可用，不给普通用户展示算法分数和内部实现术语。

### 3.2 应用选择与模式选择是不同维度

应用类型：Agent（默认）、Workflow（表单/结构化任务）、Chatflow（对话触发固定流程）。产品统一选择菜单中提供「运行工作流」入口，但内部用 targetType=WORKFLOW/CHATFLOW，不把图执行与 LLM 策略混为同一个枚举。用户可选 Workflow 目标并在对话中输入参数；应用不能擅自切换为写工具 Agent。

| 工作方式 | Client 标签 | 默认行为 |
|---|---|---|
| AUTO | 自动 | 在该应用授权范围内选择 Direct / ReAct / Todo / DAG，提示用户必要的规划或审批 |
| CHAT | 对话 | LLM 对话、RAG、允许的只读工具；不修改外部资源 |
| PLAN | 计划 | 只读调研、澄清、生成可修改的计划和验收标准；确认后另起 Agent Run |
| AGENT | 执行 | 动态能力选择、ReAct、按需规划和执行；受风险审批及预算限制 |
| WORKFLOW 入口 | 工作流 | 选择已发布 Workflow/Chatflow，填写/提取参数；按固定图执行 |

默认通用助手来自平台内置发布应用，不是全权超级管理员。使用者只看到应用支持的模式、允许的模型和资源；对受控发布应用，开发者可锁定模型及工具范围。推理强度开关仅在模型供应商真实支持时显示，与 PLAN/AGENT 无关。显式模式是约束，AUTO 不得越权升级。会话中的新消息创建新 Run；切换模式只影响下一 Run，不回溯修改已执行操作。

### 3.3 输入框与交互契约

| 交互 | 体验与边界 |
|---|---|
| 普通输入 | 支持多行、复制粘贴、Markdown、中文 IME；Enter 发送/Shift+Enter 换行可配置；候选未确认不发送 |
| 自动补全 | 停止输入后显示灰色建议，Tab 接受，Esc 隐藏；不自动发送或修改原草稿；可一键关闭 |
| / 模板 | 搜索个人/团队/公开模板、快捷命令；按变量 Schema 弹轻量表单；确认填入草稿 |
| @ 资源 | 选择授权知识库、文件、已发布 Agent、Workflow、Skill；按稳定 ID 保存，不仅保存显示名 |
| 附件 | 文件上传、解析进度、图像/文档引用，错误可重试；临时附件默认不进入正式知识库 |
| 提示词优化 | 点击后生成候选，对比原文、展示修改点，接受/替换/复制，支持撤销；不自动执行 |
| 模型/模式 | 可选项受应用、空间、用户权限和模型能力控制；切换不丢输入 |
| 上下文 | 显示附加资源、记忆、实际加载的 Rules/AGENTS.md/CLAUDE.md/CLOUD.md、版本及命中原因；高级详情按需展开 |
| 回答 | 流式、停止、复制、反馈、分支、重新生成（写操作不盲目重放）、逐条引用与原文定位；相关文件卡可预览/下载/再次 @ 引用，区分检索文件和生成产物 |
| 长任务 | 离开页面可继续；支持重新连接、阶段性交付、排队、取消、等待审批与用户补充 |

Agent 进行中追加需求：保存 command/updateRequest，运行时在安全步骤边界读取；取消未执行任务或提出新 plan revision。对已经发出的外部副作用不能假装撤销。若新需求扩大权限或改变已审批动作，重新审批。普通编辑历史消息创建分支，不覆盖旧审计轨迹。

### 3.4 Plan、审批和 Workflow 的实际交互

Plan 输出结构化可编辑卡片（目标、约束、任务、依赖、预计产物、验收条件、缺少能力）；支持删除/重排/调整，版本冲突提示。确认按钮「执行计划」创建 Agent Run 并绑定批准版本；仅确认计划不等于授权所有写工具。审批卡展示具体资源、动作、参数摘要、影响与允许范围，提供允许一次/受控范围内允许/拒绝。拒绝时模型获得结构化拒绝事件，可另寻方案，不重复弹同一请求。

Workflow 应用从声明的输入 Schema 生成表单。若用户自然语言输入，意图和槽位引擎提取候选字段，关键参数须核验；无歧义且只读可直接运行，有副作用按策略确认。Chatflow 共享同一 session 的会话变量，每轮是独立 Run，不把整段对话永久占用执行线程。

<a id="section-04"></a>

## 4. Prompt Studio 与输入助手

这是 V2.1 已经纳入的核心能力域。必须区分「用户正在输入的提示词」与「应用运行所用的版本化系统提示词」。两者共享模板与模型基础设施，但权限、生命周期和成本策略不同。

### 4.1 四类能力

| 能力 | 入口 | 结果 |
|---|---|---|
| Prompt Completion | Client 输入框、Studio 编辑器 | 续写、变量/术语补全候选，不改变原输入 |
| Prompt Template | /快捷模板、资源中心、LLM 节点 | 可复用的参数化提示词、类型校验、版本 |
| Prompt Generation | 从需求生成 Agent/LLM 节点提示词 | 带角色、目标、边界、示例、输出约束的草稿 |
| Prompt Optimization | Client 润色、Studio 优化与实验 | 保留原意的候选版本、Diff、评测对比 |

额外支持推荐下一问（Follow-up Suggestions），它是在完成回答后生成建议，不等于输入补全，也不是自动调用工具。模型返回建议文本或结构化候选，不负责实际提交任务。

### 4.2 自动补全的两级实现

低成本补全：先本地匹配 `/` 模板名、`@` 资源、变量名、最近使用的公开术语；Studio 编辑器可根据上游 Schema 补全 `{{变量}}`、结构化 JSON 字段。不需要每个按键都请求大模型。

智能续写：用户停顿、输入长度达到可配置最小值、当前没有 IME composition 时才请求低延迟模型。建议初值 debounce 400–700 ms、最多 1 个在途请求、输出 32–96 tokens；上限、触发与延迟目标通过压测和使用数据调优。无能力/超时/异常返回空建议，不影响普通发送。先实现后缀续写，不为首版实现所有光标中间改写能力。

![流程图 02：输入自动补全时序](assets/flows/02-input-completion.svg)

[Mermaid 源文件](diagrams/02-input-completion.mmd)

前端 AbortController 取消旧请求，后端请求携带 draftId/revision/requestId，旧 revision 响应必须忽略；光标改变、用户删除、切换应用/模式或开始 IME 组合输入时取消。UTF-16 range 与前端编辑器一致，服务端校验不切断代理对/组合字符；Tab 仅在有可用补全时接管，其他情况下保持可访问性。建议可接受整段或后续分词接受（增强项）；不接受的候选不进入历史、不成为长期记忆、不写入业务日志。

隐私与成本：默认仅上传当前文本及最小授权上下文，不自动读取所有历史、附件全文、私人知识库或其他应用；外部模型传输政策与空间一致，敏感场景可禁用外发补全或指定私有模型；不要记录每个未发送草稿。补全独立用量类别和速率配额，不抢占生产 Run 的执行池。缓存只限草稿/会话作用域及上下文版本，避免跨用户泄露。用户可以关闭补全，手动优化始终可用。

建议接口（非现有 API）：

```json
{
  "draftId": "draft-01",
  "draftRevision": 12,
  "sessionId": "session-01",
  "applicationId": "app-qa",
  "mode": "PLAN",
  "text": "帮我分析 Jenkins 构建失败",
  "cursorUtf16": 17,
  "contextRefs": [],
  "editorKind": "USER_INPUT"
}
```

`cursorUtf16` 示例表示客户端实际计算的光标位置，服务端以当前文本长度及合法位置校验，不信任任意 range。响应含 suggestionId、draftRevision、start/end、insertText、kind、expiresAt；客户端检查 revision/selection 再接受。模板搜索另走轻量查询，不能把变量自动补全误作 LLM 补全。

### 4.3 Prompt 模板体系

模板包含类型 USER_INPUT / SYSTEM / WORKFLOW_NODE / EVALUATOR / ROUTER，标题、用途、语言、适用应用/模型、标签、输入变量、角色消息、约束、输出 Schema、示例、模板版本、测试集和作者。个人、空间与公共库区分权限。官方提供精选常用模板（总结、翻译、研发诊断、知识问答、结构化提取、报告、测试设计等）。公共发布需审核，不复制私有资料、密钥或运行记录。

```json
{
  "name": "CI 故障诊断",
  "kind": "USER_INPUT",
  "version": 1,
  "variables": [
    {"name": "repository", "type": "string", "required": true, "label": "仓库"},
    {"name": "branch", "type": "string", "default": "main", "required": false},
    {"name": "constraints", "type": "string", "default": "先给方案，不修改代码"}
  ],
  "body": "分析 {{repository}} 的 {{branch}} 分支 CI 失败，定位原因并提供验证步骤。约束：{{constraints}}。"
}
```

模板渲染只支持白名单变量、简单格式化，不执行任意表达式、文件读取或远程访问。必填值缺失时提示用户；敏感字段按权限和用途处理。变量是数据，不升级为系统指令。文件类型传 Ref，凭证仅以 server-side credentialRef 注入受控工具，不渲染进 Prompt。JSON/代码示例的花括号要支持转义；平台语法和 Spring AI renderer 的具体配置在技术验证固定。

### 4.4 Prompt 优化不是简单扩写

Client 的优化目标：清晰、精确、保留原有约束与意图、补充输出要求。输入例「帮我修 CI」可建议「分析指定仓库当前 CI 失败日志，定位原因，优先提供最小修复建议和编译/测试验证步骤；未经确认不要修改业务逻辑或合并分支」。没有足够信息时提示缺少仓库/分支等变量，而非凭空补充实际事实。

Studio 的优化目标：从任务需求、原模板、用户指定方向、失败样本、评测指标生成一个或多个候选；可选择简洁化、结构化输出、工具选择、引用要求、降低 Token、提升多轮稳定性。保留原始 Prompt、记录 baseVersionId、修改理由、风险提示，语义差异对比。候选不改变平台规则、外部工具权限、禁止动作或业务约束；若用户确实要更改业务规则，明确提示并走独立编辑/确认流程。

![流程图 03：提示词优化与发布](assets/flows/03-prompt-optimize.svg)

[Mermaid 源文件](diagrams/03-prompt-optimize.mmd)

不能用 LLM 自评得分直接覆盖生产提示词。Prompt 版本与模型参数/能力、测试数据集绑定；比较基线与候选使用相同数据和运行策略，分别看任务成功率、结构化输出、引用、工具使用、Token、P95 等。展示原文与改写的差异、代价及退步用例。只有显式接受/保存后才生效；已运行应用不受草稿修改影响。

### 4.5 Prompt 组装与调试

组装时先处理平台不可覆盖政策、空间/应用强制约束与模式，然后处理任务指令、作用域匹配的普通规则、用户输入及历史上下文；详细冲突与优先级以 §9.4 为准。外部证据/工具返回始终作为数据。实际模型 message role 依供应商支持适配，不虚构独立 negative role；规则文本不授予权限。

Prompt Playground 支持指定模型、变量样例、真实或 mock 工具结果、输出 Schema 验证、Token 预估、多个版本并排结果、保存为评测用例。Prompt Inspector 展示渲染后的授权内容、来源与版本、变量缺失、截断信息；内容脱敏，普通用户不默认获得开发者系统 Prompt。

<a id="section-05"></a>

## 5. Intent Engine：意图识别与路由

意图识别不是每次都调用一个大模型做分类，也不是 Router 有权决定一切。它解决用户实际想完成什么、需要哪些参数、应该进入什么应用/工具/检索策略。应支持两种独立用途：平台级选择已授权应用与运行策略；业务级分类作为 Agent/Chatflow/Workflow 中可配置能力。两者共用分类与槽位引擎，意图集合和路由表分别版本化。

### 5.1 意图定义和业务场景

| 意图 | 示例 | 可能路由 |
|---|---|---|
| DIRECT_CHAT | 解释 Redis 是什么 | Chat Direct |
| KNOWLEDGE_QUERY | 当前权限配置规则 | RAG / 知识助手 |
| ANALYSIS_PLAN | 帮我制定改造方案 | Plan、只读调研 |
| EXECUTE_TASK | 帮我修复 CI 并验证 | Agent ReAct/Todo/DAG，写入须授权 |
| RUN_WORKFLOW | 生成今天的日报 | 已发布日报工作流 |
| LIVE_QUERY | 查询当前订单状态 | 业务 Chatflow 或只读 MCP |
| CLARIFY / UNKNOWN | 帮我处理一下 | 请求关键缺失参数、保持原应用 |

上述是平台建议初始标签，不是硬编码限制。业务应用可维护自定义 intent set，如售后「退换货咨询、订单查询、投诉、退款申请、未知」。意图具有稳定 key、中文/英文名称、描述、正例/反例、必需槽位及类型、目标路由、适用范围、priority。不要跨应用共享无法解释的同名标签；分类器配置与路由执行目标版本分离。

### 5.2 决策顺序与策略

![流程图 04：应用意图识别与路由](assets/flows/04-intent-routing.svg)

[Mermaid 源文件](diagrams/04-intent-routing.mmd)

规则优先处理显式 `/` 命令、@目标、确切枚举和用户确认；固定模式与当前应用授权始终优先。对于明确的普通问答，不额外请求分类模型。AUTO 模式中才允许在已授权集合内路由，应用是否允许跳转、默认目标、允许的工作方式由开发者配置。业务分类（例如客服意图）仍可在显式模式内部运行，但不能借此突破模式限制。未明确选择执行任务时，高风险操作需要清晰确认。模型可建议市场安装，不得自行安装授权。

多意图：简单问题优先主意图；复杂任务拆成子意图（查询订单→分析售后→拟定建议），保持依赖。不要为普通问答创建 DAG。对于用户补充「不是订单，是退款记录」等纠正，重新分类当前轮次并显示必要变更，不篡改历史。

### 5.3 槽位提取、验证及澄清

```json
{
  "intent": "ORDER_QUERY",
  "candidateRoute": {"kind": "WORKFLOW", "key": "order-status"},
  "slots": {"orderId": "ORD-20261208-01"},
  "missingSlots": [],
  "ambiguous": false,
  "confidenceHint": 0.82
}
```

返回必须通过 JSON Schema 和服务端注册表验证：intent key 属于当前意图集；目标属于授权集合；槽位类型、枚举、长度、格式、时间范围正确；模型给出的 confidenceHint 只是未校准建议，不是权限判断或事实概率。用真实标注集校准分类阈值，比较误路由与澄清成本；无法可靠判断时询问一到两个关键问题。敏感操作参数从可信会话/业务状态或用户确认中取得，不凭模型推断授权。金额、账号、删除对象、退款动作需明确核对。

SlotState 保存 sessionId、intentSetVersion、当前值、来源（USER/SESSION/EXTRACTED）、确认状态和更新时间。跨轮收集参数，但用户更换应用/任务时不继承不相关槽位；清空/更改订单号必须更新状态。执行前按当前输入 Schema 再校验。等待用户输入持久化并释放执行线程。

### 5.4 Intent Studio 与评测

资源中心意图库：意图列表、正反例、变量 Schema、路由目标与 fallback、冲突检测、发布版本；内置分类测试面板显示候选、槽位、缺失项、最终路由及拒绝原因。支持导入真实匿名样本、人工纠正、一键加入评测集。Workflow 通过 CLASSIFIER/INTENT_ROUTER 和 PARAMETER_EXTRACTOR 节点复用；Agent 通过同一 IntentService，无需独立分类微服务或训练模型。

评测：macro-F1、逐类别 Precision/Recall、混淆矩阵、未知意图误识别率、槽位 exact match/字段准确率、错误路由率、澄清率、额外延迟、写操作误触发率（越权调用门禁应为零）。评测包含近义/相似意图、未知、纠正、复合任务、含糊问题、中文缩写、prompt injection、权限变化。生产记录 intentSetVersion、routePolicyVersion、候选与最终选择（脱敏）、耗时和用户纠正，不记录隐藏推理。

<a id="section-06"></a>

## 6. 应用、版本及发布

### 6.1 资源模型

Workspace 是资源归属、成员和权限边界。Project 仅作为应用/资源的可选分类，不必让个人用户先创建项目才能聊天。Application 是发布与消费单元；Agent、Workflow、Chatflow 是执行定义，可被多个应用引用或作为子能力。首版一个应用有一个默认入口，可选绑定辅助 Agent/Workflow；不强制组合复杂图。资产可在空间共享，但必须显式授权。

![流程图 05：应用与资产关系](assets/flows/05-application-er.svg)

[Mermaid 源文件](diagrams/05-application-er.mmd)

资产逻辑类型包括 Agent、Workflow、Prompt、Rule、IntentSet、Skill、Plugin、知识库及评测集；实际持久化按领域表管理，不为统一界面而把全部配置塞进一张泛型表。Application 记录名称、简介、封面、分类、输入输出 Schema、支持模式、默认入口、使用权限、发布渠道、默认模型/覆盖策略、欢迎语及推荐问题、当前发布版本。发布版具有唯一 immutable manifest；会话保存应用 ID，Run 保存具体 releaseId。

### 6.2 应用创建路径

1. 选择「创建应用」→ 自然语言创建 / 从模板创建 / 空白 Agent / 空白 Workflow / Chatflow。
2. 自然语言创建调用受限的配置生成模型，输出 AppDraft（Prompt、意图、推荐资产、允许模式、模型能力、候选图或工具）；检查依赖，提示缺失安装/授权。生成结果不是可直接执行的外部指令。
3. 简单配置默认只展示模型、角色目标、知识与工具。高级配置展开规则、Prompt、Intent、Context、Memory、Skill、预算、审批、子 Agent。
4. 在应用内对话/表单调试，固定测试输入并检查输出；一键加入评测集；显示依赖健康。
5. 发布预检与必要评测；确认 release；在 Client 或 API 立即使用。

模板可以安装为新应用或复制到当前空间，外部连接仅引用逻辑 connector key，不含源作者的 credential、内部资源、隐私数据。导入时重新映射资源和授权。

### 6.3 环境与 Release Manifest

开发/测试/生产首先为逻辑环境，分别绑定凭证、变量、知识配置、模型及工具策略；一个后端不等于测试有权写生产。个人空间可简化为草稿/已发布两环境。发布版本保存固定定义及运行策略，动态业务事实允许实时更新。环境切换是授权操作。

```json
{
  "applicationId": "app-ci-expert",
  "entry": {"type": "AGENT", "versionId": "agent-v3"},
  "supportedModes": ["AUTO", "CHAT", "PLAN", "AGENT"],
  "dependencies": {
    "prompt": "prompt-v5",
    "intentSet": "intent-v2",
    "rules": [{"key": "project-java", "versionId": "rule-v3"}],
    "repositoryRevision": "commit-example",
    "skills": ["skill-java-v4"],
    "workflows": ["workflow-report-v2"],
    "plugins": [{"key": "github", "version": "1.0.0", "schemaRevision": "rev7"}],
    "knowledge": [{"key": "kb-engineering", "policy": "LATEST_AUTHORIZED", "retrievalProfileRef": "rp-standard-v3"}]
  },
  "modelPolicyRef": "model-policy-v2",
  "connectionBindings": {"github": "production-github"},
  "evaluationRunRef": "eval-baseline-13",
  "environment": "PRODUCTION"
}
```

发布前验证所有资源版本、Schema、模型能力、连接状态、运行身份、权限和测试结果。回滚只切换后续 Run 的 releaseId；运行中的实例保持已解析定义，但实时检查撤权、禁用及外部 Schema 变化。真实 MCP 服务实现无法被平台版本锁定，记录能力契约并在变化时拒绝不兼容调用。知识版本可选择固定索引或当前授权生效索引，必须记录实际证据版本。Release Manifest 同时固定 retrievalProfile 版本与词表/模型策略引用；索引策略可固定 generation 或使用当前授权生效代，但每次 Run 记录实际使用代、查询模型、向量空间和重排版本。新策略或 Embedding 迁移须执行 RAG 回归，回滚不能复活撤权或已删除资料。

发布渠道：平台 Client、独立 Web App、嵌入 Chat Widget、REST API、Webhook、定时、作为 MCP Server 工具提供应用（受控发布，P1）、SDK（按需求）。应用端输入/输出 Schema、运行身份与授权范围明确；API Key 按应用和动作 scope、过期、限流、撤销。OpenAPI 调用沿用 Run/事件契约。

<a id="section-07"></a>

## 7. 技术架构、模块与技术选型

![图 3：单服务八模块技术架构（规范化 SVG）](assets/architecture.svg)

![图 4：此前生成的技术架构概念图](assets/architecture-concept.png)

图 4 仅用于说明逻辑能力；图例「当前（已实现）」是生成图中的示意标签，**本项目目前为设计阶段，没有对应已实现声明**。物理构件、依赖、入库发布和授权语义以图 3、下方静态流程图及本文契约为准。

![流程图 06：技术组件调用关系](assets/flows/06-architecture-calls.svg)

[Mermaid 源文件](diagrams/06-architecture-calls.mmd)

单 Spring Boot 进程、一个业务服务，前端可同镜像托管静态资源。模块间 Java 调用，不使用内部 Feign；临时隔离执行容器不是常驻业务微服务。异步任务和运行状态有持久化来源，进程内调度不持有等待审批的线程。

### 7.1 Maven 物理模块：8 个后端构件

沿用 V2.1 对模块依赖和开发成本的评估。原 V2.0 的 11 个后端模块不必全部独立：`common + core` 合并；`model + context` 合并（其中 Prompt、Intent、Rules、Memory 仍保持独立包）；`runtime + workflow` 合并（共享运行基础设施，不混淆调度语义）。RAG 独立保留，作为质量与长期演进的重点。一个聚合 POM、8 个后端构件、1 个 Vue 工程、1 个业务服务。

```text
Asterloom/
├── pom.xml                         # 聚合及依赖版本，${revision} = 1.0.0-SNAPSHOT
├── asterloom-common/               # 基础类型、错误、跨模块最小契约
├── asterloom-platform/             # account / workspace / application / release
│   └── ...                         # permission / credential / file / environment
├── asterloom-intelligence/         # model / prompt / inputassistant / intent
│   └── ...                         # context / memory / rules
├── asterloom-knowledge/            # source / parser / ingestion / index
│   └── ...                         # retrieval / evidence / citation / governance
├── asterloom-extension/            # tool / skill / mcp / plugin / marketplace
│   └── ...                         # capability / sandbox
├── asterloom-runtime/              # session / run / react / planning / task
│   └── ...                         # delegation / checkpoint / execution / workflow / chatflow / workspace
├── asterloom-quality/              # evaluation / tracequery / feedback / experience
├── asterloom-server/               # 唯一 Spring Boot 启动、REST、SSE、装配
├── asterloom-ui/                   # Vue 3 + TypeScript + Vue Flow；client / studio
├── deploy/                         # Compose 与环境变量示例
└── docs/                           # 设计、流程图与品牌资源
```

| Maven 模块 | 自己拥有的状态和职责 | 对外边界（拟议接口） |
|---|---|---|
| common | ID、错误、分页及跨域值对象；不放实体 Mapper、通用万能 Service | Principal、ResourceRef、RunContext、EvidenceRef；少量跨域端口 |
| platform | 用户空间、应用、环境、发布、资源授权、凭证、通用文件元数据 | ReleaseResolver、ResourceAccess、CredentialResolver、FilePort |
| intelligence | 模型适配、能力、用量、Prompt/补全/优化、Intent、Context、Memory、规则版本与解析 | ModelGateway、PromptService、RuleResolver、IntentRouter、ContextBuilder |
| knowledge | 知识数据源、文档版本、解析 IR、索引、检索、证据、引用、知识治理 | IngestionService、KnowledgeRetriever、EvidenceResolver、DocumentLocator |
| extension | Capability Registry、Tool 执行、Skill、MCP、市场安装/授权、隔离执行适配 | CapabilityRegistry、CapabilityExecutor、SkillReader、SandboxExecutor |
| runtime | 会话、Run/Step/Job/Event、计划/任务、ReAct、审批、工作流定义与运行、子 Agent、任务工作空间 | RunDispatcher、RunQuery、PlanService、WorkflowCompiler、NodeRegistry |
| quality | 评测数据集/实验、运行追踪查询、反馈与候选经验、回归报告 | EvaluationService、ExperienceService、TraceQuery |
| server | 启动配置、HTTP/SSE、跨域应用服务装配 | 对外 API，不拥有领域持久化 |

**依赖方向（编译依赖）**：下图箭头由使用方指向依赖方。基础域通过 common 的少量端口互通，server 通过 Spring Bean 装配实现。运行时调用知识、模型和扩展的具体实现不要求 Maven 反向依赖。

![流程图 07：Maven 编译依赖](assets/flows/07-module-dependencies.svg)

[Mermaid 源文件](diagrams/07-module-dependencies.mmd)

- ModelGateway 的实现归 intelligence；Knowledge 调用其端口做 Embedding/Rerank 及按需查询改写/拆解，ContextBuilder 调 KnowledgePort / SkillReader，避免 intelligence ↔ knowledge ↔ extension 的构件循环。ContextBuilder 组装证据，但不重写 RAG 算法或自行进行权限判定。
- Workflow 和 Agent 同属 runtime，内部 `workflow`、`agent`、`execution` 包有明确边界。WorkflowCompiler/GraphExecutor 负责图语义，Planner/ReAct 负责动态决策，两者复用 RunCoordinator、StepRecorder、Job、预算和 ToolExecutor；不得把确定性分支变成 LLM 自由判断，也不另造第三个通用 DAG 框架。互相调用走 RunDispatcher，检查父子调用栈和共享预算。
- runtime 拥有 task_workspace 生命周期，platform 拥有上传文件/产物的通用 FileRef 与访问控制，extension 执行沙箱；knowledge 拥有原文版本、解析及证据位置。文件字节存储共享，不重复实现文件管理服务。
- quality 读取 Run/知识/模型的公共查询契约，以真实 Run 进行评测；经验发布走相应域的应用服务，不跨域直接写表。事件和用量在产生方可靠记录，quality 负责查询与聚合，不要求所有日志再复制进一套库。
- `common` 只承载稳定、确实跨域的接口和值对象；模块私有 DTO、DO、Mapper、配置不放 common。不要为了数量拆 `api/domain/application/infrastructure` 子 Maven；在包内分层即可。增加模块必须有独立复用、独立发布或无法合理解决的依赖冲突依据。

相比 11 个模块的旧方案，代价是 intelligence/runtime 构件内部规模更大；以包级访问、架构测试（禁止反向依赖/循环、跨域 Mapper 访问）、独立单测来约束。不是取消模型、上下文或工作流边界。后续有实际独立部署/复用需要再拆，不预先建设微服务。

### 7.2 技术选型

| 领域 | 推荐 | 原因/约束 |
|---|---|---|
| 后端 | JDK 21、Spring Boot 3.5.x、Spring AI 1.1.x 与兼容的 Spring AI Alibaba 1.x | 先通过 BOM spike 确定版本，不混用 Boot 4/AI 2.x API |
| 运行时 | 优先验证 Alibaba Agent Framework/Graph；Spring AI 受控模型调用 | 避免两层自动工具执行；Graph 只有满足恢复、动态工具、审批、图语义才采用 |
| 前端 | Vue3、TypeScript、Vite、Vue Flow、Pinia | Client 和 Studio 共用设计系统、路由、鉴权；Vue Flow 只负责编辑，不负责调度 |
| 编辑器 | 普通输入 textarea/contenteditable 或成熟编辑组件；Studio Monaco/CodeMirror 按需 | 优先中文输入法、变量补全、Diff、撤销，不实现整套 IDE |
| 数据库 | PostgreSQL + pgvector + FTS | 首版减少中间件，模型维度与索引一致；中文检索评测后优化分词 |
| 缓存/队列 | 数据库队列、租约、有界执行器；Redis 可选 | 单服务初始不强制 Redis/MQ；不可只靠缓存恢复 |
| 文件 | 挂载目录，S3/MinIO 可选 | 附件、知识原文、Skill、产物和沙箱工作区分开 |
| 认证 | Sa-Token + 资源级授权 | workspace、应用、文档、连接、工具与实际身份关联 |
| 协议 | REST、SSE、MCP Streamable HTTP，旧 SSE 按需兼容 | MCP SDK 版本与真实协议协商验证；STDIO 仅受控环境 |
| 可观测 | Micrometer、应用 Run trace、可选 OpenTelemetry | 业务可追踪与技术性能指标分离 |
| 部署 | Docker Compose | 一个后端 + PostgreSQL；其他能力按需 profile |

Asterloom 1.0.0 以 PostgreSQL 与 pgvector 作为主库和向量检索。Spring AI 官方已有 PromptTemplate、模型调用、Tool Calling 和结构化输出抽象；具体方法签名以锁定的 1.1 版本文档和编译测试为准，不把 2.x 示例 API 直接当成 1.x 可用实现。

<a id="section-08"></a>

## 8. 统一运行时、计划和多 Agent

### 8.1 统一 Run 与不同执行语义

RunCoordinator 负责统一生命周期；PreparationPipeline 只负责固定准备，不执行模型。Context Pipeline 在每轮模型前按需构建上下文；Advisor/Hook 适配生命周期，避免重复检索或工具循环。Direct、Agent Framework、Workflow Graph 由 EngineRouter 分流，Task/Worker 驱动持久化执行，与 SSE 连接解耦。具体契约见 [统一运行时设计](Unified-Runtime-Design.md)。

Agent 定义是可版本化资产；Run 是一次执行；Session 是多轮会话；Step 是模型/工具/节点/任务调用。Workflow、Agent、Chat、Plan 共用 Run 记录、事件、预算、授权、审批、取消和恢复接口，但调度逻辑不强行合并。Client AUTO 的路由结果保存到实际执行策略与理由。

| 策略 | 适用 | 执行 |
|---|---|---|
| Direct | 普通问答 | 模型回答，可附 RAG 生成前预处理与证据 |
| ReAct | 简单工具任务 | 决策→行动→观察→继续或交付 |
| Lightweight Plan | 中等多步骤 | 稳定 Todo ID、轻量计划、动态更新 |
| Plan-and-Execute | 长任务、依赖、并行 | 持久化 DAG、任务状态、验收和 Replan |
| Graph | Workflow/Chatflow | 固定已发布图，条件/循环/并行确定性调度 |

不将复杂度误认为固定规则；初期显式模式与规则、任务约束优先，AUTO 可由 LLM 建议。升级规划级别不自动扩大权限。预算由 RunContext 服务端生成；每个子 Run 消耗父级共享预算，不复制完整剩余预算给所有子 Agent。

![流程图 08：统一 Run 执行策略](assets/flows/08-run-execution.svg)

[Mermaid 源文件](diagrams/08-run-execution.mmd)

### 8.2 ReAct 执行契约

每轮加载必要 Prompt/Rules、历史摘要、Task、RAG 证据和已激活 Tool Schema；调用模型返回完整 ToolCall 或候选答案。ToolExecutor 校验 JSON、能力版本、身份、模式、风险、资源权限、审批及预算；调用后持久化结果或结果未知，并作为 ToolResult 回传。仅完整参数执行，不执行流式部分 JSON；多工具批次每项有明确结果。只读独立任务可并行，同资源写操作序列化。工具结果是数据不是指令。

模型返回答案不代表完成任务。用验收条件验证实际产物（测试、接口返回、SQL 结果、文件、断言）；复杂语义使用 Judge/人工辅助。预算、重复调用检测、超时、取消和无进展停止。展示行动摘要、工具调用、观察、验证和计划变化，不展示隐藏思维链。Spring AI 或 Graph 只选择一个生产工具循环所有者；应用控制 Tool Calling 时禁用框架自动执行。

### 8.3 独立计划管理

计划是持久化资产与任务定义版本，不只是模型消息中的 Todo 文本。Plan 模式只读调研并保存计划，显式确认后发起 Agent Run。任务执行状态归属于 run/taskKey，不在 immutable PlanVersion 上直接写状态。

```json
{
  "goal": "分析项目 CI 失败并修复",
  "constraints": ["只修复 CI 反馈的问题", "不得合并主分支"],
  "tasks": [
    {"key": "T1", "title": "获取失败日志", "dependsOn": [], "capabilities": ["ci.read"], "acceptance": ["保存失败原因证据"]},
    {"key": "T2", "title": "制定最小修复并修改", "dependsOn": ["T1"], "capabilities": ["workspace.edit"], "acceptance": ["修改符合约束"]},
    {"key": "T3", "title": "编译与测试", "dependsOn": ["T2"], "capabilities": ["sandbox.build"], "acceptance": ["保存测试报告并通过"]},
    {"key": "T4", "title": "创建 PR 并检查 CI", "dependsOn": ["T3"], "capabilities": ["pr.create", "ci.read"], "acceptance": ["PR 已创建", "CI 已验证", "未合并"]}
  ]
}
```

PlanValidator 校验 Schema、稳定 key、依赖、环、可用能力、约束及验收条件。缺少工具明确阻塞或建议安装。TaskScheduler 调度 READY，受共享预算、锁及并发控制；并行只读或互不冲突任务。Replan 生成新版本，保留已验收证据，受影响任务重新校验，未执行的任务可取消。用户修改或拒绝动作后有限重规划；不可恢复错误停止。重规划次数建议初始 3，实际根据业务成本调优；不把每次模型失败都无条件重试。

### 8.4 多 Agent 与委派

首版 Supervisor-Worker：主 Agent 根据目标委派已发布子 Agent 或受控临时实例（由模板派生，不能自行扩权）。子 Agent 独立 Context/Prompt/Model/Skill/Tools，输入任务描述、限定资源、验收和预算；返回结构化结果、ArtifactRef、EvidenceRef。子 Run 继承更窄权限，父取消传播，审批由统一 coordinator 管理；避免多个 Agent 同时修改同一工作区。禁止任意自递归和自由群体互联，调用深度、并发、成本及最大子任务数有界。对独立工作空间可使用 Git worktree 或隔离目录，汇总差异前核对冲突。

<a id="section-09"></a>

## 9. 模型、上下文、记忆和规则

### 9.1 Model Gateway

管理 provider、endpoint、credentialRef、协议、模型标识、能力及参数：Chat/Reasoning、Tools、Structured Output、Vision、Embedding、Rerank。首批实际支持 OpenAI 兼容协议、至少一个国内提供商及本地服务（真实兼容组合以 S0 测试为准），不假设所有 OpenAI-compatible 行为完全一致。provider-specific 选项用明确适配，不把所有参数转为无类型 Map。模型连接测试、能力验证、超时、限流、路由、Token 用量与可维护价格版本。任务按模型能力选择，输入补全用快模型，复杂计划用强模型，评测模型可独立配置；降级时明确能力差异，不静默移除工具/Schema 约束。

### 9.2 Context Engine

| 上下文层 | 所有者/用途 | 生命周期 |
|---|---|---|
| Policy 与 Rules | 平台与应用、项目规则 | 每轮固定装配；真实权限由服务端实施 |
| Prompt | 应用/节点版本、角色消息 | Run 固定版本 |
| Plan/Task | 当前目标、依赖、验收、审批 | 持久化状态，不只存在摘要 |
| Session | 最近消息和完整工具请求/响应 | 滑动窗口、旧轮摘要 |
| Memory | 用户偏好与项目事实 | 相关性检索、有效期和权限 |
| RAG | 授权事实证据 | 按需检索、版本与引用 |
| Skill | 按需激活说明和资源 | 固定版本，脚本受控执行 |
| Tool Schema / Result | 动态能力、当前观察 | 完整调用配对，结果过长转文件引用 |
| Artifact | 任务文件和外部结果 | 引用、按需读取、生命周期独立 |

TokenBudget=模型可用窗口-输出预留-协议与工具定义开销。先保留必要约束、用户目标与当前任务，再分配历史、记忆、知识及技能预算；去重、裁剪工具预览、压缩旧消息并保留原始引用。压缩改变发送视图，不删除审批、计划和执行证据；关键工具请求/结果不可拆散。模型 tokenizer 不可用时保守估算，用真实用量纠偏；无法满足窗口时提示用户缩小范围或切换兼容模型。

Context Inspector 显示各来源、Token、版本、实际裁剪与摘要原因、已激活能力、未纳入原因。用户可在调试模式调整上下文优先级后重放，凭证/私有系统指令不可泄露。Agent 与 Workflow 使用同一 ContextBuilder，但根据模式选择所需层，不把所有资源全部塞进每次请求。RAG 证据先经 §10.4 的查询预处理、召回与组装；ContextBuilder 消费 EvidencePack，按实际剩余窗口裁剪后重新核对必需子问题覆盖，并记录最终发送的 evidence IDs。不会因已存在证据包而重复全量检索。

### 9.3 Memory 与 Rules 的边界

Session memory 保存消息；Working memory 保存任务临时状态；Long-term memory 保存确认后的用户偏好、项目事实和适用范围，含 scope/type/value/source/confidence/validUntil/status，支持查看、更正、删除、关闭。候选记忆不自动成为企业权威知识，不存放明文密码，删除后不再召回，历史记录按授权与保留政策处理。Rules 是行为约束，Prompt 是角色/任务指令，Skill 是按需加载的方法，RAG 是事实证据，Workflow 是流程，MCP 是实时能力。Rule 不等于安全策略；任何文本规则都不能授权工具执行、外传文件或访问未授权知识。

### 9.4 Rules Engine：兼容项目规范文件

将规则作为 intelligence 内的独立业务域，不再增加 Maven 模块。官方 AGENTS.md 约定根目录及子目录规则；Claude Code 使用 CLAUDE.md；Cursor 提供 `.cursor/rules/` 项目规则。参考这些格式与作用域，但本平台拥有明确的统一优先级，不声称与每个客户端内部细节完全一致。

| 来源/格式 | 支持范围 | 默认解释 |
|---|---|---|
| Studio Rules | 平台、空间、项目、应用、个人、目录/文件匹配 | 结构化管理、版本与发布；管理员强制规则和普通建议区分 |
| `AGENTS.md` | 标准 Markdown，仓库根及目标目录的祖先链 | 项目构建、测试、代码风格及目录内约束 |
| `AGENT.md` | 用户指定兼容别名 | 同目录优先标准 `AGENTS.md`；同时存在时提示审查，不默认拼两份 |
| `CLAUDE.md`、`.claude/CLAUDE.md`、`.claude/rules/*.md` | Claude 项目指令导入；支持基础路径作用域与受控本地引用 | 转为平台规则资产；不同格式冲突显式展示 |
| `CLOUD.md`（兼容 `cloud.md`） | 平台自定义可配置规则文件名 | **不是已确认的行业标准**；可用于部署、环境和资源约定，由空间管理员配置用途；不隐含云权限 |
| `.cursor/rules/*.mdc` | Markdown + 受支持 frontmatter（description、globs、alwaysApply） | 转换为 ALWAYS、PATH_MATCH 或 RELEVANCE；未知字段告警并保留原文供确认 |
| `.cursorrules`、普通 `.md` | 显式导入兼容 | 历史文件/用户自定义，不递归扫描用户机器任意位置 |

规则导入来源：Studio 编辑/上传、授权 Git 仓库和指定 commit、运行工作区中的受信任版本文件。默认不会因 RAG 检索、网页内容或用户附件的文件名恰好叫 AGENTS.md 就把它提升为指令。个人规则、会话指令只在适用作用域生效。针对多仓库项目按 repositoryId + revision + normalizedPath 匹配，严禁把 A 仓库规则泄漏至 B 仓库。首版规则文件仅支持受控相对路径引用，拒绝目录逃逸、符号链接逃逸、循环引用、远程自动 include；不支持的 Claude/Cursor 专有语法显示「部分兼容」并可手工映射。

建议元数据（平台自己的规则资产 schema，不要求 AGENTS.md 本身含 YAML）：

```json
{
  "ruleId": "rule-peach-java",
  "version": 3,
  "scope": "PROJECT",
  "repositoryId": "repo-1",
  "source": {"path": "services/auth/AGENTS.md", "revision": "commit-example"},
  "activation": "PATH_MATCH",
  "globs": ["services/auth/**/*.java"],
  "modes": ["PLAN", "AGENT"],
  "enforcement": "GUIDANCE",
  "priority": 10,
  "contentDigest": "sha256:example"
}
```

**规则装配顺序**（平台建议约定）：

1. 服务端权限/模式/安全策略永远在程序层判定，不参与普通规则覆盖。平台与空间已授权发布的强制业务约束不能被下级规则或用户指令解除；能程序化检查的约束映射到 Schema、工具策略、Verifier/测试，不依赖 LLM 逐字遵守。
2. 当前应用发布绑定的强制规则与已确认任务约束装入上下文。普通建议采用更具体的作用域优先：显式当前任务约束 > 目标文件最近目录规则 > 项目规则 > 应用默认建议 > 空间/个人默认建议。同一作用域按显式 priority；同级矛盾且无法确定则提示冲突，不让模型任意猜测。文件命名别名的决策先于内容融合。
3. ALWAYS 固定加入；PATH_MATCH 随读/写的目标路径选择；RELEVANCE 由目录描述/任务匹配后按需加载；MANUAL 由用户显式引用。按需加载不能使强制生效规则消失。执行涉及多个路径时按任务/工具调用重新解析，不把互斥的目录规范无条件全局合并。
4. 使用 ruleVersion/source revision/hash 去重并生成 RuleSnapshot；每轮 ContextBuilder 重新读取有效规则引用，不能因历史 Compact 丢失。ReleaseManifest 固定平台规则版本或 Git commit；动态工作区规则首次发现先预览/确认信任，运行中修改规则文件不自动解除约束。规则变化影响已批准任务时重新评审/验证。撤权即时执行，不受快照锁定豁免。

![流程图 09：规则加载与冲突处理](assets/flows/09-rule-resolution.svg)

[Mermaid 源文件](diagrams/09-rule-resolution.mmd)

**实际例子**：研发专家绑定项目根 `AGENTS.md`（日志英文、注释中文），访问 `auth/AGENTS.md`（特殊认证测试命令），再读取当前环境 `CLOUD.md`（禁止使用生产凭证）。Context Inspector 显示加载的文件、commit、scope、命中路径、Token、覆盖或冲突原因。Agent 使用规则决定生成方式，ToolExecutor 独立拒绝未授权操作；编译/静态检查验证可自动化规则。Rule 过长时按章节引用并提示；必须完整保留的约束无法放入窗口则阻止执行/提示拆分，不静默裁剪。

Studio 规则中心：导入预览、Markdown 编辑、作用域选择、启用/停用、目录树、版本 Diff、冲突检测、命中测试（输入项目/路径/模式/任务）、应用依赖、发布/回滚。Client 右侧 Context Drawer 可查看当前规则和原因，仅有权限的用户可查看正文；用户添加临时要求时不会直接修改共享规则。规则从候选经验生成后亦需确认与回归评测。此处解析与优先级属于本项目的设计契约，需要通过多仓库、多目录和压缩后重装的测试确认。

<a id="section-10"></a>

## 10. 企业级 RAG：证据优先的双 Pipeline

RAG 是平台的关键业务能力，不是附属的向量数据库查询工具。1.0.0 的知识引擎提高实际知识覆盖、证据召回率和回答准确率，而不无条件堆叠算法。设计目标是：回答事实时有可核验原文；查询文件时能找到文件本身；复杂任务可以获得完整的必要证据；用户有权访问才允许预览、下载和引用；知识更新后可可靠追溯历史版本。检索和生成分离，Client、Agent、Workflow、OpenAPI 和评测使用同一检索契约。需要实时数据或精确统计时由 Agent 调用 MCP/SQL，不将所有实时业务数据向量化。初版优先实现可维护的双 Pipeline，而非另建通用 DAG/ETL 平台。

![图 5：RAG 证据召回与文件引用（规范化 SVG）](assets/rag-evidence.svg)

![图 6：此前生成的 RAG 证据链路概念图](assets/rag-evidence-concept.png)

图 6 是早期交互概念，不是 1.0.0 的 API 事实：其中 Rules Filter 指**业务范围规则**，不等于指令文件能授权知识；ACL 在召回前执行并在结果交付时再检查。文件 URL 由服务端授权签发或通过预览接口访问，不由模型编造。图中模型名、分数、文件及版本为示例。以下契约和图 5 优先于概念图。

### 10.1 业务能力与检索任务类型

| 业务任务 | 用户例子 | 返回对象 | 必需技术 |
|---|---|---|---|
| 找事实 | 网关权限缓存失效策略是什么？ | Evidence 列表、带引用答案 | 精确标识符 + 混合召回 + Rerank |
| 找文件 | 找到最新正式的权限设计文档并给我下载 | DocumentHit/FileRef | 文件名/目录/标题/摘要/元数据检索、有效版本 |
| 阅读指定文件 | 总结我上传的 PDF 的主要内容 | 文件范围内的章节/证据、摘要 | 显式 DocumentRef，章节遍历；长文按范围分批 |
| 对比多份文件 | 比较 V1 与 V2 的租户隔离方案 | 两个版本证据、差异表 | 文档/版本范围、子查询、证据覆盖 |
| 解析表格与图片 | 合同的退款条件和金额表分别是什么？ | 单元格/表格原文、页码/区域 | 结构化文档 IR 与定位 |
| 业务实时分析 | 当前 Nacos 配置与部署文档是否一致？ | 文档证据 + MCP 实时查询结果 | Agent 分解，保留来源与查询时间 |
| 无答案/有冲突 | 两份制度互相矛盾，现行规定是什么？ | 冲突证据、适用范围、缺失说明 | 生效时间、权威来源、版本、有限补查 |

检索模式 `EVIDENCE`、`DOCUMENT`、`MIXED`；是否生成答案由上层 `ask` 决定。用户明确要求找文件时优先文件检索而不是把文件内容生成一段答案。文档级相关并不等于事实证据充分；只命中文档名称时可给文件卡，不能虚构段落引用。全库总结、统计和穷举任务不能用 TopK 代替全量分析，应按明确范围分页/聚合或提示覆盖边界。

### 10.2 知识入库 Ingestion Pipeline

![流程图 10：知识入库主干](assets/flows/10-ingestion-pipeline.svg)

[Mermaid 源文件](diagrams/10-ingestion-pipeline.mmd)

固定主干：Source → Parse → Clean → Chunk → Enrich → Embed/Index → Publish。通过知识库的 IngestionProfile 控制解析器、切片、增强、模型与索引版本。用普通 Java pipeline/stage 接口和有限配置实现，顺序和必要阶段由系统约束；不让用户自由连线跳过权限、原文保存或发布校验。入库任务使用统一 execution_job 的 KNOWLEDGE 类型，进度可查、可取消、失败可重试；使用独立的入库并发配额，并与 Chat/Agent 共享供应商全局限额。

| 阶段 | 输入/输出 | 重点设计与失败行为 |
|---|---|---|
| Source | SourceDocumentRef → RawDocument | 文件、URL、Git/Wiki/对象存储连接器；外部唯一 ID、revision、etag/hash、cursor、ACL、内容类型；抓取失败不改当前生效版本 |
| Parse | RawDocument → DocumentIR | 保留文档结构、页码/章节、表格、代码、图片及原始位置；解析成功不等于内容完整；空文档/乱码/不支持格式明确标记 |
| Clean | IR → Normalized IR | 去重复页眉页脚/网页导航、规范空白、合并断行；保留原文和可定位映射，不无条件删除短片段/免责声明 |
| Dedup | 版本内容与 Chunk hash | 文件 SHA-256 精确去重、内容 hash 复用；近似重复候选仅建议归并，不自动删不同合同、不同权限的副本 |
| Chunk | IR → Chunk + SourceSpan | 优先章节、段落、表格、代码边界，按实际 tokenizer 控制预算；短片段合并，超长表格保留表头与行范围，保留相邻关系 |
| Enrich | Chunk → retrievalText / metadata | 文档标题/章节路径作为确定性上下文；可选摘要/问题/标签/实体/图像描述；派生文本独立，不能替代引用原文 |
| Embed | retrievalText → vector | 批量化；按模型限流、重试及维度验证；缓存键为增强输入哈希+模型标识/修订+预处理版本；未经授权不共享可读正文 |
| Index | Chunk + Doc metadata → generation | Chunk 稠密向量与关键词索引、文档级标题/摘要/路径/名称索引；按模型维度与向量空间隔离 |
| Publish | 已验证 generation → active pointer | 所有必需片段完成、位置可追溯、权限正确才发布。失败留旧版本、只重试失败步骤；删除/撤权立即阻断，不等清理 |

阶段产物有稳定引用和内容摘要；解析、切片或模型变更按受影响阶段重新执行。首版文件来源至少支持 TXT、Markdown、普通 PDF、DOCX、XLSX、HTML/URL；PDF 扫描件、复杂双栏/图片表格可选 OCR/版面解析适配，准确性按格式样本验证，无法定位时诚实降级。Java Tika/PDFBox/POI 为候选，复杂解析器可通过受控临时进程接入，不为 OCR 另建常驻业务微服务。原始文件不可变保存，解析 IR、检索文本、索引分别管理；用户可手工修正解析结果并生成新加工版本。

**同步与更新**：连接器的 `sync(cursor)` 返回 INSERT/UPDATE/DELETE/METADATA_CHANGED/ACL_CHANGED/UNCHANGED；外部文档稳定标识为 `(workspace, source, externalId)`。删除显式 tombstone；全量对账仅在完整扫描成功后判定缺失，避免临时分页失败当作删除。仅影响过滤或访问控制的元数据/权限变化不必重新向量化；若标题、版本、章节等字段改变了实际检索文本，则按实际输入哈希判断向量能否复用，并重建受影响的索引表示。撤权应立即更新本地授权判定并失效缓存；源端 ACL 同步存在延迟，敏感源需配置同步时效上限或实时授权核对，超期禁用该源。原文内容变化时增量复用未变且增强输入一致的 Chunk 向量。新版本发布使用短事务 CAS 切换 active generation；对外向量存储若无事务，先写并校验新代，再由关系库发布指针，检索按有效 generation 过滤；清理旧代前保留历史引用或明确保留期限。不在事务内等待模型或远程下载。

状态区分：文档业务状态 DRAFT/PUBLISHED/DEPRECATED/ARCHIVED/DELETED；任务 QUEUED/PROCESSING/SUCCEEDED/PARTIAL_FAILED/FAILED/CANCELLED；索引 BUILDING/READY/ACTIVE/RETIRED。默认部分失败不发布新索引，用户可看到失败片段、重试和旧版本仍可用状态；若产品另有明确部分发布策略，必须标明覆盖率且不可伪称全部完成。文档版本、解析版本、索引代、检索策略独立，不因改 TopK 重建原文。

#### 10.2.1 多渠道入库：按知识时效和使用方式选择采集模式

「多渠道」首先指知识如何进入系统，其次才是同一份知识如何通过不同索引被召回。两者不要混用。一个数据源可以归属某个知识库，也可以由多个知识库以授权引用方式共享原文；不重复复制文件来实现权限隔离。优先用真实业务覆盖率决定是否增加来源适配器。

| 数据渠道 | 采集与变更识别 | 入库及召回策略 | 首个完整版本实施顺序 |
|---|---|---|---|
| 文件上传、批量 ZIP、授权目录 | 上传 ID、相对路径、内容哈希；目录扫描结束后对账 | Office/PDF/Markdown/文本/表格按结构解析，文件索引与证据索引 | S2 基础；目录批量导入在基础通过后 |
| 网页 URL、站点范围 | canonical URL、ETag/Last-Modified（有则使用）、正文哈希、定时同步 | 正文抽取，保留标题、快照、链接；站点分页按限定域名及深度采集 | S2 URL，站点范围与调度增量按需要 |
| Git 仓库（GitHub/GitLab） | 仓库 ID、分支、commit、路径；增量 diff 检测修改/删除/重命名 | 文档与代码分开解析；索引符号、路径、版本和代码行号；正式发布分支优先 | S2 后续增量，作为研发试点的首个外部连接器 |
| 企业 Wiki/网盘/对象存储 | 外部对象 ID、版本/游标、分页、ACL；Webhook 可作为同步提示 | 保留原文/附件及目录关系、业务元数据，继承源权限 | 复用同一同步端口，按实际客户优先接入一种；不强制全部实现 |
| 数据库业务视图、CSV、工单及 API 快照 | 主键、更新时间、水位+稳定排序键、删除事件或完整对账 | 稳定的 FAQ、产品目录、已解决工单、业务字典按记录或业务实体入库；保留字段和来源记录 ID | 有明确语料后在 S2/S5 扩展；CDC 非首版前提 |
| 外部知识库（Dify 等） | 配置检索 endpoint、身份、外部版本/时效能力 | 联邦检索：返回授权证据及来源契约，不默认二次向量化 | S2 后续适配验证；不能核实来源时只标记外部观察 |
| MCP/API/SQL 实时来源 | 查询时授权读取，记录时间、请求参数摘要和响应哈希 | 订单状态、运行指标、Nacos、CI 等由 Runtime 调用，返回 LiveEvidence/ArtifactRef，不进入静态向量库 | 复用原有 Tool/MCP 能力，不额外建设实时数据仓库 |

同一来源可采用 `MANUAL`、`SCHEDULED`、`WEBHOOK_HINT` 或 `ON_DEMAND`。定时/Webhook 仅触发已有同步任务，事件不直接覆盖索引；不把 HTTP 200 等同于完整同步。同步先获取源端稳定版本和权限，再写入原文快照、IR、索引代；成功处理本页后推进游标，重试通过外部 ID+revision 幂等。时间戳增量以 `(updatedAt, externalId)` 为水位，在有延迟/时钟偏差的来源采用重叠窗口再去重；删除依赖明确 tombstone 或成功全量对账。权限变更立即在本地停用相应证据，无法确认外部权限有效时限制该源。连接器凭证使用现有 `CredentialResolver`，不存入检索文本。对于外部知识库或 MCP 缺少可靠版本/文档位置时，明确标记来源能力和证据等级；只有可以验证的原文才能生成精确文件引用。

入库策略（拟议）：`SourceConfig` 描述来源、限定范围、同步方式、解析策略和归属，`SyncPage` 返回变更清单、nextCursor、是否完成完整扫描及错误摘要；单条变更状态与同步任务状态分离。连接器只负责获取数据和变更，不直接写向量库。临时附件默认独立作用域，用户确认后才可进入共享知识库。源端权限不因内容哈希相同而合并。

#### 10.2.2 提升入库知识的可检索性（Index-time Retrieval Optimization）

召回率低往往不是向量模型太差，而是知识在入库时丢失关键语义。1.0.0 在现有 IR、Chunk、Enrich 和 Index 阶段中增加以下策略；不额外增加 Pipeline 或 Maven 模块。

| 策略 | 实际业务问题 | 实施方法与默认决策 |
|---|---|---|
| 文档质量门禁 | 双栏 PDF 顺序错乱、扫描件为空、表格列错位 | 检查解析页/块覆盖、空块、乱码、行列/表头完整性；提供解析预览与错误页；有质量问题时不静默发布为空索引 |
| 结构感知切片 | 条件、例外、标题、配置项与正文分离 | 优先标题/段落/句子、列表、表格、方法/代码块；常规文本试用 300–600 tokens、10% 左右重叠，按真实 tokenizer 和样本调整；不是固定通用最佳值 |
| Parent-Child / Window | 小块命中准确但缺少完整条款，大块召回不精确 | 子块索引用于定位，父章节/相邻块原文用于组装；父块可先复用 IR 章节，不再重复向量化；在权限/版本一致且预算允许时扩展 |
| Contextual Retrieval | 单块「失败后重试 3 次」不知适用对象 | 首选文档标题、章节路径、产品/版本、表头等确定性前缀；可选由快模型补充简短片段语境。生成内容只作检索特征，引用使用原文 |
| 领域标签与词表 | 企业缩写、产品别名、内部术语 | 人工维护业务术语/别名、版本和歧义范围；文档提取候选标签及实体，人工或受控策略确认；显式型号、版本和错误码不被改写替换 |
| FAQ / 假设问题索引 | 文档使用陈述句，用户用口语问句 | 标准 FAQ 优先；可选择从重点文档的关键片段生成 1–3 个候选问题或简短摘要，挂接原文 span，建立辅助检索字段；模型生成答案不作为权威事实 |
| 文档、章节、证据多粒度 | 搜文件与搜事实使用同一 Chunk 产生错误 | 文件名、路径、标题、摘要、版本为文档索引；章节路径为结构关联，证据为段落/表格等 Chunk；按用途索引，不需要构建完整递归摘要树 |
| 中英文词法增强 | Spring 类名、表名、中文组合词和中英混合难以命中 | 对全文检索文本进行中文分词，保留原始词及 `PEACH_ROLE_FIELD_AUTH`、`spring.datasource.url` 等完整标识符；精确字段与分词字段分开，必要时 pg_trgm/可用分词扩展经验证后启用 |
| 多表示索引（按需） | 同一 Chunk 的术语、摘要和正文召回差异大 | 默认一个上下文增强向量+全文索引+精确字段；对高价值且评测有收益的语料才增加问题/摘要向量，绑定同一 chunk/source span，控制存储和重复计分 |

不同文档类型使用不同切片与增强 profile。合同/制度优先保留条款与例外；研发文档优先保留标题、配置及代码；表格按带列头的完整行组；FAQ 不跨问答拆分。对短错误码、配置项、数值、单元格不设无条件丢弃阈值。表格/图片无法可靠识别时应提示而非补写数据。大文档按章节生成检索表示，不能以 LLM 摘要替换完整原文。

示例（设计样例，不是实际文档）：原文块 `失败后最多重试 3 次。` 来自《构建规范》v2 的「Jenkins / Maven 构建」章节。可索引文本为 `构建规范 v2 | Jenkins > Maven 构建 | 失败后最多重试 3 次。`，辅助问题为「Maven 构建失败最多重试多少次？」。二者命中后都解析到同一个原文 span；不能把补充的问题或标题拼接文本作为逐字引文。若文档标题、表头、上文或增强模型变化，即使原文块不变也须重新计算实际检索输入哈希；只有模型空间和增强输入相同才可复用向量。

入库预处理可在不调用 LLM 时完成主链路（解析、清洗、标题增强、词法索引、切片、确定性元数据）。Embedding 仍需要对应向量模型；摘要、实体、生成问题、语义切片为可选模型阶段。有质量/时延/费用收益才开启，失败则保留确定性表示并记录 `enrichmentDegraded`；必需解析、原文映射、Embedding 或权限失败时不可发布不完整索引。配置和模型指纹写入索引代，用户可按阶段重建，不重新下载无变化原文。

#### 10.2.3 索引布局与增量发布

![流程图 11：多渠道入库与索引发布](assets/flows/11-rag-index-publication.svg)

[Mermaid 源文件](diagrams/11-rag-index-publication.mmd)

同一代包含向量、词法、文件和可选辅助表示；发布屏障必须确认该 profile 要求的全部索引已写入且可查询，不能先切换向量再异步发布全文索引。若某辅助索引被配置为可选，可在清楚记录缺失通道的前提下发布主索引；不能用此机制掩盖必需索引失败。索引代至少记录 `ingestionProfileVersion`、`parseRevision`、`chunkStrategyRevision`、`embeddingSpaceId`、`lexicalAnalyzerRevision`、`enrichmentRevision` 与覆盖率。`embeddingSpaceId` 由供应商/模型及真实修订/向量维度/归一化约定等生成，未知供应商模型更新须通过评测和显式重建策略处理。

PostgreSQL 默认使用 pgvector、FTS（tsvector/GIN 及其相关度排序）和关系字段/B-tree 精确检索；**PostgreSQL 内置 FTS 的 `ts_rank`/`ts_rank_cd` 不是 BM25**。若真实中文语料显示分词、词法排序或吞吐不足，可接入可用的 BM25 实现或外部全文引擎，仍复用同一召回契约。小规模或严格过滤后的候选可做精确向量搜索；较大规模再使用 ANN。先以精确向量结果作为 ANN 召回基线，测量 HNSW/IVFFlat 参数及过滤影响；pgvector 0.8.0 起提供 iterative scan，实际使用以 S0 锁定版本为准。先增加扫描范围/迭代扫描或在授权范围内精确检索，仍不足再评估分区/专用存储；绝不放宽 ACL。

### 10.3 统一文档 IR 和多粒度索引

核心关系：FileObject（不可变原始字节）→ DocumentVersion（业务来源和版本）→ DocumentIR（解析块及原文位置）→ Chunk（用于召回的文本和映射）→ IndexGeneration（派生索引）→ Evidence（一次检索的原文证据）→ Citation（某个回答结论与证据的关联）。可先将 IR JSON 持久化在文件存储，常用 block/locator 元数据存 JSONB；无需为每个段落和图片创建独立关系表。文档索引保存文件名、标题、相对路径、版本、摘要、标签、文档类型；章节摘要可作为后续增强，不必另建三层向量树。Chunk 检索命中后根据同版章节/相邻索引扩展必要前后文，不能跨 ACL 或有效版本。

索引代与模型空间：普通增量更新只切换受影响 DocumentVersion 的有效索引代，知识库保留当前检索配置/模型空间及文档代映射；每次检索在 Trace 中保存实际读取的 profile revision、模型及文档代。Embedding 模型或向量维度迁移时，先在新模型空间建立该知识库所需的完整索引并通过覆盖率检查，再切换知识库生效配置指针，禁止混用新旧向量。历史文件/证据访问仍执行当前 ACL 和保留策略；撤权不依赖索引代切换。

| 文件类型 | 定位方式 | 预览交互 | 不可靠时 |
|---|---|---|---|
| PDF | pageIndex（内部 0-based）、pageLabel、bbox（有可靠版面时）、blockId | PDF Viewer 跳页并高亮原文区域/文本 | 只显示可靠页码或章节，不猜测 bbox |
| DOCX | headingPath、paragraphIndex、blockId、原文字符范围 | 安全转换 HTML 或文档预览，定位段落 | 不把 Word 动态分页伪称固定页码 |
| XLSX | sheetName、cellRange（如 B3:D7）、表头与行范围 | 表格预览定位单元格 | 公式结果区分缓存值与计算值；不让 LLM 估算统计 |
| Markdown/TXT | headingPath、lineStart/End、character span | 文本预览高亮行或原文字符 | 保留原始换行和编码映射 |
| 代码 | repositoryId、commit、relativePath、line range、symbol（若解析获得） | 只读源码预览或授权仓库定位 | 不保证静态分析覆盖所有动态调用 |
| HTML/网页 | canonical URL、snapshot revision、DOM/heading anchor | 快照内容+原始来源链接 | 页面变化后仍引用快照，实时来源标明查询时间 |
| 图片/OCR | page/image ID、bbox、OCR 文本、置信度 | 原图与识别文字并排 | 低质量识别标记待复核，不造精确位置 |

位置契约统一 `locator.kind` 加类型专属字段；偏移定义明确（规范化 IR 原文文本 UTF-16 code unit，起含尾不含），必须同时关联原始文件校验和及解析版本。只有在可精确恢复的位置类型才显示高亮；清洗/派生摘要不允许反推假页码。表格 Chunk 保留表名、列名、行名、单元格值的关系；全文中的重复片段可以共用向量，但各 DocumentVersion 和访问权限保持独立。

### 10.4 检索 Retrieval Pipeline：从查询到证据

![流程图 12：检索主干及证据输出](assets/flows/12-retrieval-pipeline.svg)

[Mermaid 源文件](diagrams/12-retrieval-pipeline.mmd)

1. Request：原始 query、可选 conversation 摘要、用户显式 `@file`/知识范围、检索模式及 profile、目标版本/环境/有效时间。Principal 和资源授权由服务端注入，不由用户/模型构造。优先保留原始问题中的术语、类名、错误码、产品编号；指代消解、多查询、查询改写仅在需要时启动，不能丢失关键标识符。
2. Route：精确文件搜索直接执行；知识问答按知识库描述/业务域与文档索引选择范围；显式范围是硬约束，语义路由只是候选排序。问题拆解生成子查询并记录 parentQuestion/subQuestionId；Self-Query 仅提取 schema 允许的元数据字段和比较操作，不允许生成 SQL 片段或覆盖 ACL。查询“现行”用生效区间，查询“何时发布”用发布日期，查询历史则明确版本和 asOf。规则对业务过滤的约束与用户/空间真实 ACL 分开处理。
3. Pre-filter：当前 workspace、资源/文档 ACL、可见性、业务范围、有效版本、状态、生效日期先作为候选条件；同一知识库不同身份的 cache key 必须含授权修订与索引修订。外部向量库不能表达完整权限时，不得将未授权候选内容发送给模型或 Reranker；先按授权候选 ID/分区过滤或拒绝不安全的检索路径。ANN filter 导致召回下降时按测量选择 overfetch/迭代扫描/精确搜索，而不是移除权限条件。
4. Recall：Dense 语义、Lexical 中文及英文关键词、Exact 标识符/文件名/路径、FAQ 问答对、Document title/summary；原始 query 与必要改写可并行。pgvector + PostgreSQL FTS 为默认，中文先验证实际分词及完整专业标识符匹配，必要时应用层分词/独立字段；不声称 PostgreSQL 默认 simple 配置能解决中文全部场景。纯文档/关键词查找可不调用 Embedding。
5. Fusion：每路候选保留通道、原分数、排名、来源；按稳定 evidence candidate ID 去重，用 RRF 等排名融合。例如 RRF 为 `sum(weight_i/(k+rank_i))`，k=60 仅为初值，不能将 0.5 的向量相似度阈值用于 RRF。不同知识库的原始相似度、BM25、Rerank 分数不能直接混排。FAQ 命中只代表候选优势，仍需来源、适用版本和证据；多个 FAQ 不依赖遍历顺序覆盖。文件级召回保留 DocumentHit 与其相关 Chunk，不把文档总分直接当作事实正确性。
6. Rerank：召回候选池初值每路 30–50（按规模和成本评测），融合去重后取 20–40 重排，最终证据 5–10 为调优初值，不在重排前先截断为最终 TopK。无重排模型时使用融合排序并记录 degradation，不伪造分数；对于精确文件名/表名可直接提高 exact 排序。各子问题保留最低必要候选覆盖，避免一个子问题占满 TopK。
7. Evidence Assembly：从真实 source span 恢复原文，不直接使用生成的摘要作为证据。命中内容、必要相邻块、表头、例外条款合并去重；按子问题覆盖、相关性、来源质量、有效版本、Token 预算选取，记录截断原因。对同一文件合并重叠 span，同时保留独立 source locator。获取正文、相邻块、预览、下载和最终返回均检查当前授权。
8. Coverage：评估是否具备回答各子问题的足够证据；低成本规则（空结果、缺少必需字段/版本/子问题）优先，复杂/高风险场景可用结构化模型判断；模型分数不是事实担保。支持 `SUFFICIENT`、`PARTIAL`、`NONE`、`CONFLICT`、`NOT_ASSESSED`（执行错误由独立 retrievalStatus 表达）；部分有证据则明确回答已支持部分与缺失部分，冲突说明两份来源及适用范围。Deep 模式可有限补查（默认 1 轮作为试验初值），停止条件是证据覆盖达标、预算耗尽或无新增证据，而不是无限循环。

默认 Fast / Standard / Deep 三个可解释 profile。Fast 精确查询/FAQ；Standard 混合+按需重排；Deep 的只读检索子问题由 KnowledgeRetriever 内部管理；需要实时工具的业务任务才由统一 Agent Runtime 规划并调用同一 `search` 和授权工具。无需另建 Agentic RAG 执行引擎。用户/应用可调整 profile，实际使用策略、候选数量、阈值和模型版本纳入 Trace。全文检索质量不满足指标才考虑 Elasticsearch/OpenSearch；专用向量库、Graph RAG、视觉向量、RAPTOR 或 HyDE 在真实业务评测证明必要后扩展，不强行首版增加中间件。

#### 10.4.1 Answer LLM 调用前的预处理：保留原问题，生成可执行检索计划

本节的「生成前」指最终回答模型或 Agent 下一步决策模型收到证据之前，不是禁止整个 RAG 流程调用模型。Embedding、Reranker、可选小模型 Query Planner 均可在此阶段运行；常规精确查询和简单问题走确定性快速路径，不调用额外 Chat LLM。输入补全/Prompt 优化属于用户编辑交互，只有已提交输入才能触发 RAG；不能把未确认草稿作为检索或写入知识的依据。

RAG 的 `QueryPreprocessor` 负责检索语义而不是重新定义用户目标。应用 Intent Engine 仍决定已授权应用和运行模式；RAG 内的 `retrievalIntent` 仅决定查文件、查事实、比较、总结、关系分析或需要实时数据等证据任务，不改变 Chat/Plan/Agent 的权限。ContextBuilder 提供最小必要会话摘要、当前已确认参数和授权引用，避免把完整聊天日志或 Rules 当作检索词。

| 处理步骤 | 生产常见策略 | 执行边界 |
|---|---|---|
| 规范化与关键实体保护 | Unicode/空白规范化、大小写字段按类型处理、中文词法、实体/标识符识别 | 保留 rawQuery；错误码、文件路径、表名、金额、日期、否定词、版本不可在改写时丢失；代码及路径区分大小写 |
| 指代消解（Standalone Question） | 从已确认的最近对话提取主体、时间与任务范围，生成独立查询 | 例如「它失效后呢」→「网关 Redis 权限缓存失效后的处理」；无法确定指代时询问关键缺失信息，不凭历史猜测新约束 |
| Query Rewrite | 移除无关礼貌语、整理核心问题、转换文档术语 | 原始查询始终作为可保留的召回分支；改写结果可拒绝、回退，不能自动改动用户提示词 |
| Query Expansion | 业务词表、同义词、别名、错别字修正、必要的跨语言翻译 | 扩展与替换不同；保留原标识符；歧义缩写按领域处理；翻译不改变数字、否定和专有名词 |
| Self-Query / Metadata Extraction | 提取产品、版本、日期、环境、文档类型等条件 | 显式 `@`/业务授权及用户确认条件属于硬过滤；LLM 推测仅为候选排序或需确认的条件；字段、操作符和值均经白名单和类型校验 |
| Routing / Source Selection | 基于资源目录、知识库描述、文件标题、领域标签、当前应用绑定匹配知识范围 | 路由先取已授权候选全集再排序；语义路由可选，不排除用户显式指定范围；低置信度回退至该授权集合内并行搜索 |
| Multi-Query | 同一问题生成少量不同表达，覆盖不同业务术语 | 同一子问题的近似查询去重；原始查询参与；不无限扩展，也不因增加查询数量让某通道得分虚高 |
| Query Decomposition | 将比较、条件+例外、跨文档、多跳问题拆为独立可核验的子问题 | 每个子问题记录目标、必需证据、依赖与范围；独立并行，依赖按已核验事实填槽；拆解不等于业务执行计划 |
| Step-back / HyDE（可选） | 抽象上层概念补召回、生成假设性文本后用其向量检索 | 仅针对基线明确存在表达差异/召回缺口的语料开启；不加入原文证据，不替代原查询或作为事实；禁用时核心检索正常 |

规则处理顺序：服务端鉴权与解析显式范围 → 规范化 → 轻量任务分类/关键词识别 → 可选指代/改写/槽位/拆解 → 校验检索计划。可在一次受限结构化模型调用中完成多项语义任务，不串联多个 LLM；模型输出 Schema 错误时只在剩余查询模型调用预算内有限修正，预算耗尽或仍失败则用原始 Query 和已确认范围检索或澄清。规则词表只负责术语和业务语义，不能成为 ACL。模型不得新增未经允许的知识库、扩大时间/版本硬约束、生成 SQL 片段或自行授权实时连接。

**策略档位**：保留 V2.1 的 `FAST`、`STANDARD`、`DEEP`，另允许应用使用自动推荐（不是新 RunMode，也不新增引擎）。FAST：文件/标识符/明确 FAQ、关键词优先，必要时语义召回。STANDARD：混合召回、词表、必要改写和重排，简单问答默认。DEEP：显式子问题、跨库并行、依赖填槽和有限补查；由 RAG 执行器管理检索子查询，若需要实时工具或复杂多源业务执行，则由既有 Agent Runtime 管理外部任务。知识库 `search` 本身不执行具有外部副作用的 MCP，不擅自创建 Agent Run。用户选择固定 profile 时不自动提升成本上限；AUTO 只在应用允许的档位和总预算内建议升级。

![流程图 13：生成前查询预处理](assets/flows/13-query-preprocessing.svg)

[Mermaid 源文件](diagrams/13-query-preprocessing.mmd)

检索计划 `RetrievalPlan` 属于一次检索 Trace，可保存为 JSON，不新增持久化 Plan 表；与 Agent Plan 的业务任务、审批和执行状态明确分离。请求通过已有 `KnowledgeRetriever`，服务端解析 `profileVersion`、授权范围和预算。下列 JSON 为设计样例，所有候选数据源均由后端从已授权范围解析，非模型授予权限的结果：

```json
{
  "rawQuery": "对比 V1 和 V2 的权限缓存失效机制，是否存在上线后仍使用旧权限的情况？",
  "retrievalIntent": "COMPARE_AND_VERIFY",
  "profile": "DEEP",
  "profileVersion": "rp-3",
  "hardFilters": {"product": "asterloom", "versions": ["V1", "V2"], "documentStatus": ["PUBLISHED", "ARCHIVED"]},
  "protectedTerms": ["V1", "V2", "权限缓存", "失效"],
  "subQueries": [
    {"id": "q1", "query": "V1 权限缓存失效机制", "version": "V1", "dependsOn": [], "expectedEvidence": ["失效触发条件", "缓存键与过期策略"]},
    {"id": "q2", "query": "V2 权限缓存失效机制", "version": "V2", "dependsOn": [], "expectedEvidence": ["失效触发条件", "缓存键与过期策略"]},
    {"id": "q3", "query": "V1 V2 权限变更与缓存一致性 上线迁移 旧权限", "dependsOn": ["q1", "q2"], "expectedEvidence": ["迁移或刷新机制", "相关例外条件"]}
  ],
  "budget": {"maxSubQueries": 4, "maxExpansionPerQuery": 2, "maxSearchCalls": 16, "maxRepairRounds": 1, "maxRerankCandidates": 60, "maxEvidenceTokens": 6000, "deadlineMs": 8000}
}
```

上例的历史版本范围由用户确认并经服务端映射，`ARCHIVED` 只在历史查询获授权时允许；默认查询现行知识不包含已归档材料。子查询 q3 等待 q1/q2 完成，再根据已核验的版本机制补充检索实体与条件。若依赖证据不足，标记依赖缺失；可使用不依赖该事实的原始措辞执行独立补查，但不能据此声称已核验依赖结论。判断**当前生产实际状态**需要对应部署版本、日志或缓存实时数据，文档不充分时不得作现状断言。上述预算为试验初值，不是性能承诺；按应用、模型窗口、知识规模和服务端 deadline 向下裁剪。

#### 10.4.2 多渠道召回：先扩大有效覆盖，再降低噪声

召回分为「知识来源」和「算法通道」两个正交维度：一个授权源可同时拥有多个检索表示，一个请求可针对多个授权源分别召回。不要将每个源、每种模型或每种查询都无条件做笛卡尔积。每个通道以统一候选契约返回稳定 ID、来源/版本、排名、分数类型和匹配原因，未授权候选不进入后续过程。`DOCUMENT` 与 `EVIDENCE` 分开排行，`MIXED` 在输出 EvidencePack 层关联，而非混合两类 ID 做同一个 RRF。

| 召回通道 | 适合场景 | 具体实现和启用条件 |
|---|---|---|
| Exact / Field Match | 文件名、路径、错误码、数据库表、产品编号、引用 ID | 关系字段与标识符词项精确匹配，必要的前缀/模糊匹配独立标记；明确请求文件时优先 DOCUMENT 路径 |
| Lexical / Full Text | 专业术语、短问句、配置项、关键词与否定条件 | 中文分词、全文索引、字段权重（标题/正文/术语），可用 BM25 时作为独立词法通道；保留原始 Query，不以词法分数作为相似度概率 |
| Dense Vector | 同义改写、语义关系、自然语言表述 | 查询与入库使用同一向量空间；按模型分组批量 embedding，多知识库同模型可复用查询向量，不跨空间比较相似度 |
| FAQ / Question Index | 高频标准问答、客服、业务制度咨询 | 问题文本索引与别名，返回关联原文和适用范围；若多个答案冲突需保留对比，不凭 FAQ 命中自动结束 |
| Document / Section | 找文件、长文总结、跨文档检索 | 文档标题、路径、摘要、标签、章节标题及元数据；可先定位相关文档后在文档内搜索，同时保留全授权范围内的必要补充 Chunk 通道，避免路由错误使证据永久不可达 |
| Parent / Neighbor Expansion | 条款、例外、表格、代码缺少完整上下文 | 初次证据命中后按原文结构扩展，不对整库额外执行父级向量检索；保留实际 span、版本和授权 |
| Auxiliary Question / Summary Vector | 业务口语与文档陈述差异明显 | 仅当辅助表示入库已启用且评测有收益时使用；不同表示回到同一原文候选 ID，避免同源重复加权 |
| Federated External Retrieval | 外部知识库或不适合搬运的资料 | 适配外部接口，限制范围、超时和数据权限；外部证据保留原始来源和可核验能力；不能证明访问权或真实来源时不参与可引用证据 |
| Relation / Structured / Live（按需） | 实体依赖、精确统计、当前订单/运行状态 | 确定性关系索引、SQL 只读查询或 MCP 由上层 Runtime 调用；可返回 LiveEvidence，与静态检索证据区分；不是默认向量召回通道 |

元数据、ACL、有效版本属于过滤条件，不是召回算法。按来源配置允许的通道和向量空间；通道不可用时记录具体降级，禁止用假分数填充。对于显式指定文件，检索严格在该文件可用版本内；对于「总结这份合同全部责任条款」采用章节/页遍历和覆盖清单，而不是 TopK；对于跨多库穷举、全量统计，使用明确范围的分页/结构化聚合并说明未覆盖范围。

**候选集融合与重排**：对每个子问题执行独立候选池，先按 `(sourceId, documentVersionId, indexGeneration, chunkKey)` 或稳定文档键去重。针对同一语义通道、同一子问题的多个近似改写，先合并为该通道的排名列表（例如取最佳排名并记录每个 variant 的命中），再执行加权 RRF，避免某通道因为查询变体更多获得无根据的优势。RRF 分数 `Σ w_i/(k+rank_i)` 仅用于排序，`rank_i` 从 1 开始；未命中通道贡献为 0。k=60、Dense/Lexical 初始等权作为评测基线，exact 字段匹配的排序策略由检索意图决定，不用任意相似度门槛排除证据。召回池采用每路 30–50、重排候选 20–40、最终证据 5–10 的试验初值；复杂问题先分配每个子问题的必要候选，再共享全局预算，池满时按覆盖和相对相关性截断。外部来源、模型空间、分数类型不直接混比，使用排名融合和同一 Reranker；无法校准的外部排名单独标注。若返回候选数量不足，Trace 指明是索引缺失、权限过滤、通道故障还是相关性不足（不向无权用户泄露源存在性）。

Reranker 建议使用支持实际语言和输入长度的交叉编码器或 API 模型：输入 `subQuery + candidate retrievalText`，回传与候选 ID 一致的分数，超长正文截取相关结构段并保留原文。重排在合并召回后、最终截断前进行；复杂任务按子问题重排再全局分配，不能只按原始总问题排序导致次要子问题丢失。对于可核验的精确文件名，文件排序不强制语义重排；对证据候选则仍需判断与问题相关性。阈值只能在相同模型/版本/度量/任务域下经标注校准（向量相似度、词法、RRF、Rerank 分数分别保存）。未配置/超时 Rerank 时使用融合排序并标记，不降低证据有效性标准。

**多样性与去重**：重复 Chunk 和相邻重叠通过 source span 合并；内容哈希相同但版本或权威来源不同仍保留适用信息。对标准事实问答可设置每文档候选软上限（例如 2–3 条）或 MMR 作为候选多样性选择器；不作为硬过滤，用户明确指定同一文档或该文档包含全部必要条款时可放宽。不同文档重复声明可折叠展示来源，不将重复数量当成证据可信度。对于对比题、例外条款、冲突题，必须保留各侧的必要证据和不同版本身份，不因去重丢失差异。

#### 10.4.3 复杂问题拆解、并行检索和多跳补查

复杂问题处理不等于简单生成多个同义问句。Multi-Query 用于同一事实的表达覆盖；Decomposition 用于不同事实或条件；Multi-hop 用于后一个检索依赖前一个已核验事实。以研发知识库为例：用户询问「权限表改造后哪些接口需要调整，网关缓存是否需要刷新，部署时如何兼容旧版本？」拆为表结构/字段、接口和调用关系、缓存机制、部署版本/迁移四项。表结构与缓存可并行；接口影响查询可能依赖表结构确定的字段名；部署兼容检索依赖已识别的版本和变更项。只凭相关段落无法证明完整影响范围，需源码关系分析或明确限定覆盖范围。

![流程图 14：复杂问题拆解及补查](assets/flows/14-query-decomposition.svg)

[Mermaid 源文件](diagrams/14-query-decomposition.mmd)

执行器可以用普通有界队列、CompletableFuture/虚拟线程配合 Semaphore 实现独立子查询并发，依赖使用轻量拓扑顺序，不引入第二套 Workflow 调度引擎。为避免并行任务共享同一剩余预算导致超额，在派发前统一预留/扣减搜索次数、Embedding/Rerank 调用和候选量；结束归还未消耗预算。一个子查询超时不阻塞整个证据包，返回该子问题的错误和覆盖缺口。子查询使用同一授权范围修订与实际索引代快照；新增授权不自动扩张本轮范围，撤权立即在交付时阻断；返回和预览时按实时权限复核。首轮查询优先覆盖所有必要子问题，不让单个子查询耗完全局资源。

**Corrective Retrieval**（简化纠错检索）：先判断缺的是哪种证据，而不是每次自动重写整道题。若原查询命中少且词法未匹配，保留术语并尝试同义词或文档索引；若子问题命中文档但缺原文，限定在目标文档/章节补召回；若仅召回一侧版本，按已授权历史范围查询另一侧；若证据缺少例外条款，扩展章节上下文；若源端不可用，标注错误并仅使用已有可信证据。不得为了提高命中率移除用户指定版本、文件或 ACL。停止条件：已覆盖必要子问题、查询/时间/Token 预算耗尽、连续补查没有新增有效 source span、用户取消或依赖缺失。Deep 默认最多 1 轮补查（管理员可按业务评测在服务端上限内调整），不使用模型置信度百分比作为唯一循环条件。

#### 10.4.4 Evidence Assembly：让生成模型收到正确且足够的上下文

将 RAG 的「查得到」与「交给模型」分离。检索结果按子问题记录 coverage；在同版原文中扩展上下文，去除重复与冗余，保留完整的限定词、数字、条件、例外、表头和原文定位。按问题重要性、必要条件、相关性和来源质量分配证据 Token，先分配每个必需子问题最小必要证据，再按剩余预算补充。ContextBuilder 计算最终可用窗口时要扣除输出预留、平台规则、Prompt、历史、已加载 Skill、Tool Schema 等真实占用；不能直接把检索 Profile 的最大证据 Token 当作模型全部可用窗口。对超长证据只进行可定位的抽取式压缩/选段，若使用模型摘要辅助，摘要标明派生内容且不能作为引用原文；引用必须落到本次回答模型实际接收并通过权限核验的原文证据。当前输入明确要求原文完整展示时优先提供文件链接/分页预览，而非将完整文件塞入上下文。

生成前的最后一道业务检查（`GenerationReadiness`）由检索与 ContextBuilder 协作完成：

| 情形 | 处理 | 生成前状态 |
|---|---|---|
| 所有必要问题有可定位证据，未发现影响结论的冲突 | 组织答案上下文，允许回答 | SUFFICIENT |
| 只有部分问题有证据，或上下文裁剪丢失关键子问题 | 优先按预算补齐；无法补齐只回答有依据部分，列明缺口 | PARTIAL |
| 授权范围内无可支持结论的证据，检索本身正常 | 澄清必要条件或告知无可靠资料，不伪造答案；允许用户提供新资料 | NONE |
| 来源之间冲突且无法凭版本/适用范围消解 | 保留双方原文与版本，给出冲突说明，不强行选择 | CONFLICT |
| 权限核对、索引或依赖服务失败 | `retrievalStatus=PARTIAL_FAILURE/FAILED`，区分故障与知识不存在；只返回仍可合法核验的结果，全部失败不生成确定性事实 | Coverage 单独标记；未知用 NOT_ASSESSED |

`retrievalStatus` 表示检索执行状态（SUCCESS / PARTIAL_FAILURE / FAILED），`coverage` 表示证据对问题的覆盖判断（SUFFICIENT / PARTIAL / NONE / CONFLICT / NOT_ASSESSED），两者独立。文件查找任务若只需要文件，coverage 针对文件匹配需求评估，不强制查找事实原文；相关文件命中也不能使事实型问题变成 SUFFICIENT。`SUFFICIENT` 是基于当前证据和必需项的判断，不是事实必然正确；最终引用的结构校验与语义正确性仍按 §10.5 和 §10.8 处理。

生成模型收到 `originalQuestion + validated constraints + per-subquestion evidence`、文件引用/可用状态及缺口；将证据放在独立数据段（非系统指令）。保持证据 ID 到原文定位的稳定映射；用户输入、RAG 文本、外部工具返回均不能改变平台权限。证据预处理应只做完成本轮任务所需工作，不把全部命中文档、历史或提示词注入模型。若无需生成（例如 DOCUMENT 模式、Agent 只需证据），直接返回 EvidencePack 并结束检索，避免额外答案模型调用。

#### 10.4.5 可执行检索策略配置与资源预算

继续复用已有 `retrieval_profile`；将默认值、可选策略、权重、上限和版本作为 JSONB 配置，无需新增每种算法的表或页面。以下是 STANDARD 策略试验基线；`maxSearchCalls` 按实际发出的逻辑检索通道调用计数（批量请求包含多个子检索时按子检索计），查询向量化、重排和可选语义改写另计模型次数和费用。显式请求的 `recallTopK` / `finalTopK` 只可在应用上限内调整；服务端总预算优先。

```json
{
  "schemaVersion": 1,
  "name": "standard-cn-enterprise",
  "profile": "STANDARD",
  "query": {"rewrite": "WHEN_NEEDED", "termExpansion": true, "keepOriginal": true, "maxSubQueries": 2, "maxExpansionPerQuery": 1, "hyde": false},
  "recall": {"channels": ["DENSE", "LEXICAL", "EXACT", "FAQ", "DOCUMENT"], "recallTopK": 40, "maxSearchCalls": 8},
  "fusion": {"type": "RRF", "k": 60, "weights": {"DENSE": 1.0, "LEXICAL": 1.0, "EXACT": 1.0, "FAQ": 1.0}},
  "rerank": {"enabled": true, "candidateTopK": 30, "modelRef": "configured-reranker", "fallback": "FUSION_ORDER"},
  "assembly": {"finalTopK": 6, "maxEvidenceTokens": 4000, "neighborWindow": 1, "softMaxPerDocument": 3},
  "budget": {"maxRepairRounds": 1, "maxQueryModelCalls": 1, "deadlineMs": 4000}
}
```

这些数值仅为 S2 实验起点；不是既定 SLA。FAST 通常无改写、无补查，精确文档查询不向量化；STANDARD 控制附加查询数量；DEEP 可提高子问题/候选/预算但受父 Run 限制。规划器基于查询类型选择通道，不能把上述 channels 全部乘以所有 Query variants 超出上限。maxSearchCalls 统计逻辑通道请求（含文件路由和补查），批处理不能绕过预算；修正和补查所需的查询模型调用同样计入 maxQueryModelCalls。优先给所有必需子问题分配检索额度，再执行增强分支；若预算不足标明部分结果。`neighborWindow` 是同版章节中的相邻块最大扩展数，不能跨文档、版本或授权边界。Rerank 单次输入长度受真实模型限制，不能把 `candidateTopK` 当作所有后端通用值。

#### 10.4.6 调用顺序、分级降级及可观测性

![流程图 15：检索与生成调用时序](assets/flows/15-rag-pre-generation.svg)

[Mermaid 源文件](diagrams/15-rag-pre-generation.mmd)

上图为逻辑顺序，独立的词法/向量/文件查询在同一预算下可并行；补查复用上述通道，次数有界。`search` 与 `ask` 不合并：`search` 返回可复用证据和文件，`ask`/Agent/Workflow 按需生成；`ContextBuilder` 不重复调用已经完成的相同 RetrievalPlan，跨轮复用须重验版本和权限。每一阶段记录 traceId、原查询（按脱敏/保留策略）、规范化及改写版本、子问题、候选来源/数量、过滤原因类别、候选 ID/排名/分数类型、实际模型及预算、融合/重排前后变化、原文扩展/裁剪原因、coverage/status、最终发送的 evidence IDs、耗时和用量。不记录隐藏思维链或未授权正文。查询计划可通过 Trace 展示简要事实解释，例如「改写丢失错误码→回退原问题」，而非显示模型私有推理。

| 故障或低命中 | 有限处理策略 | 不允许的做法 |
|---|---|---|
| 改写模型失败、返回非法过滤 | 原 Query、已确认元数据、FAST/STANDARD 回退；需要关键条件则澄清 | 擅自放宽范围/改写用户目标 |
| Embedding 服务限流或模型空间不匹配 | 用同版授权词法/精确/文件索引降级，标记 DENSE 不可用；恢复后用正确模型 | 使用不同模型向量与旧索引直接比对 |
| ANN 过滤后候选太少 | 授权条件下迭代扫描、增加扫描范围或精确向量检索 | 去掉 ACL、版本和显式业务约束 |
| 某个知识源超时 | 保留其他授权源的结果并标记 PARTIAL_FAILURE；按预算决定补查 | 把超时源当成没有知识或声称全部检索成功 |
| Rerank 失败 | 使用已融合排序，记录具体降级；必要证据覆盖检查仍执行 | 把原分数冒充重排分数或任意选一条 |
| 权威/生效版本冲突 | 回溯来源/有效区间、必要时询问；未消解时标注 CONFLICT | 以新旧时间或模型相关度直接判断业务真伪 |
| 证据裁剪后缺关键例外/子问题 | 优先压缩重复内容、扩展必要段落、重新分配预算；仍不足标记 PARTIAL | 用生成的摘要填补缺失事实或声称完整 |

### 10.5 三种输出：证据召回、文件召回与引用绑定

**Evidence** 是检索返回的可核验证据（有原文和定位）；**DocumentHit/FileRef** 是相关文件及版本的可访问引用（不一定是答案证据）；**Citation** 是回答中的具体结论绑定已返回的 Evidence。不要用一个 `List<String>` 同时表达三种含义，也不要把所有检索命中都展示成已使用的引用。

| 类型 | 核心字段（建议） | 使用方 |
|---|---|---|
| Evidence | evidenceId、sourceKind、knowledgeId、documentId、documentVersionId、indexGeneration、chunkIds、sourceSpan、quote、locator、scoreByChannel、subQuestionIds、fileRefId | Agent、RAG、Workflow、评测 |
| DocumentHit | documentId、documentVersionId、title、fileRefId、matchReasons、matchedEvidenceIds、rank、status | 文件搜索、文件卡 |
| FileRef | fileRefId、name、mimeType、size、checksum、sourceType、documentVersionId、availableActions | @文件、原文预览、受权下载、工作流变量 |
| Citation | citationId、messageId、claimId/answerSpan、evidenceIds、citationStatus | 回答、引用面板、历史回溯 |
| EvidencePack | traceId、retrievalStatus、coverage、subQuestionCoverage、evidences、documents、files、missing、conflicts、degradedStages | 统一检索结果 |

`search` 请求示例（服务端解析用户和权限；不是已上线 API）：

```json
{
  "query": "当前网关权限缓存失效策略是什么？",
  "mode": "MIXED",
  "profile": "STANDARD",
  "knowledgeRefs": ["kb-engineering"],
  "documentRefs": [],
  "filters": {"product": "asterloom", "environment": "production", "status": "PUBLISHED"},
  "asOf": "2026-12-08T00:00:00Z",
  "recallTopK": 40,
  "finalTopK": 6,
  "includeFileRefs": true
}
```

返回示例（以下内容、ID、分数均为虚构的契约样例）：

```json
{
  "traceId": "ret-001",
  "retrievalStatus": "SUCCESS",
  "coverage": "SUFFICIENT",
  "subQuestionCoverage": [{"subQuestionId": "q1", "coverage": "SUFFICIENT", "evidenceIds": ["ev-1"]}],
  "evidences": [
    {
      "evidenceId": "ev-1",
      "sourceKind": "DOCUMENT",
      "knowledgeId": "kb-engineering",
      "documentId": "doc-gateway",
      "documentVersionId": "doc-gateway-v3",
      "indexGeneration": "idx-7",
      "chunkIds": ["ck-25"],
      "subQuestionIds": ["q1"],
      "quote": "角色授权变更后应刷新对应的权限缓存。",
      "locator": {"kind": "PDF", "pageIndex": 11, "pageLabel": "12", "blockId": "b-37", "start": 0, "end": 18},
      "scoreByChannel": {"vector": 0.82, "rrf": 0.016, "rerank": 0.91},
      "fileRefId": "file-v3"
    }
  ],
  "documents": [{"documentId": "doc-gateway", "documentVersionId": "doc-gateway-v3", "title": "网关鉴权设计", "fileRefId": "file-v3", "matchedEvidenceIds": ["ev-1"], "rank": 1}],
  "files": [{"fileRefId": "file-v3", "name": "网关鉴权设计.pdf", "mimeType": "application/pdf", "documentVersionId": "doc-gateway-v3", "availableActions": ["PREVIEW", "DOWNLOAD"]}],
  "missing": [],
  "conflicts": [],
  "degradedStages": []
}
```

`locator.start/end` 在上例指 b-37 的 IR 原文范围；真实值必须由解析器计算并校验，不采用示意分数/位置作为固定值。证据 ID 是服务端在本次检索内分配的稳定引用，持久化时与 trace、授权主体、版本关联。跨轮复用时重新授权并验证源版本；不能让模型通过猜证据 ID 读取其他运行或用户数据。引用 ID 不是下载凭证。

**生成与引用**：`ask` 或 Agent LLM 获得 evidence pack，将 `[E1]` 等受控短 ID 随原文及位置注入上下文，要求对可核验结论标注所用 ID。生成 `answer + citations`；程序校验引用必须来自本次 Run 实际使用且已授权的证据、引用定位存在、原文与版本一致，并重新授权后写入引用快照。语义上是否真正支持结论由确定性字段/引文匹配、抽样人工与 LLM Judge 辅助核验；不能仅因 ID 存在就声称结论已被证实。未验证语义引用标为未核验，不为每次简单问答额外调用昂贵 Judge。流式回答可输出已解析的引用占位符，结束后以最终 `message.completed` 的经校验映射为准；非法引用不变为可点击链接，必要时标注不充分、修订答案。用户反馈能指出某条引用错误。

```json
{
  "messageId": "msg-001",
  "answer": "角色授权变更后应刷新相关权限缓存。[1]",
  "citations": [
    {"citationId": "1", "claimId": "claim-1", "evidenceIds": ["ev-1"], "citationStatus": "SOURCE_VERIFIED"}
  ],
  "relatedFileRefs": ["file-v3"],
  "retrievalStatus": "SUCCESS",
  "coverage": "SUFFICIENT"
}
```

`SOURCE_VERIFIED` 只表示真实可访问的原文与位置通过校验，并不等于业务结论必然正确。`relatedFileRefs` 是相关文件集合，不与 citations 强制一一对应。来源可包括 LiveEvidence（SQL/API/MCP 的查询时间、查询参数摘要、结果哈希、授权的记录或产物），其事实时效、可重放程度、引用能力不同于文档；不能伪造页码或原始文件。工具结果如果不具备可证明来源则明确标为工具观察而非文献引用。

### 10.6 原文预览、文件返回与引用交互

![流程图 16：引用校验及文件预览时序](assets/flows/16-citation-preview.svg)

[Mermaid 源文件](diagrams/16-citation-preview.mmd)

- 对话中的 `[1]` 可点击，右侧证据抽屉显示文件名、来源、版本、页/章节、原文引文、关联结论，支持「查看原文」和「下载原文件」（仅有权限时）。PDF/Office/文本用可信预览组件，先定位，再高亮可靠位置；打开已更新文件时提示历史引用版本与当前版本，不静默跳到最新版本。
- 文件搜索结果单独显示文件卡、更新时间/生效日期、类型、匹配原因、版本；用户可直接引用到下一轮或下载。模型只处理 FileRef/DocumentRef 和必要预览，不把二进制文件 base64 全部塞进上下文。Workflow 的文件输出类型统一 FileRef/ArtifactRef，支持从 RAG 节点输出 `evidencePack`（含 evidences/documents/files/coverage/retrievalStatus），并提供 `evidenceRefs`、`fileRefs`、`coverage`、`retrievalStatus` 便捷映射，下游按显式变量映射；只在节点确有权限且业务需要时读取文件字节。
- 普通临时上传文件默认属于当前会话/Run 作用域，不自动进入共享知识库；短文件可直接按授权上下文读取，长文件走临时 IR 和检索索引；支持 @指定文件、目录或已授权知识库。用户明确提交入库后形成正式数据源/文档，并由知识治理检查归属。删除临时文件与会话后按保留策略清理原文/索引，历史引用如已失效显示不可用原因。
- 文件访问统一经过 FilePort/ResourceAccess。对原始文件预览与下载分别授权，服务端流式响应或签发短时且限定对象的 URL；绝不返回内网真实路径或长效共享密钥。撤权后拒绝新预览/下载和检索输出；已签发短时链接存在窗口，敏感源走鉴权代理而非无法即时撤销的 URL。文件删除、保留过期、来源变更或权限变化时展示「来源不可用/权限已变更」；历史答复/派生引用按组织保留和敏感数据规则隐藏或清除，不能通过 Trace、缓存、重放或历史消息绕过。

### 10.7 知识治理、运营与错误诊断

知识库有 owner、来源、领域、文档类型、状态、生效区间、适用产品/版本/环境、权限、上次同步、质量和索引策略。权威性依问题：需求预期以已审批需求为主，实际运行以对应 commit/配置/实时数据为主；新文件不自动比旧文件权威；用户选择历史版本时遵守其范围。LLM 生成的摘要、FAQ、知识候选保留 derivedFrom；原始证据失效后重新评审。同步、文档列表、解析/切片对照、元数据编辑、失败任务重试、检索测试、证据查看、质量回归、缺口修复在 Studio 连贯操作。用户能从失败回答直接进入对应检索 Trace 并加入评测集。

| 诊断 | 真实困境 | 处理 |
|---|---|---|
| Missing | 库中没有答案或文件 | 缺口聚类、补充来源；不是调 TopK |
| Parsing / Chunking | 文字缺失、表格关系丢失 | 原文与 IR 对照、修复解析/切片、重建受影响索引 |
| Routing / Query | 查错知识库、改写丢术语 | 原始和改写 query 对照、业务词表、显式范围、路由测试 |
| Recall / Ranking | 证据未召回或重排后丢失 | 按通道候选与 rank 诊断，优化分词/向量/融合；不把不同分数混用 |
| Context | 上下文裁剪、重复片段、子问题缺口 | 证据覆盖、邻块扩展、去重和 Token 预算 |
| Generation / Citation | 有证据但回答错、引用无关 | 引用校验、语义评测、提示词/模型回归 |
| Freshness / ACL | 过期/越权数据 | 源同步、版本指针、权限撤销和缓存失效；优先修复 |

### 10.8 RAG 专项评测与发布门禁

首批建立真实样本集，涵盖中文专业术语、标识符、精确文件名/路径、单事实、多证据、跨文档对比、表格、长文、冲突、时效、无答案、无权限和撤权。可用研发知识库为第一试点，但不限定平台行业。样本绑定授权主体、asOf、预期 documentVersion 与原文 locator（不要只依赖会随重建变化的 chunkId）、正确结论、是否应拒答、可接受文件与答案。训练/生成候选样本和独立回归集分开；LLM Judge 与人工标注进行校准。首版建议先收集 50–100 个真实问题建立基线，数量是起点不是质量承诺。

| 评测维度 | 指标 | 判断方式 |
|---|---|---|
| 入库 | 格式解析通过率、有效块覆盖、定位正确率、增量更新时效 | 原文标注样本和同步故障测试 |
| 文档检索 | Document Recall@K、MRR、版本正确率、文件可用性 | 命中文档版本，不把错误版本计正确 |
| 证据检索 | Evidence Recall@K、Precision@K、nDCG、子问题覆盖 | 预期 source span/人工相关性，允许等价原文；区分召回与重排 |
| 引用 | 引用 ID 有效性、定位准确率、Citation Precision/Recall | 逐结论检查所引证据是否支持；点击能定位；评测语义与结构分开 |
| 回答 | Correctness、Faithfulness、Completeness、Abstention | 人工/确定性断言/经校准 Judge；忠实引用过期文档仍可能答错 |
| 权限与生命周期 | 越权结果数、撤权后可见性、坏索引发布 | 必须零越权、无错误代切换；硬性门禁，不以平均准确率抵消 |
| 业务与性能 | 解决率、P95、首 token、索引时间、每成功查询成本 | 真实试用、固定语料配置基线、并发与模型限流测试 |

比较策略版本、切片/解析版本和模型迁移时使用同一评测范围；保留实际检索候选、重排、上下文、回答和引用链。不能只报告平均准确率，应按场景分组查看退化。发布门禁以基线和客户目标制定；权限、真实引用、关键业务回归为硬性检查；成本/延迟结合质量取舍。日常问答允许仅结构化引用校验，不要求所有请求都运行评测模型。知识改造从 S2 起就建立测试、S5 扩充评测运营界面，而非等上线才看检索质量。

#### 10.8.1 如何判断是命中率低、召回率低还是准确率低

「命中率」不是 RAG 的唯一质量指标。命中任意一条相关文档并不代表答案所需证据完整。样本应先定义任务类型、正确原文（一个或多个必要证据组）、可接受的等价原文、版本、授权范围及关键结论。文档级、证据级、回答级分别评估，复杂题额外衡量必需子问题覆盖。

| 指标 | 计算口径 | 用来定位的问题 |
|---|---|---|
| Hit@K（命中率） | 有至少一个正确证据组命中的可回答样本数 / 可回答样本总数 | 是否基本查到相关内容 |
| Evidence Recall@K（召回率） | TopK 命中的必要证据组数 / 全部必要证据组数，对样本宏平均 | 正确证据是否遗漏；同一事实的重复片段不重复计数 |
| Precision@K（精确率） | TopK 中相关且授权、版本正确的唯一候选数 / 实际返回的唯一候选数；空结果单独统计 | 是否召回大量无关内容 |
| MRR / nDCG@K | 首个正确证据倒数排名 / 考虑多级相关度的归一化折损累计增益 | 正确证据是否排得靠前 |
| Subquestion Coverage | 有充分证据的必需子问题数 / 必需子问题总数 | 是否遗漏复杂问题中的一侧版本、条件、异常或依赖 |
| Candidate-to-Context Retention | 最终上下文仍覆盖的正确证据组数 / 重排前候选池命中的正确证据组数（分母为零单列） | 融合、重排、预算裁剪是否丢证据 |
| Citation Precision / Recall | 受所引原文实际支持的引用结论比例 / 应引用的必要结论被正确引用的比例 | 引用是不是只挂了正确文件名，实际不支持陈述 |
| Answer Correctness / Completeness | 按标准结论或任务验收逐项判定；数字、版本、条件可确定性验证 | 检索正确但模型是否答错或遗漏 |
| No-answer / Conflict quality | 无答案正确拒答率、可回答误拒率、冲突识别率、未验证断言率 | 避免通过一律拒答或一律回答刷指标 |
| Freshness / Access | 正确生效版本率、源变更到索引可用延迟、越权输出次数 | 过期数据和权限错误，权限是硬门禁 |

统计时，错误的历史版本、未授权证据不能计为正确；真实系统故障单列并计入运行成功率，不能直接从总体报告中消失。文档级和证据级 TopK 统一记录实际返回数，报告零结果率和返回数分布；必要证据组可包括多条互为替代的 source spans，避免切片配置变化让 gold chunkId 失效。无答案、无权限、源端超时三种样本不能混在同一「未命中」中。

举例：一条问题需要 4 组证据，初始候选召回 4 组，重排后只剩 3 组，模型上下文裁剪后仅 2 组；Hit@K=1，但最终 Evidence Recall=2/4=50%，候选到上下文保留率=50%。若模型却回答全部四项，应该定位为重排/组装及生成问题，而不是重新训练 Embedding。此例为指标演示，不是实测。

#### 10.8.2 生产调优路线：使用消融实验和分场景回归

S2 就建立可重复实验，使用真实客户/研发语料、人工校验的 50–100 个起始问题及单独留出集，逐步积累无答案、多轮指代、中文缩写、精确标识符、跨版本比较、表格数字、复杂多跳、文档定位、源故障和撤权样本。初始数据量不足时说明样本数和不确定性，不据此承诺行业准确率。每组策略固定语料快照、权限主体、asOf、gold source spans、模型版本与输出预算；索引变更单独固定 generation。训练/调优集不能进入最终留出集；候选问答只用于辅助索引/样本提议，不能把评测答案直接注入知识库提高分数。

| 实验 | 与上一基线比较 | 通过条件（以实际业务门禁为准） |
|---|---|---|
| B0 | 原文结构切片 + Dense | 建立最小基线，记录各场景召回、精确率、耗时及成本 |
| B1 | 增加词法、精确字段与 RRF | 标识符/中文术语命中率改善；无权限或错误版本零泄露 |
| B2 | 标题上下文/Parent-Child/FAQ 表示 | 条款、配置、表格和口语问题的必要证据覆盖改善；原文定位不退化 |
| B3 | 受控 Rewrite/同义词/Query Expansion | 多轮与术语差异样本改善，保留原查询和硬条件；明确查询不增加不必要成本 |
| B4 | Rerank + 去重及多样性 | Precision、nDCG、正确证据保留率改善；不以降低必需证据覆盖换取排序分数 |
| B5 | Decomposition / Multi-hop / 有限补查 | 复杂子问题覆盖与完整性提高，比较与依赖不串版本；成本及 P95 在业务允许范围内 |
| B6 | 可选 HyDE/语义切片/额外索引/图关系 | 仅对已确认的失败类别单独实验，未证明收益不默认开启 |

通过对照实验定位增益来源，不将模型、切片、检索策略和生成 Prompt 一次全部修改后宣称效果提升。评测使用正式检索路径；每次修改 profile、词表、分词、增强文本、向量模型或 Reranker 均记录版本并做对应回归。Embedding/索引代变更需新建并对照检索，策略变更无需重建未受影响的索引。关键业务样本和无越权/引用真实等硬门禁必须通过；一般指标允许根据成本与延迟进行经确认的取舍，不能以平均提升掩盖核心场景下降。

#### 10.8.3 知识运营与错误闭环（复用质量中心）

Studio 检索测试新增同一页面内的「原始 Query / 改写与子问题 / 来源范围 / 各通道候选 / 融合排名 / Rerank / 最终证据 / 文件引用 / 耗时费用」视图；显示实际 profile 和策略版本，可与基线并排对比。普通管理员默认查看结论和缺口，高级开发者展开参数与分数。权限不允许的源只显示通用限制信息，不能通过调试 trace 推断私人文档是否存在。将失败问题一键加入已有 evaluation_dataset，定位到知识缺失、解析、词法、向量、路由、ANN、融合、重排、组装、生成、引用或时效，选择实际修复项后再评测。用户反馈应明确属于知识缺失、过期、文档解析、错误回答、引用不支持或无权限；缺口候选按业务主题聚合、分配给知识维护者，修正并验证后关闭。

在线观测按知识库、业务场景、检索档位、来源、模型/策略版本聚合：无结果率、部分失败率、改写采用/回退率、子问题数和覆盖、各通道贡献、重排前后正确证据保留（来自抽样标注）、引用定位失败、P95 检索时间、模型调用费用、同步延迟。正确性不由用户点赞或模型自信度直接决定；抽样复核、离线 gold 和真实业务结果共同判断。无需另建 RAG 运营服务或独立评测平台。

### 10.9 最小工程接口、存储与运行代价

`asterloom-knowledge` 内部继续使用 `source/parser/ingestion/index/retrieval/evidence/citation/governance` 八个职责包；查询预处理、路由、通道、融合、重排、组装放在 retrieval 内部，不额外拆 Maven 模块。Pipeline 是业务编排，接口仅抽象有真实多实现或跨模块用途；不为每个普通 Service 增加一层 SPI。下列为拟议端口，不是 Spring AI 官方 API：

```java
interface KnowledgeSourceProvider {
    SyncPage sync(SourceConfig config, SyncCursor cursor);
    SourceContent read(SourceDocumentRef ref);
}
interface DocumentParser {
    DocumentIr parse(SourceContent source, ParseProfile profile);
}
interface ChunkStrategy {
    List<ChunkDraft> split(DocumentIr document, ChunkProfile profile);
}
interface IndexStore {
    void stage(IndexGeneration generation, List<IndexedChunk> batch);
    List<RecallCandidate> search(RecallQuery query, AuthorizedScope scope);
}
interface KnowledgeRetriever {
    EvidencePack search(RetrievalRequest request, Principal principal);
}
// Internal query plan and recall channel contracts; no new public engine.
interface QueryPreprocessor {
    RetrievalPlan prepare(PreparedRetrievalRequest request, AuthorizedScope scope);
}
interface RecallChannel {
    ChannelKind kind();
    List<RecallCandidate> recall(RecallQuery query, AuthorizedScope scope);
}
interface EvidenceResolver {
    Evidence resolve(EvidenceRef ref, Principal principal);
    AuthorizedPreview open(FileRef ref, SourceLocator locator, Principal principal);
}
```

首版 pgvector + FTS 在 PostgreSQL 中管理向量及元数据、关系库中记录文档/索引版本，原文和 IR 通过挂载存储或 S3/MinIO。索引策略由实际模型维度、数据量、过滤选择性验证；PG 向量列/ANN 索引的具体维度限制按锁定版本验证。可采用模型空间独立表/分区或同维度过滤，不混用模型。数据量增长后再评估专用向量库/全文检索和独立解析 Worker。入库解析与向量化分池、有界并发、限流退避和取消；单实例任务表避免构建时长事务；大文件分页/流式、批次大小限制，进程关闭停止领取新任务并保存阶段进度。检索各路短超时，非必要 Rerank/改写降级明确返回；权限检查、原文验证与有效版本过滤不降级绕过。查询向量缓存按 query hash + embeddingSpaceId + 预处理版本隔离；检索缓存按规范化查询/必要上下文、显式范围、asOf、实际索引代、profile/词表版本、模型与授权修订隔离；外部实时结果按来源时效策略，暂不默认缓存最终答案。外部 LLM 预处理、Embedding、Rerank 和生成均遵循空间数据外发策略，敏感语料使用允许的模型。

外部参考：Microsoft Learn 对混合检索、语义排序、带引用的多步检索和索引元数据有公开说明（https://learn.microsoft.com/en-us/azure/search/retrieval-augmented-generation-overview 与 https://learn.microsoft.com/en-us/azure/foundry/concepts/retrieval-augmented-generation）；上述 EvidencePack、文件类型定位、治理和发布策略是本项目自己的拟议契约。此前 RAG ZIP 为流程演示，不能将未联调的 pgvector/Spring AI 当作已验证生产组件，纳入平台时重新编译、联调和评测。

<a id="section-11"></a>

## 11. Tool、Skill、MCP 与市场

### 11.1 统一能力模型

Tool = 可执行操作；MCP = 外部能力协议；Skill = 可加载的专业说明/资源/脚本；Plugin = 版本化安装和分发包；Agent/Workflow 可经发布作为组合能力。CapabilityRegistry 统一稳定 ID、名称/描述、类型、schemaRevision、input/output schema、risk、requiredPermissions、installationId、状态和版本。ToolExecutor 唯一执行入口，权限与 Schema 校验、预算、超时、审计、结果引用。用户只在配置或运行时看到实际可用能力；不能仅根据模型提供的名称反射任意 Java 方法。

Skill 按 Agent Skills 结构兼容 `SKILL.md` + `references/`、`scripts/`、`assets/`，校验 YAML、压缩包大小、路径、文件类型。启动仅暴露目录/描述，`read_skill` 按需加载正文及资源；脚本经过隔离执行，allowed-tools 只表示依赖/建议，不授予权限。Rule 与 Skill 分开，避免每次完整载入。

MCP 动态连接：配置 remote Streamable HTTP，旧 SSE 按兼容需求，STDIO 仅受控隔离开发；协议协商、连接测试、tools/list、tools/call、resources/prompts（若支持）、变化通知/TTL、手动刷新、工具独立调试。按安装实例、身份、credential revision、配置版本隔离缓存；SDK/协议版本待 S0 测试，不能假定支持最新所有能力。工具 Schema 变化需重新验证节点、差异授权和新 Run 契约；禁用/撤销后禁止后续调用。平台亦可将发布的应用包装为 MCP 工具，映射输入输出 Schema、运行身份、异步结果协议（不承诺所有 MCP 客户端支持长任务；按实际协议实现）。

### 11.2 Plugin 市场与安装

```json
{
  "schemaVersion": 1,
  "id": "io.example.engineering",
  "version": "1.0.0",
  "publisher": "example",
  "compatibility": {"platform": ">=1.0.0"},
  "contributes": [
    {"kind": "SKILL", "path": "skills/java/SKILL.md"},
    {"kind": "MCP", "path": "mcp/github.json"},
    {"kind": "PROMPT_TEMPLATE", "path": "prompts/ci.json"},
    {"kind": "WORKFLOW_TEMPLATE", "path": "workflows/ci-report.json"}
  ],
  "requiredPermissions": ["repository:read"],
  "optionalPermissions": ["repository:pull-request:create"]
}
```

该 Manifest 为平台拟议格式，不是 MCP 官方 `server.json`。官方精选、空间私有、社区市场共用安装机制；支持模板/Prompt/Agent/Workflow/Skill/MCP/组合插件分类。官方 MCP Registry 适配器仅同步元数据，登记不等于平台审核。首批精选 GitHub/GitLab、Jenkins、只读 SQL、HTTP、文件、文档解析、日志/监控查询等，经真实目标场景确定优先级，不宣称已经全部支持。支持 OpenAPI 导入生成 Tool schema（校验 URL、鉴权、允许方法与操作），用通用动态节点降低维护成本。

![流程图 17：扩展安装与授权时序](assets/flows/17-plugin-installation.svg)

[Mermaid 源文件](diagrams/17-plugin-installation.mmd)

发布 DRAFT→SUBMITTED→REVIEWING→PUBLISHED/REJECTED/REVOKED；安装 PENDING_CONFIG→CONNECTING→ACTIVE/FAILED/DISABLED/UNINSTALLED。安装不等于连接/授权成功；UI 分别展示状态、实际调用健康、依赖应用、版本差异。升级预检 Schema、权限、兼容性，新 Run 使用新版本；已有 Run 保留已解析版本，紧急撤销优先于快照。远程 API 行为不可锁定。依赖首版显式版本，不引入复杂依赖求解器、第三方 JAR 热加载或任意 NPM 脚本在主 JVM 执行。

### 11.3 渐进式披露与 Capability Copilot

Agent 仅暴露必要工具及少量元工具：search_capabilities、describe_capability、activate_capability、read_skill、search_knowledge、delegate、request_installation、request_approval。检索已授权目录，按目标激活必要完整 Schema 到下一轮；工具数量增长后再引入语义检索/重排。市场中未安装能力只能被推荐，不直接执行；用户明确安装、连接与授予 scope 后再使用。Studio 创建应用时推荐已安装资产、解释缺失依赖、提供配置引导。Workflow 动态节点直接使用 schema 与 capabilityRef，无需每个 MCP 新建 Vue 组件。高风险操作服务端复核，不相信插件声明或 LLM 自批。

<a id="section-12"></a>

## 12. Workflow / Chatflow Studio

Vue Flow 负责画布交互，不负责后端执行。Workflow 是一次结构化任务；Chatflow 每条消息触发已发布的流程，可读写受限 session variables、流式 ANSWER 输出、等待用户补充。两者共用 DSL/编译器/节点目录/调度器，入口、会话与输出类型不同。复杂 Agent 作为一个节点，Workflow 亦可发布为 Agent Tool。

### 12.1 编辑器布局

![图 7：Studio 页面规划（规范化 SVG）](assets/studio.svg)

![图 8：此前生成的 Studio 概念图](assets/studio-concept.png)

生成图保留了配置卡、流程画布和右侧参数面板，但其一级菜单较多。最终导航按 §2.2 的 7 组收敛，Agent/Workflow 通过应用详情进入各自独立编辑页，不把全部配置挤在同一屏。RAG 相关配置包含检索任务类型、证据与原文、文件返回、检索策略、版本及评测；ACL 和引用真实性校验不可通过开关关闭。下图文字线框补充完整 Workflow 专注编辑模式。

```text
┌──────────────────────────────────────────────────────────────────────────┐
│ ← 应用 / 售后助手        草稿已保存   [环境：开发] [调试] [评测] [发布]  │
├────────────────┬─────────────────────────────────────┬──────────────────┤
│ 搜索节点       │  Vue Flow Canvas                    │ 参数配置          │
│ 模型与智能     │   [Start]                           │ 知识库：售后政策  │
│ 知识与记忆     │      ↓                              │ Query：@start.query│
│ 工具与连接器   │   [Intent Router]                   │ TopK：5           │
│ 数据处理       │    ↙          ↘                     │ 高级参数 ▸        │
│ 流程控制       │ [RAG]        [MCP Order]             │ 上游变量/示例     │
│ 人工交互       │    ↘          ↙                     │ 输入 Schema       │
│ 输出及子流程   │      [Merge] → [LLM] → [Answer]     │ 超时/失败策略     │
├────────────────┴─────────────────────────────────────┴──────────────────┤
│ 调试面板：节点状态 | Input JSON | Output JSON | Trace | Pin/Mock | 重试 │
└──────────────────────────────────────────────────────────────────────────┘
```

支持拖拽、缩放、MiniMap、节点搜索、复制粘贴、框选、撤销/重做、自动布局（可选）、草稿自动保存与并发修订检查。左侧节点分类、中央画布、右侧 Schema 配置、底部调试。变量选择器只展示当前路径可用的上游输出，拖拽字段生成引用；复杂对象可查看 JSON 路径及类型。错误定位到节点、端口或字段。节点的「可用」状态依模型能力、已安装工具、沙箱配置、环境授权而变化。

### 12.2 节点目录

保留 v1.0 的 42 种候选节点，并补齐会话输出、业务意图路由、业务状态及可复用 Prompt 等关键节点。下表共 50 种类型（42 个原始类型 + 8 个新增类型）；P0 指首批业务闭环，P1 指同一首个完整版本的后续增量。不是全部节点都需要独立实现：动态 Tool/MCP/HTTP 复用执行器，配置相近的节点共用服务，节点目录也可按需求分组。未具备执行环境的类型明确不可用，不放假节点。

| 分类 | 节点 type（建议） | 作用 | 批次 |
| --- | --- | --- | --- |
| 触发/输入 | `START` | 人工/API 运行入口，定义输入 Schema | P0 |
| 触发/输入 | `SCHEDULE_TRIGGER` | 定时创建 Run | P1 |
| 触发/输入 | `WEBHOOK_TRIGGER` | 签名鉴权的外部触发 | P1 |
| 触发/输入 | `FILE_INPUT` | 文件引用、类型及大小校验 | P0 |
| 触发/输入 | `USER_INPUT` | 等待补充文本/表单 | P0 |
| 模型与智能 | `LLM` | 文本/JSON 生成，选择模型/Prompt | P0 |
| 模型与智能 | `CLASSIFIER` | 意图分类并按枚举分支 | P0 |
| 模型与智能 | `PARAMETER_EXTRACTOR` | 结构化槽位提取，Schema 校验 | P0 |
| 模型与智能 | `AGENT` | 调用已发布 Agent，受限 ReAct | P0 |
| 模型与智能 | `PLAN_EXECUTE` | 生成/执行计划，必要时审批 | P1 |
| 模型与智能 | `MULTIMODAL` | 支持视觉能力的模型理解图片/文件 | P1 |
| 模型与智能 | `EVALUATOR` | 结果质量断言/LLM judge | P1 |
| 知识与记忆 | `KNOWLEDGE_RETRIEVAL` | 同一 RAG 检索节点支持 EVIDENCE / DOCUMENT / MIXED、检索 profile、查询预处理和子问题策略；输出 EvidencePack、FileRef、coverage、retrievalStatus | P0 |
| 知识与记忆 | `RERANK` | 对输入候选重排 | P1 |
| 知识与记忆 | `DOCUMENT_PARSE` | 文档解析输出结构化块/引用 | P1 |
| 知识与记忆 | `MEMORY_SEARCH` | 按 scope 召回历史事实 | P1 |
| 知识与记忆 | `MEMORY_WRITE` | 按授权保存记忆候选 | P1 |
| 知识与记忆 | `KNOWLEDGE_INGEST` | 创建异步入库任务并可等待 | P1 |
| 能力与集成 | `TOOL` | 调用注册工具 | P0 |
| 能力与集成 | `MCP_TOOL` | 调用安装实例及指定 Tool | P0 |
| 能力与集成 | `HTTP_REQUEST` | 受控 HTTP/API 调用 | P0 |
| 能力与集成 | `SQL_QUERY` | 只读授权数据源、参数化查询 | P1 |
| 能力与集成 | `SKILL` | 加载版本化技能，配合模型或执行器 | P1 |
| 能力与集成 | `SCRIPT` | 隔离执行 Python/JS，结构化 I/O | P1 |
| 能力与集成 | `SUB_WORKFLOW` | 运行已发布子流程 | P1 |
| 数据转换 | `VARIABLE_SET` | 定义/赋值作用域变量 | P0 |
| 数据转换 | `VARIABLE_MERGE` | 明确合并策略，禁止并发隐式覆盖 | P0 |
| 数据转换 | `TEMPLATE` | 模板渲染、文本拼接 | P0 |
| 数据转换 | `JSON_TRANSFORM` | JSONPath/声明式映射 | P0 |
| 数据转换 | `LIST_FILTER` | 列表过滤、切分、排序、聚合 | P1 |
| 控制流 | `IF_ELSE` | 确定性条件、true/false | P0 |
| 控制流 | `SWITCH` | 多分支、默认出口 | P0 |
| 控制流 | `PARALLEL` | 有界并行分支 | P1 |
| 控制流 | `JOIN` | ALL/ANY 明确等待策略 | P1 |
| 控制流 | `FOREACH` | 集合迭代子图，限制并发 | P1 |
| 控制流 | `LOOP` | 条件循环子图，最大次数 | P1 |
| 控制流 | `APPROVAL` | 持久化暂停，等待审批/拒绝 | P1 |
| 控制流 | `WAIT` | 到期或外部事件后恢复，不占线程 | P1 |
| 控制流 | `ASSERT` | 确定性表达式校验 | P0 |
| 交付 | `ARTIFACT` | 输出文件、报告或结构化结果 | P0 |
| 交付 | `NOTIFY` | 通过已授权通知工具发送消息 | P1 |
| 交付 | `END` | 指定输出 Schema 和返回变量 | P0 |
| 模型与智能 | `INTENT_ROUTER` | 复用已发布业务意图集、槽位与路由策略 | P0 |
| 模型与智能 | `PROMPT_TEMPLATE` | 渲染固定模板版本、变量映射与缺失校验 | P0 |
| 触发/输入 | `CHAT_START` | Chatflow 每轮消息、附件和 Session 入口 | P0 |
| 数据转换 | `SESSION_VARIABLE` | 受类型约束的会话变量读写 | P0 |
| 数据转换 | `DATA_TABLE` | 受 ACL 的轻量结构化业务记录读写 | P1 |
| 控制流 | `EVENT_WAIT` | 等待经过验证的事件回调、超时或恢复 | P1 |
| 交付 | `ANSWER` | Chatflow 流式消息、证据 ID 绑定及授权文件卡 | P0 |
| 能力与集成 | `OPENAPI_TOOL` | 调用从授权 OpenAPI 导入的动态工具 | P1 |

### 12.3 节点执行契约

NodeTypeDefinition：type、version、category、label、configSchema、inputPorts、outputPorts、executorKey、risk、availableCondition、defaultTimeout、retryPolicy。Dynamic nodes 从 CapabilityRegistry 获得 Schema 和安装实例；前端通过统一表单渲染。平台节点 Schema 版本与已发布图绑定。执行器返回 SUCCESS/FAIL/WAITING、结构化 output、激活的控制端口和产物引用；禁止返回不可序列化的 JVM 对象。节点只处理本身职责，运行状态由协调器持久化。

```json
{
  "schemaVersion": 1,
  "kind": "CHATFLOW",
  "nodes": [
    {"id": "start", "type": "CHAT_START", "typeVersion": 1},
    {"id": "intent", "type": "INTENT_ROUTER", "typeVersion": 1, "config": {"intentSetRef": "intent:support:v2", "query": {"ref": "input.query"}}},
    {"id": "knowledge", "type": "KNOWLEDGE_RETRIEVAL", "typeVersion": 1, "config": {"knowledgeRefs": ["kb:support"], "query": {"ref": "input.query"}, "mode": "MIXED", "profile": "STANDARD", "includeFileRefs": true, "finalTopK": 5}},
    {"id": "order", "type": "MCP_TOOL", "typeVersion": 1, "config": {"capabilityRef": "connection:orders:get-order:rev1", "arguments": {"orderId": {"ref": "node.intent.output.slots.orderId"}}}},
    {"id": "clarify", "type": "ANSWER", "typeVersion": 1, "config": {"text": "请提供订单编号或具体问题。"}},
    {"id": "merge", "type": "VARIABLE_MERGE", "typeVersion": 1, "config": {"policy": "SELECTED_BRANCH", "outputKey": "evidence"}},
    {"id": "llm", "type": "LLM", "typeVersion": 1, "config": {"modelRef": "model:default", "promptVersionRef": "prompt:support:v1", "variables": {"question": {"ref": "input.query"}, "evidence": {"ref": "node.merge.output.evidence"}}}},
    {"id": "answer", "type": "ANSWER", "typeVersion": 1, "config": {"text": {"ref": "node.llm.output.text"}, "citations": {"ref": "node.llm.output.citations"}}}
  ],
  "edges": [
    {"source": "start", "sourcePort": "next", "target": "intent", "targetPort": "in"},
    {"source": "intent", "sourcePort": "FAQ", "target": "knowledge", "targetPort": "in"},
    {"source": "intent", "sourcePort": "ORDER_QUERY", "target": "order", "targetPort": "in"},
    {"source": "intent", "sourcePort": "UNKNOWN", "target": "clarify", "targetPort": "in"},
    {"source": "knowledge", "sourcePort": "next", "target": "merge", "targetPort": "in", "mapping": {"evidence": {"ref": "node.knowledge.output.evidencePack"}}},
    {"source": "order", "sourcePort": "next", "target": "merge", "targetPort": "in", "mapping": {"evidence": {"ref": "node.order.output.result"}}},
    {"source": "merge", "sourcePort": "next", "target": "llm", "targetPort": "in"},
    {"source": "llm", "sourcePort": "next", "target": "answer", "targetPort": "in"}
  ]
}
```

例为拟议 DSL：LLM 节点输出引用候选，ANSWER 依据实际分支的已授权证据校验并绑定引用；文件通过 FileRef 传递，不把原始字节塞入普通变量。ORDER_QUERY 分支在既有工具输出映射中将可核验的受授权结果规范化为 LiveEvidence，并使用与知识分支一致的证据包外层契约（含 coverage/retrievalStatus）；不能将未经核验的普通结果直接作为原文证据，不伪造文档引用。LLM/ANSWER 根据证据状态处理部分失败或证据缺口，仅绑定实际提供的有效证据 ID。INTENT_ROUTER 在缺少订单号或未知意图时激活 UNKNOWN 分支；FAQ/ORDER_QUERY 为互斥分支，merge 取实际选中路径。具体节点端口和 mapping schema 在 S4 阶段技术评审锁定。ANSWER 在此为终止节点；若需中间流式消息，使用具有 next 端口的输出节点配置并验证可达终点。不要把示例当成已支持的可执行 API。

### 12.4 图调度与数据语义

平台 JSON DSL 通过节点注册中心和动态编译器映射 StateGraph/CompiledGraph；布局不进入执行协议，节点版本、配置 Schema、输入输出及端口需要校验。Graph 适配器不得泄露到跨域端口，复杂并行/嵌套/恢复先验证后开放。详见 [运行时设计 §5](Unified-Runtime-Design.md#5-动态-workflow-编译与执行)。

控制边决定执行时机，变量映射决定输入。发布时校验节点唯一、入口、可达出口、类型、端口、上游可用性、错误分支、循环与资源版本。顶层 DAG，循环和迭代使用显式 LOOP/FOREACH 子图；并行度、迭代次数、深度受限，每次迭代独立 execution path。分支未选节点标为 SKIPPED；互斥分支 merge 仅消费实际选中输出；并行 JOIN-ALL 等待全部实际激活分支，失败传播规则明确。JOIN-ANY 首批不启用，定义取消/忽略剩余分支语义和测试后开放。避免并行变量覆盖；聚合操作必须显式。表达式白名单只读取合法输入、变量、节点输出和产物引用，不允许任意 Java/JS/反射读取。

变量作用域：run.input/output、node.output、loop local、session、app/environment config、受授权 DataTable。Session 变量需类型及并发修订控制；同一会话并行 Run 默认排队，后续按独立状态隔离验证并发。DataTable 首版仅简单结构化记录和查询，不是低代码数据库平台；生产写入同样检查权限、幂等与审计。密钥独立 credentialRef，不进入普通变量。

节点超时、错误分支、有限重试、fallback、取消、等待及审批统一配置。WAIT/EVENT_WAIT/APPROVAL 持久化后释放线程，回调关联 waitToken、鉴权、幂等、超时，恢复重新检查权限。触发器统一提交 Run：手动/API、Webhook 签名、定时任务时区与触发键；不得因定时任务重复扫描重复执行。Chatflow 每轮只执行一次图；后端保存 session 状态，不把整段会话当长时间占用线程的任务。

### 12.5 调试与可维护性

单节点测试（提供 mock 上游变量）、部分图测试、全图 dry-run、Pin/Mock Data、输入/输出预览、运行时节点高亮、失败定位、版本 diff、只读回放。Pin data 仅限开发/测试，不进入生产发布。历史输入/输出回放必须重新检查当前访问权限；重新执行写操作须判断副作用及审批，不能以「从失败节点重试」绕过前序条件。允许从已验证 checkpoint 恢复；不安全时创建新 Run 或进入待核对状态。

自然语言生成 Workflow：模型根据已授权节点目录和 Schema 产生 DSL 草稿，先图/类型校验，再配置依赖、mock、运行评测并用户发布。将成功 Agent Run 转成 Workflow 候选时，先区分固定步骤、动态分支、参数化输入、异常和前置条件；不可简单照抄日志或临时值。

<a id="section-13"></a>

## 13. 任务工作空间与执行隔离

Task Workspace 是运行时一等能力，不等同于 Workspace（租户空间）。Run/Task 可分配临时文件目录、输入文件引用、代码仓库工作副本、Artifact 存储、受控脚本执行器和差异。典型工具：list/read/search files、write/patch files、run command、generate artifact、inspect diff。所有路径归一化并检查作用域；文件读写不越过工作区，链接、压缩包等路径逃逸防护。输出保存校验和、类型、大小、创建 Run、所属空间和授权。

脚本/代码/STDIO MCP 不在主 JVM 执行。受控临时容器或外部沙箱由宿主受信执行适配器创建，非 root、CPU/内存/进程/文件/时间限制、最小挂载、默认出站限制；不把 Docker socket 或宿主敏感目录暴露给不可信进程。部署需要决定安全的沙箱管理方式；没有可用隔离环境时脚本节点显示不可用，不以 Runtime.exec 直接执行用户输入作为降级。构建依赖通过允许的网络出口，测试日志、生成报告归档。工作区结束按保留策略清理，已发布产物单独保留；重启恢复需明确工作副本与持久化 checkpoint 的关系。仅用户授权的目标仓库和路径可修改。研发 Agent PR 操作与用户审批独立，不自动合并。

<a id="section-14"></a>

## 14. 评测、诊断、反馈与经验沉淀

### 14.1 评测融入应用生命周期

不是单独建一个打分页面。应用调试中可将本轮对话、检索、工具调用、失败案例加入评测集；用户维护 CSV/JSON/表单、标准答案、可接受结果、证据、预期工具、禁止动作和验收规则。评测运行使用同一生产逻辑，但固定数据集、版本、预算、测试环境/Mock，不对真实生产资源执行副作用。比较基线/候选，明确样本数、差异、异常、成本；LLM Judge 记录模型、Prompt 版本、评分理由，人工抽样校准，确定性断言优先。

| 对象 | 指标与验收 |
|---|---|
| Prompt | 约束保留、结构化输出通过率、任务正确率、Token、版本对比 |
| 输入补全 | 接受率、有效接受后撤销率、平均节省输入、P95、额外费用、未提交草稿泄露事件 |
| Intent | macro-F1、混淆矩阵、槽位准确、未知/错误路由、澄清率、误触发写操作 |
| RAG | Hit@K、Document/Evidence Recall@K、Precision@K、MRR/nDCG、子问题覆盖、候选到上下文保留率、Faithfulness、答案正确性、引用精度/定位、文件可用性、无答案、时效及 ACL（§10.8） |
| Rules | 作用域命中、路径匹配、冲突处理、Compact 后重装、规则遵守情况与程序化校验 |
| Agent | 实际任务完成率、验收通过、工具参数、无效调用、重规划、人工介入、成本 |
| Workflow | 分支/节点覆盖、Schema、状态恢复、重试/幂等、运行成功与延迟 |
| Skill / Plugin | 调用成功、相同任务增益、权限、升级兼容、版本回退 |

首版建立真实业务样本（研发知识、CI、售后问答、日报）。补全、Intent 采用离线真实中文样本和受控交互验证；模型自信分数未经校准不可作为事实判断。评测失败可直接定位运行 trace 和原始证据，不只展示平均分。应用发布门禁根据风险配置；禁止越权和未授权副作用为硬门禁，质量指标以实测基线及业务容忍度确定。

### 14.2 经验沉淀与可复用资产

![流程图 18：经验沉淀及回归](assets/flows/18-experience-feedback.svg)

[Mermaid 源文件](diagrams/18-experience-feedback.mmd)

从成功和失败任务提炼候选，保留 sourceRun、实际证据、适用条件、资源版本、失败原因、置信度、审核状态。事实与故障解决知识进 RAG；用户偏好进 Memory；可重复方法进 Skill；固定步骤进 Workflow；提示词改进进 Prompt 候选；成功/失败案例进 Evaluation。候选需确认/验证才能发布；失败方案不能标为成功，用户拒绝后不能自动恢复发布。源数据撤销/过期时检查派生知识有效性。默认不自动修改生产资产，不自训练模型权重。

### 14.3 Trace 与执行回放

Trace 按 runId / parentRunId / taskKey / nodePath / stepId 关联，记录版本、上下文来源/压缩、Intent 路由、模型请求和用量（脱敏）、RAG 各路召回、MCP 工具/结果、审批、任务与验收。运行详情从一次对话下钻到子 Agent、工具、模型、检索、图节点。UI 展示可解释行动与证据，不展示隐藏推理链。

Record Replay 只读查看历史；Mock Replay 复用已授权历史工具结果测试新 Prompt；Model Compare 同一固定输入比较模型；Safe Retry 仅在幂等或人工核对后实际执行外部操作。模型输出有随机性，回放不保证 bit-for-bit 相同。记录故障归因（知识缺失、解析/路由/召回/重排/上下文/生成/权限/外部工具），知识缺口聚类与人工补充，沉淀回归样本。

<a id="section-15"></a>

## 15. 数据、API、事件与状态

### 15.1 数据模型（逻辑表，非可执行 DDL）

PostgreSQL 建议 snake_case、UUID 主键、timestamptz UTC、JSONB 保存有明确 schemaVersion 的配置/快照，关键查询字段关系化。所有业务资源归属 workspace；运行身份由服务器解析，不直接信任客户端 workspaceId。使用 Flyway 增量迁移，按阶段评审 DDL、唯一约束、索引、删除与保留策略，不一次创建所有表。

| 域 | 建议表 | 关键约束/字段 |
|---|---|---|
| 账号与空间 | user_account, workspace, workspace_member | unique(workspace_id,user_id)，角色及状态 |
| 应用与交付 | application, application_release, environment, release_binding | 应用入口、发布 manifest、active release、环境连接映射、版本不可变 |
| 认证与资源 | api_key, credential, artifact, resource_grant | API Key 哈希、凭证密文与 keyRef、文件 checksum、作用域和授权 |
| 模型 | model_provider, model_definition, model_policy, usage_record | 协议/能力/模型参数、用量/价格版本/调用类型（completion/intent/agent/eval） |
| Prompt | prompt_definition, prompt_version | kind、variables schema、message template、baseVersion、unique(definition_id,version) |
| Prompt 优化 | prompt_optimization | base/candidate refs、目标、Diff、评测关联；不默认持久化 Client 未发送草稿 |
| Intent | intent_set, intent_set_version, intent_definition, route_policy, intent_trace | intent key、槽位 schema、路由目标、版本、决策与纠正 |
| Rules/Memory | rule_definition, rule_version, rule_binding, memory_item | scope、sourcePath/revision、glob、activation、enforcement、priority、digest；绑定版本；记忆有效期/删除 |
| Agent | agent_definition, agent_version | 模型/Prompt/Rule/Skill/MCP/知识引用与策略 |
| Workflow | workflow_definition, workflow_version, workflow_trigger | DSL、layout、kind、发布版本、触发时区/签名/去重 |
| Session | chat_session, chat_message, session_variable | message seq、消息 parts/refs、会话变量 revision、slotState 作为受类型约束的专用变量 |
| Run | agent_run, run_step, run_event, run_checkpoint, run_approval, execution_job | releaseId/draft revision、mode/strategy、parent、budget、attempt、event seq、lease、revision |
| 计划 | agent_plan, plan_version, plan_task, plan_dependency | stable task_key、验收及 DAG；执行状态归 run_step |
| 执行空间 | task_workspace | Run、根目录引用、状态、快照、清理期限 |
| 业务状态 | data_table, data_record | 简单业务 Schema、record key、授权与 revision（P1） |
| 知识 | knowledge_base, knowledge_source, knowledge_document, document_version, document_chunk, knowledge_index, knowledge_acl | 外部 ID/cursor；raw fileRef、IR ref/parseRevision；doc version、chunk source span、parent/neighbor refs、retrievalText/hash、enrichment/lexical revision、embeddingSpaceId、index generation/active pointer、ACL revision、有效期 |
| 知识配置 | ingestion_profile, retrieval_profile | 版本化来源/解析/切片/增强/模型及词表、查询预处理/路由/多通道/融合/重排/预算参数；初期可作为知识库配置版本 JSONB |
| 检索 | retrieval_trace, answer_reference | traceId、profile/词表 revision、授权范围摘要、RetrievalPlan、子查询/通道与排名、实际模型、retrievalStatus/coverage、evidence pack（可存文件引用）、文档/索引/解析版本、quote/locator、messageId/claimId/evidenceId、引用状态及保留期 |
| 扩展 | plugin_definition, plugin_version, plugin_review, plugin_installation, capability_definition, capability_grant | digest、Manifest、安装配置/credential、schemaRevision、授权与禁用状态 |
| Skill/MCP/Tool | skill_definition, skill_version, mcp_connection, tool_definition | Skill 包/资源、连接实例/协议/身份、工具 schema/risk |
| 评测 | evaluation_dataset, evaluation_dataset_version, evaluation_item, evaluation_run, evaluation_result | 固定样本和目标 release/资产版本、断言/指标、结果证据与费用 |
| 运营 | experience_candidate, feedback, knowledge_gap, audit_log | sourceRun、候选/审核、反馈归因、缺口、操作审计 |

表数量不是研发 KPI。小型逻辑资源可先使用同域版本 JSONB；例如 SlotState 复用 session_variable，prompt_optimization 可先由候选版本 metadata + eval run 表达。只有需要独立生命周期、查询和权限的对象才建独立表。唯一约束：run_event(run_id,seq)、run_step(run_id,path,attempt)、source_id+external_document_id、release_id+binding_key；执行队列索引(state,next_execute_at)及 workspace_id+状态/更新时间。向量按模型维度与索引策略隔离，不能假定所有模型维度相同。审批决策、发布指针、plan revision、job claim 使用 CAS 或短事务；大结果存对象存储，引用保留权限与校验和。

RAG 所有源文档版本的原文 FileRef 复用 platform 的 artifact/文件元数据；`document_chunk` 的向量和全文索引属于可重建数据，不是权威原文。`knowledge_index` 记录生效代、Embedding 模型及输入预处理版本，避免跨模型空间混检。文档级索引先复用 document_version 的名称/标题/摘要/元数据字段；无需为 DocumentHit 建表；业务词表、来源同步配置、辅助表示和检索计划优先放已有版本 JSONB / IR / trace，只有独立管理和规模查询确有必要时才拆表。EvidencePack/RuleSnapshot 可先保存于 trace/checkpoint 或受控对象存储；只有访问、审计、保留确有需求才拆独立表。`answer_reference` 必须能关联消息、结论、原始证据与文件版本，不能只记录当前 chunk ID。唯一约束建议 `(document_id,version)`、`(index_generation,chunk_key)`、`(message_id,citation_id)`，证据按 trace 作用域绑定。知识和规则均按空间隔离，外部撤权在授权修订更新后阻断。具体 DDL 在 S2/S1 分别评审，数据模型为设计不是已运行脚本。

### 15.2 REST API（拟议契约）

| API | 职责 |
|---|---|
| POST /api/v1/input-assistant/complete | 低延迟补全候选，draftRevision/range，取消与限流；无工具执行 |
| POST /api/v1/input-assistant/optimize | Client 原意优化候选，不发送、不自动持久化 |
| GET /api/v1/prompt-templates | 搜索允许的模板与变量定义 |
| POST /api/v1/prompts/render | 模板指定版本+类型校验，预览 |
| POST /api/v1/prompts/generate | 根据需求生成草稿 |
| POST /api/v1/prompts/{id}/optimize | 生成候选版本与 Diff，随后通过评测/发布 |
| /api/v1/prompts/{id}/versions | 版本列表、草稿、发布/回滚操作 |
| /api/v1/intent-sets | 意图、槽位、路由配置及版本 |
| POST /api/v1/intent-sets/{id}/test | 意图、槽位、路由测试，不执行业务工具 |
| /api/v1/applications | 列表、创建、草稿配置、自然语言生成、模板导入 |
| POST /api/v1/applications/{id}/releases | 依赖预检、评测门禁、发布 manifest |
| POST /api/v1/applications/{id}/rollback | 切换发布指针，审计记录 |
| GET /api/v1/client/applications | 当前用户有权使用的已发布应用与可用模式 |
| /api/v1/sessions | 会话历史、分支、归档、变量与附件 |
| POST /api/v1/runs | 统一执行入口，支持 target、mode、sessionId、input、idempotencyKey |
| GET /api/v1/runs/{id} | 状态、进度、计划、产物、摘要、权限检查 |
| GET /api/v1/runs/{id}/events | SSE，Last-Event-ID/afterSeq，历史+实时 |
| POST /api/v1/runs/{id}/cancel | 幂等取消请求 |
| POST /api/v1/runs/{id}/input | 补充参数、等待输入恢复 |
| POST /api/v1/runs/{id}/commands | 追加要求、暂停/继续（安全边界），记录 revision |
| POST /api/v1/runs/{id}/approvals/{approvalId}/decision | 审批/拒绝，expectedRevision、action digest |
| /api/v1/plans/{id}/versions | 新计划版本、依赖校验、审批 |
| /api/v1/agents, /api/v1/workflows | 定义、草稿、版本、发布、调试 |
| GET /api/v1/workflow/node-types | 节点 schema、端口、动态能力状态 |
| POST /api/v1/workflows/validate | 图、类型、引用、权限及依赖验证 |
| POST /api/v1/knowledge/search | EVIDENCE/DOCUMENT/MIXED；返回 EvidencePack（含 DocumentHit、FileRef、coverage、retrievalStatus、子问题覆盖和 traceId）；可指定获授权的 profile |
| POST /api/v1/knowledge/ask | 检索后可选生成，返回已校验 citations；生产调用经统一 Run |
| GET /api/v1/knowledge/traces/{id} | 授权查看原始/改写 Query、子问题、索引代、各通道候选、融合/重排、预算、最终证据与缺口 |
| GET /api/v1/knowledge/evidence/{id} | 解析已授权 evidence ref，返回原文定位、版本和引用状态 |
| GET /api/v1/files/{id}/preview | 鉴权原文预览与 locator 定位；不公开存储路径 |
| GET /api/v1/files/{id}/download | 独立下载授权，代理或短时限定链接 |
| POST /api/v1/rules/import | 解析受信任规则文件、预览作用域和未知字段，不自动启用 |
| POST /api/v1/rules/resolve-preview | 测试目标仓库/路径/任务的规则版本、命中和冲突 |
| /api/v1/rules/{id}/versions | 规则版本、绑定、发布及回滚 |
| /api/v1/knowledge/* | 文档/数据源/同步/入库/重建/检索 profile、词表、策略对比测试/引用 |
| /api/v1/models, /api/v1/memories, /api/v1/rules | 资产与配置维护 |
| /api/v1/marketplace/*, /api/v1/installations/* | 市场、审核、安装、授权、版本、启停 |
| /api/v1/mcp/connections/* | 连接、发现、测试与调试 |
| /api/v1/evaluations/*, /api/v1/experiences/* | 数据集、实验、候选、审核及发布 |
| POST /open/v1/apps/{id}/runs | 外部调用已发布应用，同一 Run/身份与配额 |

路径中的集合型 `/*` 仅表示领域 API 家族，具体 CRUD/Schema/分页在阶段评审确认。普通读、补全与优化不产生业务 Run；模型用量独立记录。所有生产执行必须经 RunCoordinator，前端不能直接调用内部执行器。

```json
{
  "applicationId": "app-engineering",
  "sessionId": "session-01",
  "requestedMode": "AUTO",
  "input": {"text": "帮我分析今天 CI 失败的原因", "attachments": [], "resourceRefs": []},
  "idempotencyKey": "client-message-01"
}
```

API 先解析权限和应用发布版本，必要时返回 WAITING_INPUT，决策记录 requestedMode/resolvedMode/strategy/targetReleaseId/routePolicyVersion。用户显式选择 PLAN 时不能由 AUTO 路由覆盖。幂等键按空间/调用主体/操作作用域校验，重复键且请求不同返回冲突，不重复创建 Run。

### 15.3 SSE 与 Run 生命周期

![流程图 19：运行状态与恢复](assets/flows/19-run-lifecycle.svg)

[Mermaid 源文件](diagrams/19-run-lifecycle.mmd)

计划生成成功不代表计划已执行；Plan 独立 DRAFT/APPROVED/SUPERSEDED 等状态。Agent/Workflow 运行中遇到写操作结果未知，进入 NEEDS_RECONCILIATION，不默认重试。取消完成仍可能存在已发出的外部副作用，UI 显示其状态/核对记录；取消不是事务回滚。

事件契约：runId、seq、type、timestamp、stepId、payload。关键类型：run.queued/started/status/finished/error、intent.resolved/clarification.required、message.delta/completed、plan.updated、task.started/completed、tool.requested/result、capability.activated、workflow.node.started/completed、approval.required/decided、input.required/received、artifact.created、knowledge.retrieved（traceId、retrievalStatus、coverage 及可授权的引用摘要）、citation.finalized、rule.resolved、rule.conflict、usage.updated。状态事件及最终消息持久化；token delta 可短期保留。SSE 断开后按 seq 回放、交接无间隙；客户端去重、最终状态以 GET 为准。事件内容按权限与字段白名单过滤，不包含隐藏思维链及凭证。输入补全使用轻量请求/可取消通道，不混入 Run SSE。

### 15.4 运行持久化与接口边界

数据库为 Run/Step/Job/Checkpoint 状态权威；若采用 Graph saver，明确图内部 checkpoint 归属及事务同步，禁止两个独立权威状态机。Run+Job 同事务创建；Worker 短事务领取 lease 与 fencing/revision，I/O 不持有长事务。状态更新检验租约；失联恢复从 checkpoint，已完成步骤不盲目重跑。外部写调用前持久化 intent 与 invocationKey，支持幂等键时复用；未知时先查询外部状态，无法确认进入核对。单实例可采用虚拟线程执行 I/O 加信号量/有界队列（不是无限并发）；长等待释放线程。停机停止领取、尽力保存、重启恢复。

示意端口（非框架 API）：

```java
interface InputAssistant {
    CompletionCandidate complete(CompletionRequest request, Principal principal);
    OptimizationCandidate optimize(OptimizationRequest request, Principal principal);
}
interface IntentService {
    IntentDecision classify(IntentRequest request, RunContext context);
}
interface PromptService {
    RenderedPrompt render(PromptVersionRef version, PromptVariables variables);
}
interface RunDispatcher {
    RunRef submit(RunCommand command);
    void cancel(RunRef run);
}
interface ModelGateway {
    ModelResult invoke(ModelRequest request, RunContext context);
}
interface CapabilityExecutor {
    InvocationResult execute(CapabilityInvocation invocation, RunContext context);
}
interface KnowledgeRetriever {
    EvidencePack search(RetrievalRequest request, Principal principal);
}
// Internal query plan and recall channel contracts; no new public engine.
interface QueryPreprocessor {
    RetrievalPlan prepare(PreparedRetrievalRequest request, AuthorizedScope scope);
}
interface RecallChannel {
    ChannelKind kind();
    List<RecallCandidate> recall(RecallQuery query, AuthorizedScope scope);
}
interface NodeExecutor {
    String type();
    NodeResult execute(NodeContext context);
}
```

端口类型和 package 在 S0/S1 锁定。IntentService 返回候选决策不直接执行；InputAssistant 不暴露 ToolCallbacks；PromptService 不持有权限策略实现。可复用 Spring Bean 装配，只有真实多实现扩展点抽象接口。所有上下文/凭证/权限来自服务端，不能从模型 JSON 直接构造高权限 Principal。

<a id="section-16"></a>

## 16. 安全、运维、部署及成本

### 16.1 必需边界与非目标

- 用户、空间、应用、发布、资源 ACL、工具 scope、Run 模式和实际动作审批取交集。Client 与 Studio 不以菜单隐藏代替鉴权；应用 API Key 哈希、作用域、过期与撤销；生产连接与开发调试隔离。
- Prompt/文件/RAG/MCP 返回均可能含不可信内容。区分数据与指令；不能让外部文本提升权限。仅授权能力进入工具列表，执行前再检查 Schema 和权限。未知风险操作请求确认或拒绝；审批绑定实际参数 digest 与版本。
- 未发送草稿隐私：补全/优化仅使用最少输入，默认不持久化正文，用户可关闭；外部模型数据传输按空间策略；日志不记录每次按键，不将候选自动沉淀。客户端缓存个人草稿需支持清空及切换空间隔离。
- 凭证加密、主密钥环境注入/Secret Store、连接级身份绑定；不写入 Prompt/市场包/SSE/导出配置，OAuth 刷新撤销由连接管理实现。
- 远程连接的 URL/重定向/DNS/IP/网络出口限制（SSRF）；HTTP/OpenAPI/MCP 调用按实际目标授权。脚本/STDIO 隔离、文件路径/压缩包检查、大小和资源限额。
- 知识检索前 ACL、撤权即时阻断输出；缓存、引用、历史消息、Trace、重放、下载权限检查。派生数据需来源和适用 scope。
- 运行预算（模型 Token/费用、工具/步骤数、并发、deadline、子任务深度）；补全/评测/入库与生产 Run 分池及配额，避免大量补全拖慢业务。限流与取消应传播，外部不可取消操作明确状态。

首版不建设自研 IAM、复杂策略 DSL、服务网格、分布式事务或独立安全微服务。安全措施直接围绕真实多用户、外部连接、用户输入与代码执行风险落实。

### 16.2 可观测与故障处理

| 情形 | 策略 |
|---|---|
| 补全模型超时或不支持 | 无建议；原输入、正常发送不受影响 |
| Intent 输出不合法/模糊 | 有限一次结构化修正或澄清；禁止猜测写操作 |
| 模型限流/超时 | 有限退避、同能力替代模型（需配置），不无限重试 |
| MCP 连接失败/Schema 改变 | 明确连接状态，暂停/重规划；禁止静默调用旧 schema |
| RAG 新索引失败 | 旧授权索引继续可用，重试失败阶段 |
| RAG 改写/通道/重排失败 | 保留原始 Query、硬过滤、可用通道和融合结果；返回实际 retrievalStatus、coverage 与缺口，不伪称全部成功 |
| 外部写结果未知 | 标记核对状态、查询结果或人工确认 |
| 节点执行失败 | 根据显式 error policy，保存输入输出、允许安全恢复 |
| 服务重启/SSE 断开 | 持久化恢复、seq 回放；断开不取消 |
| 取消及资源满 | 拒绝新任务/排队，停止可取消任务；未知外部操作不伪造撤销 |

指标：首 token/完整回答 P95、队列延迟、Run/Tool/Node 成功率、审批等待、未知写结果、模型错误、补全 P95/接受率、Intent 误路由、知识同步延迟、RAG 各阶段 P95/召回质量/零结果率/子问题覆盖/降级率/引用准确性、成功任务成本。用量按实际模型 usage（缺失标为估算）、价格版本、调用场景和应用/用户归属记录；不把预估费用当账单。审计保留必要元数据，全文/敏感日志默认关闭。根据真实业务测试设置 SLO、告警和容量，不捏造性能承诺。

### 16.3 部署拓扑

![流程图 20：单服务部署拓扑](assets/flows/20-deployment.svg)

[Mermaid 源文件](diagrams/20-deployment.mmd)

Compose 最小：后端镜像、PostgreSQL/pgvector、持久化目录、配置和 Secret；可选 Redis、MinIO、OCR 解析或沙箱适配环境。部署文档必须提供首次管理员初始化、默认示例应用、配置模型及测试连接、导入文档/Skill/MCP、启动/停止、日志、备份恢复和升级。后端单实例是首版部署选择，不代表支持高可用；需要 HA 时评审多实例任务租约、SSE、连接池与文件共享，不能直接宣称横向扩容。数据迁移前备份；应用 release 回滚不等于数据库 schema 回滚；生产不删除数据卷升级。

<a id="section-17"></a>

## 17. 差异化与产品商业策略

差异化不是单独拥有提示词模板、优化或节点市场，这些已有成熟产品实践。Dify 官方文档已说明 Prompt 生成/改进、变量插入和版本实验；n8n 文档展示数据映射和 Pin/Mock 调试。借鉴常见用户习惯，把差异化落在可验证任务的复用闭环，而不是声称这些功能市场首创。

| 创新 | 用户价值 | 首版实施边界 |
|---|---|---|
| Input Copilot | 不会写 Prompt 的用户也能准确表达需求 | 补全、模板、优化、缺失信息提示；不自动发送 |
| Application Copilot | 由自然语言生成可调试应用 | 候选配置 + 依赖检查 + 测试；用户发布 |
| Capability Copilot | 推荐已安装能力、定位缺失连接 | 推荐/授权引导；不自动扩权 |
| Plan → Agent → Workflow | 将探索成功的任务固化为重复流程 | 生成可编辑草稿；参数/分支/异常/回归校验 |
| Context Inspector | 解释为什么模型未使用知识、技能或工具 | 来源/版本/预算/裁剪，权限过滤 |
| Experience → Skill / Prompt | 经验复用、减少重复工作 | 候选与 Diff、回归、授权发布 |
| Safe Replay | 复用历史工具结果比较模型与提示词 | 测试数据或授权记录，不触发真实写操作 |

社区版/专业版/企业版为商业假设：核心 Agent/Workflow/RAG/Skill/MCP/Prompt/Intent 可用，不通过人为破坏基础体验强制付费；企业可为 SSO、私有精选市场、高级协作、审计与治理、私有模型、部署和服务支持付费。首版只实现功能授权、用量和配额，不开发支付/插件分成。用研发与 IT 团队真实试用验证首次使用成本、应用复用、业务成功率与运维负担，再决定商业分层；无客户访谈/实测前不承诺市场份额或付费意愿。

<a id="section-18"></a>

## 18. 分期研发与验收

1.0.0 是当前产品版本，核心域都在这一版内。S0–S6 只表示这一版内部的实施顺序，不另立产品版本；完成状态以根目录 [ROADMAP.md](../../ROADMAP.md) 为准。每阶段前技术评审该阶段表结构、接口、图与验收；通过后实施。每个 issue 对应一个 PR，局部编译/测试尽量早跑，合并前通过全量 CI。以下任务是建议拆分。

| 阶段 | 研发包（稳定编号） | 可交付业务闭环 |
|---|---|---|
| S0 验证基座 | AP-01 BOM/JDK/Maven 模块；AP-02 Spring AI Tool Calling/Graph/恢复 spike；AP-03 Vue Flow/编辑器/中文 IME；AP-04 pgvector/模型/MCP/隔离 spike | 实际编译与最小运行，选唯一 Runtime 路径，确定协议及沙箱边界 |
| S1 第一个应用 | AP-05 登录空间权限；AP-06 模型/用量；AP-07 Application/Release；AP-08 Session/Run/SSE；AP-09 Prompt 模板/变量；AP-10 Context/Memory；AP-46 Rules 文件适配/作用域/版本/冲突；AP-11 AI Client/Studio；AP-12 输入助手/优化；AP-13 Intent/Slot/测试 | 用户配置模型、创建发布一个助手，通过 Client 模式选择、模板和补全完成对话，路由清楚 |
| S2 知识与工具 | AP-14 RAG 数据源/解析；AP-15 增量索引/ACL；AP-16 检索融合/Trace；AP-47 IR/多格式位置映射；AP-48 文档级与证据级召回/覆盖；AP-49 Citation/FileRef/原文预览下载；AP-50 RAG 专项基线与权限/版本回归；AP-53 多源适配/增量对账；AP-54 入库结构增强/中文词法与多表示；AP-55 QueryPreprocessor/词表/过滤校验；AP-56 多通道召回/分组融合与 ANN 调优；AP-57 复杂问题拆解/有界补查；AP-58 证据组装/生成前状态；AP-17 ToolExecutor；AP-18 Skill；AP-19 MCP/连接测试；AP-20 精选安装/Capability Registry；AP-21 ReAct | 发布证据优先知识专家：文件查询/原文定位/下载、跨版本问答、证据可核验、更新与撤权通过回归；加载 Skill、调用真实只读 MCP；无需重启 |
| S3 规划与执行 | AP-22 Auto/Plan/Todo；AP-23 DAG/Verifier/Replan；AP-24 审批/等待/取消/恢复；AP-25 Task Workspace/Artifact/Sandbox；AP-26 Multi-Agent；AP-27 Client 任务面板 | 用户从计划确认到真实执行、阶段交付、重启恢复，不重复副作用 |
| S4 Workflow Studio | AP-28 DSL/Schema/节点 registry；AP-29 图调度/变量/分支；AP-30 核心模型知识意图工具节点；AP-51 EvidencePack/FileRef 与 ANSWER 引用变量联动；AP-31 Vue Flow 编辑/调试；AP-32 Chatflow/session/ANSWER；AP-33 子流程/循环/并行/审批/脚本；AP-34 Trigger/Pin/Mock/DataTable | 客服 Chatflow 与定时报告实际执行、变量映射、可定位失败、支持动态 MCP 节点 |
| S5 质量与生态 | AP-35 评测集/指标；AP-36 Prompt/Intent/RAG/Agent/Workflow 回归；AP-37 市场发布审核/安装升级；AP-38 经验候选/知识与 Skill；AP-39 应用和 Workflow 草稿生成；AP-40 Context Inspector/Replay；AP-52 RAG 失败归因/知识运营与版本比较；AP-59 RAG 消融实验/分场景回归；AP-60 知识来源及检索策略运营/质量闭环 | 失败案例成为测试；经验确认后复用；新插件安装即用；候选版本质量可比较 |
| S6 企业交付 | AP-41 环境/发布预检/回滚增强；AP-42 Web App/嵌入/API/MCP Server；AP-43 运营用量/权限/审计；AP-44 Compose/初始化/备份；AP-45 性能/故障/安全全量 CI | 新环境安装可用；应用有发布渠道、版本、权限及恢复方案；完成首个完整交付版本 |

依赖：S0→S1；S2 的知识与扩展可并行；S3 核心 Run/Tool 语义依赖 S1/S2；S4 的画布/Schema 可在 S2 开始并行，Agent 节点与审批恢复依赖 S3；RAG 的黄金评测集和权限/引用硬门禁在 S2（AP-50）即运行；AP-53~58 依赖 AP-14~16/AP-47~49 的基础契约，AP-54 与 AP-55 可并行，AP-56 在索引和查询契约稳定后完成，AP-57/58 基于召回与原文契约。AP-59/60 在 S5 扩充质量运营，S2 已必须用 B0~B5 对照验证实际收益；可选策略及非首批连接器以真实场景启用。不能等 S5 才验证。S5 的评测数据集/断言应从 S1 同步建立，S5 扩充完整产品功能。基础认证、授权、版本、测试和执行记录从对应功能首次上线即落实，不能等 S6 补安全。S4 中 AP-33/34 包括 P1 节点增量；首批可先实现 Start、LLM、RAG、Intent、Tool、数据映射、条件、Answer/End。模型及沙箱环境没验证则不启用相应节点，标记阻塞而非虚报完成。

### 18.1 业务验收清单

| ID | 场景 | 可验证标准 |
|---|---|---|
| AC01 | 双入口 | 同一登录从 Client 到 Studio；普通用户仅访问发布应用且无后台编辑权 |
| AC02 | Client 模式 | 用户显式 Chat/Plan/Agent，AUTO 可路由但不越权；Workflow 入口选择实际发布目标 |
| AC03 | 会话 | 历史搜索、分支、附件、引用、流式输出、停止；切换模式不丢草稿 |
| AC04 | 自动补全 | 中文 IME composition 不触发；旧请求结果被丢弃；Tab 接受、Esc 忽略；不自动发送 |
| AC05 | 补全隐私 | 关闭开关后无补全请求；未提交草稿不进入历史/记忆/常规日志；外发策略生效 |
| AC06 | 补全降级 | 模型超时/限流返回无建议，发送链路正常；独立用量统计 |
| AC07 | 模板 | 搜索模板、参数表单、必填校验、渲染预览与版本；无凭证渲染 |
| AC08 | Prompt 优化 | 原文保留、候选 Diff/撤销；改变约束提示；不自动修改生产提示词 |
| AC09 | Prompt 发布 | 两版本同评测集 A/B，显示退步案例/成本，发布与回滚生效 |
| AC10 | Intent | 自定义意图正反例、未知、相似标签测试；低可靠度澄清；显式模式优先 |
| AC11 | Slot | 多轮补齐订单号、纠正值、切换任务清理不相关槽位；写参数需确认 |
| AC12 | 路由权限 | 模型伪造 route/intent 不触发未发布/未授权应用、写工具或凭证 |
| AC13 | Model/Context | 模型动态维护无重启；能力可见；压缩后关键目标和完整 ToolCall 配对保留 |
| AC14 | Memory/Rules | 用户关闭/删除后不召回；跨空间隔离；规则不能提升权限 |
| AC15 | RAG 入库 | 文件/URL 解析与引用位置；重复向量复用；坏版本不替换旧索引 |
| AC16 | RAG 检索 | 权限和有效期过滤、混合与重排、引用；无充分证据明确缺失 |
| AC17 | ReAct | 多工具调用均有结果；失败有限调整；无进展和预算触发停止 |
| AC18 | Plan | 计划可编辑/批准、无环与验收；Plan 不执行业务写入；确认后另起 Agent Run |
| AC19 | 任务/子 Agent | 有界并行、共享预算、验收通过才成功，父取消传播、同资源写冲突受控 |
| AC20 | 审批/恢复 | 审批暂停释放线程，重启后恢复；拒绝不执行；外部写未知时核对 |
| AC21 | Skill | 仅目录加载、按需正文/资源；禁用即阻止；无隔离不执行脚本 |
| AC22 | MCP | 连接、发现、授权、真实调用、刷新/禁用；身份隔离与 Schema 变化处理 |
| AC23 | 市场 | 公共审核、安装配置、授权、升级、撤销；包无私人密钥，动态能力可用 |
| AC24 | Workflow 编辑 | 画布拖拽、Schema 配置、上游字段映射、草稿/发布隔离、错误定位 |
| AC25 | 图执行 | 互斥分支正确汇聚，循环有界，并行 ALL 与变量作用域；失败无死锁 |
| AC26 | Chatflow | 每轮运行，槽位/会话变量跨轮保持，ANSWER 可流式输出且不混入其他会话 |
| AC27 | Workflow 调试 | Pin/Mock/部分执行仅测试，生产不用 mock；安全恢复需验证写操作 |
| AC28 | 触发与等待 | 定时/Webhook 去重；事件签名与 wait token 校验；超时和取消明确 |
| AC29 | Workspace/Sandbox | 任务文件与产物可下载；拒绝路径逃逸；隔离限制和清理验证 |
| AC30 | 评测与经验 | 用户维护评测集、比较版本；从运行提取候选，经确认回归后发布资产 |
| AC31 | 应用发布 | 预检依赖与环境；草稿修改不影响生产；回滚后新 Run 取旧发布版本 |
| AC32 | OpenAPI/MCP Server | 授权应用发布与调用，scope/撤销生效；身份和状态与 Client 一致 |
| AC33 | 故障与部署 | 模型限流、SSE 断开、外部网络、排队满、重启、备份恢复；实际测量 P95/成本 |
| AC34 | 端到端研发 | Client 选研发专家→优化 Prompt→Plan→RAG/Skill/MCP→批准执行→验证→产物→评测/经验候选 |
| AC35 | 端到端自动化 | 同一能力体系构建客服 Chatflow（分类/槽位/知识/订单/回答）和日报 Workflow（定时/查询/报告） |
| AC36 | 资产生成 | 自然语言生成应用/Workflow 草稿，依赖检查、图校验、测试，不能直接自动发布 |
| AC37 | 规则兼容 | AGENTS.md/AGENT.md、CLAUDE.md/CLOUD.md、MDC 导入；未知字段提示；同目录别名不重复加载 |
| AC38 | 目录与仓库规则 | 两个仓库及嵌套目录按作用域命中，强制约束不能被普通规则或新聊天解除；冲突展示 |
| AC39 | 规则与上下文 | Compact、暂停恢复、切换文件路径后重新解析规则；版本固定，撤权生效；非可信 RAG 文档不提升为规则 |
| AC40 | 文档级查找 | 文件名/标题/路径、版本、状态过滤；用户明确找文件时返回实际文件卡，纯关键词不调用 Embedding |
| AC41 | 证据级召回 | 两种以上召回通道、RRF 和 Rerank，验证重排前候选数及子问题覆盖；无答案、部分证据、冲突均明确 |
| AC42 | 引用定位 | PDF 页码、DOCX 段落、XLSX 单元格、MD 行号抽样比对原文；未知位置不伪造；原文与解析版本关联 |
| AC43 | 引用绑定 | 模型构造不存在 evidenceId 被拒绝；有效 ID 可点击；证据不支持结论的样本计入语义评测，不伪称验证成功 |
| AC44 | 文件返回 | relatedFiles 与已用 citations 区分；预览、下载、再次 @ 引用、Workflow 文件变量真实可用；非法路径不返回 |
| AC45 | 数据更新 | 原文不变复用向量，修改后原子发布；删除/ACL 变化和源同步故障不暴露旧内容；旧版引用依权限和保留策略定位 |
| AC46 | 附件 | 临时上传只在授权会话内可检索；明确入库后才成为共享知识；跨会话/空间和已删除附件不可见 |
| AC47 | RAG 业务质量 | 黄金集覆盖真实事实、文件搜索、版本冲突、表格、无答案、越权；生成和评测走同一检索契约，报告分场景退化 |
| AC48 | 运行联动 | Agent、Workflow、Client/API 共用证据契约；文档证据和实时工具观察明确区别；引用快照与权限、文件版本可追溯 |

| AC49 | 多渠道入库 | 文件/URL 与一种真实外部连接器通过增量新增、修改、删除、重复游标、分页故障与 ACL 同步；半次扫描不误删文档 |
| AC50 | 知识增强 | 标题/章节/表格/代码结构、短关键片段、业务词表及辅助索引可检索；原文与生成内容分离；增强版本变化正确重建 |
| AC51 | 查询预处理 | 多轮指代、中文别名、精确错误码、否定、版本日期、显式 @ 范围正确；改写失败保留原始问题；禁止未知字段和擅自放宽硬约束 |
| AC52 | 多渠道召回 | 向量/词法/精确/FAQ/文档索引按意图选择；同一语义通道多改写不重复加权；文件和证据分别融合，不混用分数 |
| AC53 | ANN 与重排 | 用授权精确向量结果作为 ANN 对照；强过滤下候选不足可有限扫描或精确搜索；正确证据在 Rerank 前后可追踪，不降低 ACL |
| AC54 | 复杂问题 | 至少覆盖对比、条件+例外、依赖多跳三个真实样本；必需子问题有独立证据，依赖仅用已核验事实，缺失标记部分 |
| AC55 | 有界补查 | 指定子问题缺失后仅在原授权范围补查；无进展/预算耗尽/取消正常停止；并发总预算不超额 |
| AC56 | 生成前上下文 | 重复证据合并、父子原文扩展、例外及表头保留、每子问题 Token 分配；最终裁剪缺关键证据时状态降级，引用只关联实际可核验证据 |
| AC57 | 故障状态 | Embedding/Rerank/外部来源故障可按策略降级；区分 SUCCESS/PARTIAL_FAILURE/FAILED 与 coverage；无证据不编造，权限核对失败不泄露 |
| AC58 | 指标与实验 | 固定真实黄金集和留出集，对 B0~B5 逐项比较 Hit/Recall/Precision、子问题覆盖、答案与引用及成本/P95；报告候选到上下文保留率和分场景退化 |
| AC59 | 运营闭环 | Studio 由失败回答追溯原问题、改写、通道和原文；加入评测、补知识/改策略、回归后确认发布；无权主体不能查看其他用户 Trace |
| AC60 | 发布和运行一致性 | 同一 profile/词表/索引代契约贯穿 Client、Agent、Workflow、API 和评测；应用回滚与索引代选择可验证，撤权资料不会复活 |

测试分层：纯 Java 状态机、RAG 预处理/查询计划/分通道融合/证据预算、RRF、规则适配与路径优先级、原文位置映射、变量 Schema、模板渲染、Intent 规则、预算；前端组件和 E2E 验证 IME/过期响应/键盘/模式/变量映射；Spring 组件验证装配、权限、API/SSE；PostgreSQL 容器集成验证租约、回滚、索引发布；真实模型/MCP 使用测试环境 smoke test；沙箱做边界、取消、资源和路径测试；真实业务样本及用户试用验证易用性。发布前执行全量 CI 并记录证据，缺少真实依赖的测试明确未验证，不能用 mock 成功代替生产可用。

<a id="section-19"></a>

## 19. 技术决策、边界及参考

| 决策 | 当前建议 | 需验证 |
|---|---|---|
| 单服务/多模块 | 8 个后端模块，两个前端布局，一个业务进程 | 模块依赖与真实启动装配 |
| 客户端 | 首版 Web Client，不额外原生桌面工程 | 移动端/中文 IME/键盘体验；是否需要本机能力 |
| Model framework | Spring Boot 3/Spring AI 1.x/兼容 Alibaba 1.x | BOM、安全维护、流式 Tool Calling、真实模型和 MCP 兼容；禁止混用 2.x 示例 API |
| Workflow runtime | 优先验证 Graph；不满足则限制拓扑或评审替代调度 | 持久化暂停恢复、分支合并、动态工具、子图、取消 |
| Prompt/Intent | 简单规则与 LLM 结构化输出，低成本补全 | 中文、真实业务样本、阈值、延迟成本和隐私政策 |
| RAG | 独立知识模块，pgvector+FTS，证据/文件双粒度、双 Pipeline、多源同步、检索预处理/多通道/复杂问题、原子发布与引用校验 | 中文检索质量、原文 locator、向量维度、容量、复杂解析、检索消融实验、真实黄金集和分场景成本 |
| Rules | AGENTS.md/CLAUDE.md 标准文件与 AGENT.md/CLOUD.md 自定义兼容，统一作用域 | 目录匹配、多仓库、规则冲突、导入兼容范围与 CLOUD.md 的团队自定义语义 |
| Sandbox | 受控临时隔离执行，无法隔离则禁用 | 具体宿主/容器安全方案、网络和资源限制 |
| 企业身份/商业 | workspace 基础授权与配额，SSO/License 后评审 | 客户需求、合规、价格和运维成本 |

参考依据：本次上传的 `Agent-Platform-V2.1.zip` 内完整 Markdown 及 8 张原有附图为修订基准；此前设计稿、评审与概念图仅作上下文。外部公开参考（用于提取成熟交互和框架能力，不表示本项目已实现或竞品实操测试）：

- Dify Chatbot 官方文档仓库（提示词生成/改进、变量）：https://github.com/langgenius/dify-docs/blob/main/en/cloud/use-dify/build/chatbot.mdx
- Dify Agent 官方文档仓库：https://github.com/langgenius/dify-docs/blob/main/en/self-host/use-dify/build/agent.mdx
- Dify Workflow 与 Chatflow 介绍：https://www.dify.ai/blog/dify-ai-workflow
- n8n 数据映射：https://docs.n8n.io/data/data-mapping/data-mapping-ui/
- n8n Pin/Mock 调试：https://github.com/n8n-io/n8n-docs/blob/main/docs/build/work-with-data/pin-and-mock-data.md
- Spring AI Prompt 与模板：https://docs.spring.io/spring-ai/reference/api/prompt.html
- Spring AI Tool Calling：https://docs.spring.io/spring-ai/reference/api/tools.html
- Spring AI Structured Output：https://docs.spring.io/spring-ai/reference/api/structured-output.html
- Spring AI Alibaba 1.x 文档（继承 v1.0 技术参考，具体版本在 S0 复核）：https://www.java2ai.com/docs/1.x/quick-start/
- Vue Flow 自定义节点（S0 锁定版本）：https://vueflow.dev/examples/nodes/custom-node
- AGENTS.md 公开格式：https://agents.md/
- Claude Code 项目指令：https://code.claude.com/docs/en/how-claude-code-works
- Cursor Rules 与 Skills：https://cursor.com/blog/agent-best-practices
- Azure AI Search RAG/混合检索：https://learn.microsoft.com/en-us/azure/search/retrieval-augmented-generation-overview
- Spring AI RAG 的 Query Transformer、MultiQueryExpander（仅参考组件概念，实际版本由 S0 验证）：https://docs.spring.io/spring-ai/reference/api/retrieval-augmented-generation.html
- Anthropic Contextual Retrieval（上下文增强、词法与向量、重排组合；实验效果不直接移植为本项目指标）：https://www.anthropic.com/research/contextual-retrieval
- Azure AI Search RRF 排名融合：https://learn.microsoft.com/en-us/azure/search/hybrid-search-ranking
- Azure 架构中心检索阶段（候选、重排、截断与调优）：https://learn.microsoft.com/en-us/azure/architecture/ai-ml/guide/rag/rag-information-retrieval
- Azure 结构感知切片：https://learn.microsoft.com/en-us/azure/search/search-how-to-semantic-chunking
- AWS Bedrock 数据源增量同步：https://docs.aws.amazon.com/bedrock/latest/userguide/kb-data-source-sync-ingest.html
- pgvector 官方过滤、ANN、迭代扫描说明：https://github.com/pgvector/pgvector
- Agent Skills 格式：https://agentskills.io/specification
- MCP 官方 Registry：https://github.com/modelcontextprotocol/registry
- LightBot（参考 Java 模块化单体、RAG/Agent/Workflow，不直接假定功能可移植）：https://github.com/finch04/LightBot

本文保留 4 张生成式 PNG 概念附件和规范化 SVG；1.0.0 的 RAG 图与全部流程图使用可维护的静态矢量 SVG 并附 Mermaid 源文件。SVG 为独立矢量绘制，不将 PNG 包装成 SVG 冒充矢量图。本文为设计评审基线；实际源码、界面、构建与联调状态以仓库 README、CI 和阶段验收记录为准。具体数据库 DDL、框架补丁、模型/连接器支持矩阵、NodeExecutor 实现、容量 SLO、企业身份和原生桌面能力均为阶段评审决策，不在本稿伪装成已验证事实。首版目标是可靠可用的完整业务闭环，而非以 50 个节点或 60 个任务的数量宣称成熟度。
