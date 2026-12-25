-- v1.3.0 增量设计稿。按版本顺序评审后再分配 Flyway 迁移号，禁止直接覆盖现有库。
-- 框架能力对照试验
CREATE TABLE run_engine_trial (
  id uuid PRIMARY KEY,
  fixture_id uuid NOT NULL,
  engine text NOT NULL,
  metrics jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_engine_trial IS '框架能力对照试验';
COMMENT ON COLUMN run_engine_trial.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_engine_trial.fixture_id IS '对照用例标识';
COMMENT ON COLUMN run_engine_trial.engine IS '候选执行框架';
COMMENT ON COLUMN run_engine_trial.metrics IS '本次实验的指标值';
COMMENT ON COLUMN run_engine_trial.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_engine_trial.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_engine_trial.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_engine_trial.updated_at IS '最近修改时间（UTC）';

-- 任务计划版本
CREATE TABLE run_plan (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  markdown text NOT NULL,
  tasks jsonb NOT NULL,
  digest text NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_plan IS '任务计划版本';
COMMENT ON COLUMN run_plan.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_plan.owner_id IS '所属用户标识';
COMMENT ON COLUMN run_plan.space_id IS '归属空间标识';
COMMENT ON COLUMN run_plan.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN run_plan.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN run_plan.markdown IS '供用户审阅的计划正文';
COMMENT ON COLUMN run_plan.tasks IS '含依赖与验收条件的任务图';
COMMENT ON COLUMN run_plan.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN run_plan.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_plan.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_plan.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_plan.updated_at IS '最近修改时间（UTC）';

-- 重规划申请
CREATE TABLE run_plan_change (
  id uuid PRIMARY KEY,
  plan_id uuid NOT NULL,
  proposed jsonb NOT NULL,
  reason text NOT NULL,
  approval_id uuid,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_plan_change IS '重规划申请';
COMMENT ON COLUMN run_plan_change.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_plan_change.plan_id IS '任务计划版本标识';
COMMENT ON COLUMN run_plan_change.proposed IS '待确认的任务变更集';
COMMENT ON COLUMN run_plan_change.reason IS '操作或处置原因';
COMMENT ON COLUMN run_plan_change.approval_id IS '相关审批标识';
COMMENT ON COLUMN run_plan_change.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_plan_change.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_plan_change.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_plan_change.updated_at IS '最近修改时间（UTC）';

-- 父子任务委派关系
CREATE TABLE run_child (
  id uuid PRIMARY KEY,
  parent_id uuid NOT NULL,
  child_id uuid NOT NULL,
  task_key text NOT NULL,
  allocation jsonb NOT NULL,
  UNIQUE (parent_id,task_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_child IS '父子任务委派关系';
COMMENT ON COLUMN run_child.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_child.parent_id IS '发起委派的父运行标识';
COMMENT ON COLUMN run_child.child_id IS '子运行标识';
COMMENT ON COLUMN run_child.task_key IS '计划内稳定任务键';
COMMENT ON COLUMN run_child.allocation IS '分配给子任务的预算';
COMMENT ON COLUMN run_child.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_child.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_child.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_child.updated_at IS '最近修改时间（UTC）';

-- 人工介入等待单
CREATE TABLE run_wait (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  expires_at timestamptz NOT NULL,
  digest text NOT NULL,
  answer jsonb,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_wait IS '人工介入等待单';
COMMENT ON COLUMN run_wait.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_wait.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_wait.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN run_wait.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN run_wait.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN run_wait.answer IS '经授权的人工作答';
COMMENT ON COLUMN run_wait.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_wait.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_wait.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_wait.updated_at IS '最近修改时间（UTC）';

-- 记忆条目
CREATE TABLE memory_entry (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid,
  scope text NOT NULL,
  kind text NOT NULL,
  source_id uuid NOT NULL,
  content text NOT NULL,
  embedding vector,
  expires_at timestamptz,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE memory_entry IS '记忆条目';
COMMENT ON COLUMN memory_entry.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN memory_entry.owner_id IS '所属用户标识';
COMMENT ON COLUMN memory_entry.space_id IS '归属空间标识';
COMMENT ON COLUMN memory_entry.scope IS '适用的资源边界';
COMMENT ON COLUMN memory_entry.kind IS '业务分类';
COMMENT ON COLUMN memory_entry.source_id IS '记忆或经验来源标识';
COMMENT ON COLUMN memory_entry.content IS '记忆正文';
COMMENT ON COLUMN memory_entry.embedding IS '语义向量，限定同一向量空间比较';
COMMENT ON COLUMN memory_entry.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN memory_entry.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN memory_entry.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN memory_entry.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN memory_entry.updated_at IS '最近修改时间（UTC）';

-- 用户追加任务指令
CREATE TABLE run_instruction (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  seq bigint NOT NULL,
  actor_id uuid NOT NULL,
  message text NOT NULL,
  artifacts jsonb NOT NULL,
  UNIQUE (run_id,seq),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_instruction IS '用户追加任务指令';
COMMENT ON COLUMN run_instruction.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_instruction.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_instruction.seq IS '同一聚合内递增序号';
COMMENT ON COLUMN run_instruction.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN run_instruction.message IS '追加指令内容';
COMMENT ON COLUMN run_instruction.artifacts IS '用户授权的附件或产物引用';
COMMENT ON COLUMN run_instruction.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_instruction.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_instruction.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_instruction.updated_at IS '最近修改时间（UTC）';

-- 任务交付核验
CREATE TABLE run_verdict (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  criteria jsonb NOT NULL,
  evidence jsonb NOT NULL,
  missing jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_verdict IS '任务交付核验';
COMMENT ON COLUMN run_verdict.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_verdict.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_verdict.criteria IS '任务完成判据';
COMMENT ON COLUMN run_verdict.evidence IS '用于核验的来源证据';
COMMENT ON COLUMN run_verdict.missing IS '未满足的判据';
COMMENT ON COLUMN run_verdict.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_verdict.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_verdict.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_verdict.updated_at IS '最近修改时间（UTC）';

CREATE INDEX wait_deadline ON run_wait(state,expires_at);
COMMENT ON INDEX wait_deadline IS '回收超时人工等待任务';

CREATE INDEX memory_scope ON memory_entry(owner_id,space_id,kind,state);
COMMENT ON INDEX memory_scope IS '限定用户和空间内的记忆类型';

-- 权限、生命周期及恢复所需的辅助结构
-- 计划确认及运行绑定
CREATE TABLE run_plan_binding (
  id uuid PRIMARY KEY,
  plan_id uuid NOT NULL,
  run_id uuid NOT NULL,
  accepted_by uuid NOT NULL,
  digest text NOT NULL,
  UNIQUE (run_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_plan_binding IS '计划确认及运行绑定';
COMMENT ON COLUMN run_plan_binding.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_plan_binding.plan_id IS '任务计划版本标识';
COMMENT ON COLUMN run_plan_binding.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_plan_binding.accepted_by IS '确认计划的用户标识';
COMMENT ON COLUMN run_plan_binding.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN run_plan_binding.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_plan_binding.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_plan_binding.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_plan_binding.updated_at IS '最近修改时间（UTC）';

-- 父子任务预算分配
CREATE TABLE run_budget (
  id uuid PRIMARY KEY,
  root_id uuid NOT NULL,
  run_id uuid NOT NULL,
  reserved numeric NOT NULL,
  spent numeric NOT NULL,
  ceiling numeric NOT NULL,
  UNIQUE (root_id,run_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_budget IS '父子任务预算分配';
COMMENT ON COLUMN run_budget.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_budget.root_id IS '共享预算的根运行标识';
COMMENT ON COLUMN run_budget.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_budget.reserved IS '已预占未结算用量';
COMMENT ON COLUMN run_budget.spent IS '累计实际消耗';
COMMENT ON COLUMN run_budget.ceiling IS '上级分配的预算上限';
COMMENT ON COLUMN run_budget.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_budget.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_budget.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_budget.updated_at IS '最近修改时间（UTC）';

-- 记忆来源与冲突组
CREATE TABLE memory_origin (
  id uuid PRIMARY KEY,
  entry_id uuid NOT NULL,
  source_id uuid NOT NULL,
  source_version int NOT NULL,
  confidence numeric NOT NULL,
  conflict_key text,
  UNIQUE (entry_id,source_id,source_version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE memory_origin IS '记忆来源与冲突组';
COMMENT ON COLUMN memory_origin.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN memory_origin.entry_id IS '记忆条目标识';
COMMENT ON COLUMN memory_origin.source_id IS '记忆或经验来源标识';
COMMENT ON COLUMN memory_origin.source_version IS '来源版本';
COMMENT ON COLUMN memory_origin.confidence IS '来源可信度';
COMMENT ON COLUMN memory_origin.conflict_key IS '冲突记忆分组键';
COMMENT ON COLUMN memory_origin.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN memory_origin.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN memory_origin.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN memory_origin.updated_at IS '最近修改时间（UTC）';

-- 智能体执行权移交
CREATE TABLE run_handoff (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  from_agent uuid NOT NULL,
  to_agent uuid NOT NULL,
  fence bigint NOT NULL,
  reason text NOT NULL,
  UNIQUE (run_id,fence),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_handoff IS '智能体执行权移交';
COMMENT ON COLUMN run_handoff.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_handoff.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_handoff.from_agent IS '移交方智能体标识';
COMMENT ON COLUMN run_handoff.to_agent IS '接管方智能体标识';
COMMENT ON COLUMN run_handoff.fence IS '防止旧执行者提交的递增代次';
COMMENT ON COLUMN run_handoff.reason IS '操作或处置原因';
COMMENT ON COLUMN run_handoff.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_handoff.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_handoff.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_handoff.updated_at IS '最近修改时间（UTC）';

ALTER TABLE memory_entry ADD COLUMN vector_space text;
COMMENT ON COLUMN memory_entry.vector_space IS '模型、维度与预处理共同确定的向量空间';

CREATE INDEX memory_origin_ref ON memory_origin(source_id,source_version);
COMMENT ON INDEX memory_origin_ref IS '定位来源失效的派生记忆';
