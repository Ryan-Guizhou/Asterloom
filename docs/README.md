# Asterloom 设计总览与需求复核

**评审结论**　五版路线覆盖产品主线。工程已按单服务和 17 个非聚合模块重组，当前仍是可启动骨架。业务用例尚未实现或验收。身份集成、真实模型、外部连接器和长任务恢复需要完成下列实测才能确认可交付。

[总体架构与公共协议](ARCHITECTURE.md) · [参考源码及选型证据](RESEARCH.md) · [路线图](../ROADMAP.md) · [历史迁移与升级风险](ARCHITECTURE.md#section-8)

## 按版本开发

每版只维护一份正文、一个增量数据库设计和一份主接口契约。正文按场景给出阶段、执行与状态图、配置示例、任务、故障断言、部署与验收。配套 CRUD、SSE、授权和工程规则统一在总体架构中。

| 版本与正文 | 主要交付 | 任务 | 数据契约 | 主接口 |
|---|---|---:|---|---|
| [1.0 Foundation](versions/v1.0.0/README.md) | Agent、用户与空间、文件治理、自研 RAGFlow 双画布 | 0/66 | [SQL](versions/v1.0.0/database.sql) | [OpenAPI](versions/v1.0.0/openapi.json) |
| [1.1 AgentFlow](versions/v1.1.0/README.md) | 可视化工作流、Prompt、上下文、多模态、Java SDK | 0/33 | [SQL](versions/v1.1.0/database.sql) | [OpenAPI](versions/v1.1.0/openapi.json) |
| [1.2 Ecosystem](versions/v1.2.0/README.md) | Skill 与 MCP 双市场、插件、钉钉、连接器 | 0/30 | [SQL](versions/v1.2.0/database.sql) | [OpenAPI](versions/v1.2.0/openapi.json) |
| [1.3 Autonomous](versions/v1.3.0/README.md) | 智能路由、规划、委派、记忆、人工接管与恢复 | 0/27 | [SQL](versions/v1.3.0/database.sql) | [OpenAPI](versions/v1.3.0/openapi.json) |
| [1.4 Intelligence](versions/v1.4.0/README.md) | 质量评测、经验复用、观测与企业 SSO | 0/27 | [SQL](versions/v1.4.0/database.sql) | [OpenAPI](versions/v1.4.0/openapi.json) |

## 按最初目标检查差距

| 产品预想 | 设计裁决与验收入口 | 仍需实测 |
|---|---|---|
| 一个后端进程，模型框架可替换 | [模块边界](ARCHITECTURE.md#section-4)集中装配，Spring AI Alibaba 优先，AgentScope 仅对照补缺 | 当前仅验证装配和启动；真实 Graph 恢复、工具调用等须跑 S0 |
| 管理员、普通用户与多空间 | [空间授权](ARCHITECTURE.md#section-7)与[资源引用](versions/v1.0.0/README.md#grant)分离，协作不会自动共享私聊和个人凭证 | 交叉账号、异步任务、向量检索、下载和 SSE 撤权 |
| 1.0 即交付可信知识链路 | [双 Pipeline](versions/v1.0.0/README.md#save-pipeline)覆盖解析、清洗、原文、召回、发布回滚，纯检索不强制生成调用 | 中文召回、表格和代码保真、真实 OCR、向量空间变化 |
| 暂存区、病毒和知识投毒 | [安全晋升](versions/v1.0.0/README.md#scan-file)和[清理](versions/v1.0.0/README.md#sweep)分两步，未扫不能读，未知删除结果先核对 | 生产扫描器、断电、重复清理与晋升竞争 |
| Dify 式丰富节点 | [AgentFlow](versions/v1.1.0/README.md#publish-flow)就是可视化 Workflow，Agent 与子图可嵌套，ChatFlow 是会话模式 | 同一图的会话隔离、父子审批、跨版本循环检测 |
| 像 Codex 一样审阅和接续任务 | [计划](versions/v1.3.0/README.md#plan)、[追加要求](versions/v1.3.0/README.md#steer)和[恢复](versions/v1.3.0/README.md#resume)分开处理 | 确认后进程重启、结果未知、并行分支不重做 |
| 直接连接钉钉现有能力 | [连接](versions/v1.2.0/README.md#connect)优先官方服务，按实际发现和账号权限生成动作，安装和使用分别授权 | 需目标组织真实授权，不能预先承诺所有动作均可用 |
| 模型分组与多模态 | [模型登记](versions/v1.0.0/README.md#deploy-model)按 Chat、Embedding、Rerank、Image、OCR、ASR、TTS 独立探测，VLM 增强在 1.1 | 验证模型输入格式、真实计量和首包后中断 |
| 质量与企业集成 | [对比实验](versions/v1.4.0/README.md#experiment)、[经验](versions/v1.4.0/README.md#propose-experience)、[单点登录](versions/v1.4.0/README.md#bind-identity) | 评测不能自动发布或按分数拦截。Peach 主体、外部组织映射及失效行为需联调 |

## 研发交接

1. 阅读 [AGENTS](../AGENTS.md)、[总体架构](ARCHITECTURE.md)和对应版本。当前为设计评审及模块骨架调整，业务研发另行确认。
2. 从 V100-BASELINE-001 开始，先核对已有 Flyway 历史。后续版本基于前版已验收的数据和协议。每项 001 为契约、002 为实现、003 为联调，按 S0～S8 跟踪。遇到阻塞在任务下记录原因及可恢复条件。
3. 数据库设计按版本累积。表、字段和显式索引使用 PostgreSQL COMMENT ON 持久化中文注释。正式迁移前必须核对历史、外键、回填、权限和索引计划。主命令 OpenAPI 加公共协议共同定义范围，扩展的动态 Schema 以授权服务实测为准。
4. 在版本正文勾选任务并附脱敏测试证据。阶段结束记录提交、未完成回执和下一任务。用户签收后更新路线图、版本正文与 [CHANGELOG](../CHANGELOG.md)，同步双语 README 和 QUICKSTART。

## 本次验证边界

默认 Maven 构建和包含 graph-spike、document-parsers、dashscope-spike、auth-spike、web-assets 的联合构建通过。使用已有前端 dist，未修改或重建前端。现有健康检查仅证明启动。尚未执行真实数据库迁移、模型调用、外部写操作及业务验收。旧设计和原始根文档可从 Git 提交 `f15bfa6` 查阅。
