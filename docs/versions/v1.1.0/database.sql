-- v1.1.0 增量设计稿。按版本顺序评审后再分配 Flyway 迁移号，禁止直接覆盖现有库。
-- 可视化工作流定义
CREATE TABLE flow_definition (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  app_id uuid NOT NULL,
  mode text NOT NULL,
  draft jsonb NOT NULL,
  UNIQUE (app_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_definition IS '可视化工作流定义';
COMMENT ON COLUMN flow_definition.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_definition.space_id IS '归属空间标识';
COMMENT ON COLUMN flow_definition.app_id IS '所属应用标识';
COMMENT ON COLUMN flow_definition.mode IS '运行或回放模式';
COMMENT ON COLUMN flow_definition.draft IS '可编辑的应用配置';
COMMENT ON COLUMN flow_definition.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_definition.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_definition.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_definition.updated_at IS '最近修改时间（UTC）';

-- 工作流草稿修订
CREATE TABLE flow_revision (
  id uuid PRIMARY KEY,
  definition_id uuid NOT NULL,
  version int NOT NULL,
  graph jsonb NOT NULL,
  UNIQUE (definition_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_revision IS '工作流草稿修订';
COMMENT ON COLUMN flow_revision.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_revision.definition_id IS '对应定义标识';
COMMENT ON COLUMN flow_revision.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN flow_revision.graph IS '节点、边与配置的版本化定义';
COMMENT ON COLUMN flow_revision.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_revision.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_revision.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_revision.updated_at IS '最近修改时间（UTC）';

-- 节点调试样本
CREATE TABLE flow_debug (
  id uuid PRIMARY KEY,
  revision_id uuid NOT NULL,
  node_key text NOT NULL,
  actor_id uuid NOT NULL,
  fixture jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_debug IS '节点调试样本';
COMMENT ON COLUMN flow_debug.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_debug.revision_id IS '工作流修订标识';
COMMENT ON COLUMN flow_debug.node_key IS '图内稳定节点标识';
COMMENT ON COLUMN flow_debug.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN flow_debug.fixture IS '隔离的测试输入与模拟结果';
COMMENT ON COLUMN flow_debug.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_debug.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_debug.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_debug.updated_at IS '最近修改时间（UTC）';

-- 工作流发布快照
CREATE TABLE flow_release (
  id uuid PRIMARY KEY,
  revision_id uuid NOT NULL,
  app_release_id uuid NOT NULL,
  bindings jsonb NOT NULL,
  UNIQUE (app_release_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_release IS '工作流发布快照';
COMMENT ON COLUMN flow_release.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_release.revision_id IS '工作流修订标识';
COMMENT ON COLUMN flow_release.app_release_id IS '应用发布版本标识';
COMMENT ON COLUMN flow_release.bindings IS '冻结的子应用及工具版本映射';
COMMENT ON COLUMN flow_release.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_release.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_release.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_release.updated_at IS '最近修改时间（UTC）';

-- 图执行帧
CREATE TABLE flow_frame (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  node_path text NOT NULL,
  checkpoint_id uuid NOT NULL,
  vars jsonb NOT NULL,
  UNIQUE (run_id,node_path),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_frame IS '图执行帧';
COMMENT ON COLUMN flow_frame.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_frame.run_id IS '关联运行实例标识';
COMMENT ON COLUMN flow_frame.node_path IS '包含分支和迭代的节点路径';
COMMENT ON COLUMN flow_frame.checkpoint_id IS '持久化恢复点标识';
COMMENT ON COLUMN flow_frame.vars IS '当前帧变量及授权引用';
COMMENT ON COLUMN flow_frame.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_frame.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_frame.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_frame.updated_at IS '最近修改时间（UTC）';

-- 工作流调试断点
CREATE TABLE flow_breakpoint (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  node_path text NOT NULL,
  UNIQUE (run_id,actor_id,node_path),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_breakpoint IS '工作流调试断点';
COMMENT ON COLUMN flow_breakpoint.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_breakpoint.run_id IS '关联运行实例标识';
COMMENT ON COLUMN flow_breakpoint.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN flow_breakpoint.node_path IS '包含分支和迭代的节点路径';
COMMENT ON COLUMN flow_breakpoint.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_breakpoint.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_breakpoint.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_breakpoint.updated_at IS '最近修改时间（UTC）';

-- 隔离代码执行实例
CREATE TABLE infra_sandbox (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  image_digest text NOT NULL,
  limits jsonb NOT NULL,
  outputs jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE infra_sandbox IS '隔离代码执行实例';
COMMENT ON COLUMN infra_sandbox.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN infra_sandbox.run_id IS '关联运行实例标识';
COMMENT ON COLUMN infra_sandbox.image_digest IS '受信沙箱镜像摘要';
COMMENT ON COLUMN infra_sandbox.limits IS '资源配额及网络限制';
COMMENT ON COLUMN infra_sandbox.outputs IS '输出结果和产物引用';
COMMENT ON COLUMN infra_sandbox.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN infra_sandbox.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN infra_sandbox.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN infra_sandbox.updated_at IS '最近修改时间（UTC）';

-- 提示词版本
CREATE TABLE prompt_version (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  body text NOT NULL,
  variables jsonb NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE prompt_version IS '提示词版本';
COMMENT ON COLUMN prompt_version.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN prompt_version.space_id IS '归属空间标识';
COMMENT ON COLUMN prompt_version.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN prompt_version.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN prompt_version.body IS '正文内容';
COMMENT ON COLUMN prompt_version.variables IS '变量定义与类型约束';
COMMENT ON COLUMN prompt_version.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN prompt_version.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN prompt_version.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN prompt_version.updated_at IS '最近修改时间（UTC）';

-- 逐轮上下文装配记录
CREATE TABLE run_context (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  step_id uuid NOT NULL,
  segments jsonb NOT NULL,
  tokens int NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_context IS '逐轮上下文装配记录';
COMMENT ON COLUMN run_context.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_context.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_context.step_id IS '执行步骤标识';
COMMENT ON COLUMN run_context.segments IS '上下文来源、优先级和裁剪记录';
COMMENT ON COLUMN run_context.tokens IS '上下文实际或估计Token数';
COMMENT ON COLUMN run_context.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_context.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_context.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_context.updated_at IS '最近修改时间（UTC）';

-- 媒体区域增强证据
CREATE TABLE kb_enrichment (
  id uuid PRIMARY KEY,
  document_id uuid NOT NULL,
  region_id uuid NOT NULL,
  model_id uuid NOT NULL,
  locator jsonb NOT NULL,
  evidence jsonb NOT NULL,
  UNIQUE (region_id,model_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_enrichment IS '媒体区域增强证据';
COMMENT ON COLUMN kb_enrichment.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_enrichment.document_id IS '知识文档版本标识';
COMMENT ON COLUMN kb_enrichment.region_id IS '文档媒体区域标识';
COMMENT ON COLUMN kb_enrichment.model_id IS '生成增强证据的模型标识';
COMMENT ON COLUMN kb_enrichment.locator IS '原始位置及定位信息';
COMMENT ON COLUMN kb_enrichment.evidence IS '用于核验的来源证据';
COMMENT ON COLUMN kb_enrichment.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_enrichment.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_enrichment.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_enrichment.updated_at IS '最近修改时间（UTC）';

-- 兼容接口模型别名
CREATE TABLE app_alias (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  alias text NOT NULL,
  release_id uuid NOT NULL,
  UNIQUE (space_id,alias),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE app_alias IS '兼容接口模型别名';
COMMENT ON COLUMN app_alias.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN app_alias.space_id IS '归属空间标识';
COMMENT ON COLUMN app_alias.alias IS '外部可见的模型别名';
COMMENT ON COLUMN app_alias.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN app_alias.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN app_alias.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN app_alias.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN app_alias.updated_at IS '最近修改时间（UTC）';

-- 权限、生命周期及恢复所需的辅助结构
-- 流程节点类型描述
CREATE TABLE flow_node_type (
  id uuid PRIMARY KEY,
  type_key text NOT NULL,
  version int NOT NULL,
  descriptor jsonb NOT NULL,
  UNIQUE (type_key,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_node_type IS '流程节点类型描述';
COMMENT ON COLUMN flow_node_type.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_node_type.type_key IS '节点类型编码';
COMMENT ON COLUMN flow_node_type.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN flow_node_type.descriptor IS '能力描述及输入输出约束';
COMMENT ON COLUMN flow_node_type.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_node_type.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_node_type.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_node_type.updated_at IS '最近修改时间（UTC）';

-- 对话流持久变量
CREATE TABLE flow_chat_state (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  conversation_id uuid NOT NULL,
  release_id uuid NOT NULL,
  variables jsonb NOT NULL,
  UNIQUE (owner_id,conversation_id,release_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_chat_state IS '对话流持久变量';
COMMENT ON COLUMN flow_chat_state.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_chat_state.owner_id IS '所属用户标识';
COMMENT ON COLUMN flow_chat_state.conversation_id IS '用户会话标识';
COMMENT ON COLUMN flow_chat_state.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN flow_chat_state.variables IS '当前用户在本次会话内持久化的流程变量';
COMMENT ON COLUMN flow_chat_state.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_chat_state.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_chat_state.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_chat_state.updated_at IS '最近修改时间（UTC）';

-- 工作流回归用例
CREATE TABLE flow_test (
  id uuid PRIMARY KEY,
  revision_id uuid NOT NULL,
  name text NOT NULL,
  inputs jsonb NOT NULL,
  assertions jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE flow_test IS '工作流回归用例';
COMMENT ON COLUMN flow_test.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN flow_test.revision_id IS '工作流修订标识';
COMMENT ON COLUMN flow_test.name IS '显示名称';
COMMENT ON COLUMN flow_test.inputs IS '调试输入样本';
COMMENT ON COLUMN flow_test.assertions IS '预期输出和断言规则';
COMMENT ON COLUMN flow_test.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN flow_test.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN flow_test.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN flow_test.updated_at IS '最近修改时间（UTC）';

-- 提示词片段版本
CREATE TABLE prompt_fragment (
  id uuid PRIMARY KEY,
  series_id uuid NOT NULL,
  version int NOT NULL,
  space_id uuid NOT NULL,
  body text NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE prompt_fragment IS '提示词片段版本';
COMMENT ON COLUMN prompt_fragment.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN prompt_fragment.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN prompt_fragment.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN prompt_fragment.space_id IS '归属空间标识';
COMMENT ON COLUMN prompt_fragment.body IS '正文内容';
COMMENT ON COLUMN prompt_fragment.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN prompt_fragment.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN prompt_fragment.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN prompt_fragment.updated_at IS '最近修改时间（UTC）';

-- 提示词引用的固定片段
CREATE TABLE prompt_dependency (
  id uuid PRIMARY KEY,
  prompt_id uuid NOT NULL,
  fragment_id uuid NOT NULL,
  UNIQUE (prompt_id,fragment_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE prompt_dependency IS '提示词引用的固定片段';
COMMENT ON COLUMN prompt_dependency.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN prompt_dependency.prompt_id IS '提示词固定版本标识';
COMMENT ON COLUMN prompt_dependency.fragment_id IS '引用的片段版本标识';
COMMENT ON COLUMN prompt_dependency.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN prompt_dependency.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN prompt_dependency.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN prompt_dependency.updated_at IS '最近修改时间（UTC）';

-- 上下文流水线版本
CREATE TABLE run_context_profile (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  pipeline jsonb NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_context_profile IS '上下文流水线版本';
COMMENT ON COLUMN run_context_profile.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_context_profile.space_id IS '归属空间标识';
COMMENT ON COLUMN run_context_profile.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN run_context_profile.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN run_context_profile.pipeline IS '上下文阶段及预算配置';
COMMENT ON COLUMN run_context_profile.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_context_profile.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_context_profile.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_context_profile.updated_at IS '最近修改时间（UTC）';

-- 媒体区域向量
CREATE TABLE kb_media_vector (
  id uuid PRIMARY KEY,
  region_id uuid NOT NULL,
  index_id uuid NOT NULL,
  vector_space text NOT NULL,
  embedding vector NOT NULL,
  UNIQUE (region_id,index_id,vector_space),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_media_vector IS '媒体区域向量';
COMMENT ON COLUMN kb_media_vector.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_media_vector.region_id IS '文档媒体区域标识';
COMMENT ON COLUMN kb_media_vector.index_id IS '索引版本标识';
COMMENT ON COLUMN kb_media_vector.vector_space IS '模型、维度与预处理共同确定的向量空间';
COMMENT ON COLUMN kb_media_vector.embedding IS '语义向量，限定同一向量空间比较';
COMMENT ON COLUMN kb_media_vector.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_media_vector.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_media_vector.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_media_vector.updated_at IS '最近修改时间（UTC）';

CREATE INDEX flow_frame_state ON flow_frame(run_id,state);
COMMENT ON INDEX flow_frame_state IS '检查未完成流程分支';

CREATE INDEX flow_by_space ON flow_definition(space_id,state,updated_at);
COMMENT ON INDEX flow_by_space IS '按空间加载工作流草稿';
