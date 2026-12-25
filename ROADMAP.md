# Asterloom 路线图

当前研发目标 **v1.0.0**。五版均为 DESIGNED（设计稿待评审），所有研发阶段和验收尚未开始。当前工程为单服务、17 个非聚合模块的骨架，正式交付目标为 Docker Compose。[设计入口](docs/README.md) · [总体架构](docs/ARCHITECTURE.md)

| 版本 | 主验收场景 | 已完成研发任务 | 用户签收 |
|---|---|---|---|
| [v1.0.0 Foundation](docs/versions/v1.0.0/README.md) | 个人空间上传制度 PDF，完成双流水线发布，创建并发布带检索工具的 Agent，在独立页面追问并定位原文 | [0/66](docs/versions/v1.0.0/README.md) | [待验收](docs/versions/v1.0.0/README.md) |
| [v1.1.0 AgentFlow](docs/versions/v1.1.0/README.md) | 编辑文档审核流，复用检索、已发布 Agent 和子流程，人工批准后生成文件，失败节点可重跑 | [0/33](docs/versions/v1.1.0/README.md) | [待验收](docs/versions/v1.1.0/README.md) |
| [v1.2.0 Ecosystem](docs/versions/v1.2.0/README.md) | 安装周报 Skill，连接钉钉，定时读取待办，用户审批后发至指定群，回查回执 | [0/30](docs/versions/v1.2.0/README.md) | [待验收](docs/versions/v1.2.0/README.md) |
| [v1.3.0 Autonomous](docs/versions/v1.3.0/README.md) | 用户要求分析三份材料，确认计划后并行委派两名研究者，重启后续跑，审核者退回一节并重新验证 | [0/27](docs/versions/v1.3.0/README.md) | [待验收](docs/versions/v1.3.0/README.md) |
| [v1.4.0 Intelligence](docs/versions/v1.4.0/README.md) | 从错误回答创建脱敏样本，对比两个应用版本，审核候选经验并由用户手动发布，再用外部身份登录验证权限 | [0/27](docs/versions/v1.4.0/README.md) | [待验收](docs/versions/v1.4.0/README.md) |

每版 S0～S8 的详细内容、接口与退出条件见版本首页。AgentFlow 即可视化 Workflow，ChatFlow 为会话场景。首版自研知识双 Pipeline，1.1 增加专业节点、Prompt、上下文与多模态，1.2 建设扩展市场，1.3 实现自主任务，1.4 完善观测评测、经验与可选 Peach SSO。后续功能追加到后续版本。

## 状态约定

PLANNED → DESIGNING → DESIGNED → APPROVED → DEVELOPING → TESTING → PENDING_ACCEPTANCE → COMPLETED。评审设计与授权编码分开。每个阶段按里程碑和任务证据推进，用户验收后同步本表、两份 README、QUICKSTART、CHANGELOG、当前版本任务与验收单。原路线图可通过 `git show f15bfa6:ROADMAP.md` 查阅。
