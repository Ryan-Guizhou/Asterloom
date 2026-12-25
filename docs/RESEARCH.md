# 参考工程与技术验证

[设计导航](README.md) · [技术决策](ARCHITECTURE.md)

内容基于列出的源码或公开资料，未复制第三方代码。审查范围限所列路径，运行兼容性和完整许可清单留待对应版本 S0 核定。

## AgentScope · 取证与设计取舍



[Java 主仓库](https://github.com/agentscope-ai/agentscope-java) · Apache-2.0。main 的 [ReActAgent](https://github.com/agentscope-ai/agentscope-java/blob/main/agentscope-core/src/main/java/io/agentscope/core/ReActAgent.java) 文件 blob ed62b00132364e47ffd19f2cb3770c6d7e8c019e，不当作固定发行版。入口涉及 RuntimeContext、ThreadJournal、AgentBase 与中间件，资源关闭需要纳入取消测试。

在 1.3 S0 将相同消息和确定工具替身交给候选框架，比较交接、取消、并发额度、超时回收、审批恢复和传递依赖。平台拥有父子记录、记忆及审计，不从框架线程日志推定业务成功。只有出现可复现的能力缺口且替代方案通过所有授权测试，才提交采用建议，不能叠加第二个 ReAct 循环。

## Dify · 取证与设计取舍



[执行协调器](https://github.com/langgenius/dify/blob/08a0c35ed107b59bcab589e9bef4e2e77f081825/api/core/app/apps/execution_coordinator.py) · 08a0c35ed107b59bcab589e9bef4e2e77f081825。源码中 AppExecutionCoordinator 处理 attempt、暂停、终态、监听器关闭和取消。借鉴交互时需要区分 HTTP 断开、任务暂停与主动取消。Asterloom 用持久化事件衔接，不依赖 Redis 取消标记。

[工具说明](https://docs.dify.ai/en/cloud/use-dify/workspace/tools) 提醒流程作为工具时需验证含人工等待的链路。Asterloom 子流程向父任务返回可等待的子 Run 句柄，不能阻塞工作线程。以子流程暂停、过期和父任务取消测试。遵循[上游许可边界](https://github.com/langgenius/dify/blob/main/LICENSE)，只参考行为，独立实现 DSL、节点及 UI。

## Peach-Cloud · 取证与设计取舍



[项目](https://github.com/Ryan-Guizhou/peach-cloud) · 本地 HEAD 560363506a7e39265333588bf182b39943362f5c。按本地 .codex/rules/06-layered-java-style.md 分离 DO、QO、DTO、VO，保留 XML 参数和 namespace 对应关系。不绑定 PeachDO 或 PeachDao 二进制。许可证未核定，不复制实现。

peach-component/peach-storage 的 StorageProviderRegistry 提供按名与按类型查找；提供方包括 Local、MinIO、S3 与多家云。peach-fileservice 以 CloudStorageInstanceDO 与管理服务分离实例和浏览操作。目标 file_store 只存引用和非敏感配置。运行时按 store_id 解析历史对象，切换默认提供方不改变旧文件归属。

peach-scheduler 的 QuartzSchedulingProvider 与 peach-scheduled 中 SchedulerRetryRecoveryService、SchedulerReconciler 分工。后者涉及任务定义、执行及处理尝试。Asterloom 用唯一触发键、租约与 fence 代替远程派发。以抢占、重复触发和服务重启验证。peach-auth 存在组织与角色模型，后续仅做 issuer/subject 和显式空间映射。

## Protocols · 取证与设计取舍



[Agent Skills](https://agentskills.io/specification) 约束 SKILL.md 头部、正文及可选目录。Asterloom 扩展清单单独存放。安装以版本摘要记录，脚本执行另行授权。测试标准技能无扩展清单时能识别，正文不可自动取得工具权限。

[MCP 2025-11-25](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports) 为互操作目标，按版本协商传输。在 [钉钉能力目录](https://open.dingtalk.com/orgapp) 发现在目标账号可用的工具，授权后逐项探测与映射，避免硬编码供应商工具名。没有目标账号实测，不承诺某个租户必然能访问日志或群消息。

[Codex](https://openai.com/index/introducing-the-codex-app/) 和 [Cursor](https://cursor.com/blog/plan-mode) 只提供产品交互证据。任务线程、审阅面板和计划编辑体现在 Client，恢复状态、调度器、审批及数据表均为本项目独立设计。

## Ragent · 取证与设计取舍



[主仓库](https://github.com/nageoffer/ragent) · main 取样 cee9e00bdc7f046777a1d4f7174286b00ef6640a，Apache-2.0。[POM](https://github.com/nageoffer/ragent/blob/cee9e00bdc7f046777a1d4f7174286b00ef6640a/pom.xml) 将 framework、infra-ai、system、rag、agent、bootstrap、mcp-server 分开。Asterloom 按此区分模型基础能力和入口，保留统一 server。

[IngestionNode](https://github.com/nageoffer/ragent/blob/cee9e00bdc7f046777a1d4f7174286b00ef6640a/rag/src/main/java/com/nageoffer/ai/ragent/ingestion/node/IngestionNode.java) 用节点类型、上下文及配置产生 NodeResult。Asterloom 另外绑定文档版本、批次、清洗映射和重试记录，不跨重试复用可变上下文。[多路检索](https://github.com/nageoffer/ragent/blob/cee9e00bdc7f046777a1d4f7174286b00ef6640a/rag/src/main/java/com/nageoffer/ai/ragent/rag/core/retrieval/MultiChannelRetrievalEngine.java) 注入范围解析器、通道表、执行器和后处理器。[通道](https://github.com/nageoffer/ragent/blob/cee9e00bdc7f046777a1d4f7174286b00ef6640a/rag/src/main/java/com/nageoffer/ai/ragent/rag/core/retrieval/channel/SearchChannel.java) 有空结果降级形态。需额外保存 timeout、failed、empty 三种通道状态，防止将依赖故障统计为知识缺失。

[技能升级 SQL](https://github.com/nageoffer/ragent/blob/cee9e00bdc7f046777a1d4f7174286b00ef6640a/resources/database/upgrades/v2.0.0/260903_agent_skill.sql) 新增 t_agent_skill。Asterloom 将包身份与授权分离，避免随安装复制凭证。1.0 S3/S4 用故障样本验证降级及恢复。未核查其全部上传安全链路，不据此断言上游存在漏洞。

## RAGFlow · 取证与设计取舍



[源码](https://github.com/infiniflow/ragflow) · main 取样 c729b351fc90e8c66b497c14981498d7469e3671，[许可](https://github.com/infiniflow/ragflow/blob/main/LICENSE)。[检索服务](https://github.com/infiniflow/ragflow/blob/c729b351fc90e8c66b497c14981498d7469e3671/internal/service/nlp/retrieval.go) 将 DocEngine 和 DocumentDAO 注入检索服务，涵盖证据词提取、候选打分、数据集多样化和文档聚合。独立的检索引擎与文档元数据需要一致的版本约束。

Asterloom 从授权集合确定 query 范围，原词与改写并存，按版本化块 ID 去重再按文档归组。以同名多文件、停用文档、空候选、跨空间同词和多版本同页验证。保留源坐标和重排前后打分，不部署上游服务，不读写上游数据库。

## snail-ai · 取证与设计取舍

[Gitee 发行记录](https://gitee.com/aizuda/snail-ai/releases) · [GitHub 源码](https://github.com/aizuda/snail-ai/tree/00aabbd6615806d3a885fe8288265e8e2db40ee9)。Gitee Git 连接失败，使用同组织 GitHub master 取样 00aabbd6615806d3a885fe8288265e8e2db40ee9，未假定两站 HEAD 一致。[许可](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/LICENSE) 为 Apache-2.0，本次仅分析设计。

### 模块和模型

[根 POM](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/pom.xml) 划分 commons、models、server、agent、starter。Asterloom 保留模型与执行的依赖边界，以 server 统一装配。[ModelTypeEnum](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/snail-ai-server/snail-ai-server-features/snail-ai-feature-model/src/main/java/com/aizuda/snail/ai/model/enums/ModelTypeEnum.java) 定义 CHAT、EMBEDDING、RERANKER、IMAGE 和 SPEECH。适配时 RERANKER 映射 RERANK，SPEECH 根据实际能力区分 ASR 与 TTS。OCR 独立建模，图像输入还需 VISION 标签，不能从 IMAGE 推断能看图。

### 上传与一致性

[RagDocumentUploadService](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/snail-ai-server/snail-ai-server-admin/src/main/java/com/aizuda/snail/ai/admin/service/rag/RagDocumentUploadService.java) 处理表单和 URL 来源，由 DocumentDedupChecker 判定重复策略，涉及旧文档清理、资源写入和文档行落库。[ResourceService](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/snail-ai-server/snail-ai-server-features/snail-ai-feature-resource/src/main/java/com/aizuda/snail/ai/features/resource/ResourceService.java) 上传选择默认存储，读取和删除按资源记录的存储类型定位。删除异常路径会记录警告并继续处理资源记录。由此设计 Asterloom 的 file_cleanup 保留对象版本和删除回执，异常时不丢核对线索。多实例同一提供方必须记录 store_id。去重测试覆盖两个空间同摘要、替换时删除失败及第二次扫描。未据此推断上游是否还有其他层的补偿。

### 检索入口

[RagHandler](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/snail-ai-server/snail-ai-server-features/snail-ai-feature-agent/src/main/java/com/aizuda/snail/ai/feature/agent/chain/RagHandler.java) 在智能体上下文中调用 RagSearchService，[RagQAService](https://github.com/aizuda/snail-ai/blob/00aabbd6615806d3a885fe8288265e8e2db40ee9/snail-ai-server/snail-ai-server-admin/src/main/java/com/aizuda/snail/ai/admin/service/rag/RagQAService.java) 同时使用检索与模型处理器提供问答流。Asterloom 将检索与生成分开，Agent 和 AgentFlow 统一调用证据契约。首版验收测试应观察纯检索时生成调用数为零，回答引用仍可定位到原始页。

本次只核对上述 Mapper 调用链，未对两站数据库快照逐表比对，不移植上游 MySQL 迁移。

## Spring-AI-Alibaba · 取证与设计取舍



[v1.1.2.2 发布](https://github.com/alibaba/spring-ai-alibaba/releases/tag/v1.1.2.2) · 7405a7d。核对 [ReactAgent](https://github.com/alibaba/spring-ai-alibaba/blob/v1.1.2.2/spring-ai-alibaba-agent-framework/src/main/java/com/alibaba/cloud/ai/graph/agent/ReactAgent.java) 的 AgentLlmNode、AgentToolNode、CompileConfig 与 call 重载，以及 [StateGraph](https://github.com/alibaba/spring-ai-alibaba/blob/v1.1.2.2/spring-ai-alibaba-graph-core/src/main/java/com/alibaba/cloud/ai/graph/StateGraph.java) 的状态序列化、键策略和边界节点。只按 1.x 核定，不能用 main 的示例推断当前依赖可用性。

将 ReAct 控制交给 Agent，Graph 负责外层显式边。用固定工具返回、一次审批等待、循环体中断三个用例，验证框架是否可在提交外部意图前让出执行权、恢复是否重复发起动作、串流取消是否释放资源。序列化状态不含密钥或 Spring Bean。持久化由本地 run_checkpoint 与 run_event 负责。许可证和传递依赖按实际发布件复核，未进行编译或运行验证。
