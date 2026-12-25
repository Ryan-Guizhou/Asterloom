-- v1.4.0 增量设计稿。按版本顺序评审后再分配 Flyway 迁移号，禁止直接覆盖现有库。
-- 历史样本可用性核查
CREATE TABLE eval_inventory (
  id uuid PRIMARY KEY,
  source_version text NOT NULL,
  run_id uuid NOT NULL,
  exclusions jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_inventory IS '历史样本可用性核查';
COMMENT ON COLUMN eval_inventory.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_inventory.source_version IS '来源版本';
COMMENT ON COLUMN eval_inventory.run_id IS '关联运行实例标识';
COMMENT ON COLUMN eval_inventory.exclusions IS '样本排除原因';
COMMENT ON COLUMN eval_inventory.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_inventory.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_inventory.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_inventory.updated_at IS '最近修改时间（UTC）';

-- 评测数据集版本
CREATE TABLE eval_dataset (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  cases jsonb NOT NULL,
  evaluators jsonb NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_dataset IS '评测数据集版本';
COMMENT ON COLUMN eval_dataset.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_dataset.space_id IS '归属空间标识';
COMMENT ON COLUMN eval_dataset.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN eval_dataset.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN eval_dataset.cases IS '测试输入与标注集合';
COMMENT ON COLUMN eval_dataset.evaluators IS '冻结的评测器版本集合';
COMMENT ON COLUMN eval_dataset.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_dataset.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_dataset.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_dataset.updated_at IS '最近修改时间（UTC）';

-- 逐样本指标结果
CREATE TABLE eval_score (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  target_id uuid NOT NULL,
  case_key text NOT NULL,
  evaluator text NOT NULL,
  metrics jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_score IS '逐样本指标结果';
COMMENT ON COLUMN eval_score.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_score.dataset_id IS '数据集标识';
COMMENT ON COLUMN eval_score.target_id IS '被评测的版本标识';
COMMENT ON COLUMN eval_score.case_key IS '数据集内用例编号';
COMMENT ON COLUMN eval_score.evaluator IS '评测器版本编码';
COMMENT ON COLUMN eval_score.metrics IS '本次实验的指标值';
COMMENT ON COLUMN eval_score.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_score.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_score.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_score.updated_at IS '最近修改时间（UTC）';

-- 成对比较实验
CREATE TABLE eval_experiment (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  candidates jsonb NOT NULL,
  seed int NOT NULL,
  results jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_experiment IS '成对比较实验';
COMMENT ON COLUMN eval_experiment.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_experiment.dataset_id IS '数据集标识';
COMMENT ON COLUMN eval_experiment.candidates IS '参与成对对比的候选版本';
COMMENT ON COLUMN eval_experiment.seed IS '可复现实验随机种子';
COMMENT ON COLUMN eval_experiment.results IS '成对差异与汇总统计';
COMMENT ON COLUMN eval_experiment.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_experiment.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_experiment.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_experiment.updated_at IS '最近修改时间（UTC）';

-- 执行回放记录
CREATE TABLE obs_replay (
  id uuid PRIMARY KEY,
  actor_id uuid NOT NULL,
  run_id uuid NOT NULL,
  mode text NOT NULL,
  from_step text NOT NULL,
  new_run_id uuid,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE obs_replay IS '执行回放记录';
COMMENT ON COLUMN obs_replay.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN obs_replay.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN obs_replay.run_id IS '关联运行实例标识';
COMMENT ON COLUMN obs_replay.mode IS '运行或回放模式';
COMMENT ON COLUMN obs_replay.from_step IS '回放起始步骤路径';
COMMENT ON COLUMN obs_replay.new_run_id IS '重新执行生成的新运行标识';
COMMENT ON COLUMN obs_replay.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN obs_replay.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN obs_replay.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN obs_replay.updated_at IS '最近修改时间（UTC）';

-- 待审核经验
CREATE TABLE memory_candidate (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid NOT NULL,
  run_id uuid NOT NULL,
  feedback_id uuid NOT NULL,
  summary text NOT NULL,
  decision jsonb,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE memory_candidate IS '待审核经验';
COMMENT ON COLUMN memory_candidate.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN memory_candidate.owner_id IS '所属用户标识';
COMMENT ON COLUMN memory_candidate.space_id IS '归属空间标识';
COMMENT ON COLUMN memory_candidate.run_id IS '关联运行实例标识';
COMMENT ON COLUMN memory_candidate.feedback_id IS '用户反馈标识';
COMMENT ON COLUMN memory_candidate.summary IS '内容摘要';
COMMENT ON COLUMN memory_candidate.decision IS '审批决定';
COMMENT ON COLUMN memory_candidate.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN memory_candidate.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN memory_candidate.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN memory_candidate.updated_at IS '最近修改时间（UTC）';

-- 路由与策略优化草案
CREATE TABLE model_suggestion (
  id uuid PRIMARY KEY,
  experiment_id uuid NOT NULL,
  objective text NOT NULL,
  constraints jsonb NOT NULL,
  draft jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_suggestion IS '路由与策略优化草案';
COMMENT ON COLUMN model_suggestion.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_suggestion.experiment_id IS '对比实验标识';
COMMENT ON COLUMN model_suggestion.objective IS '优化目标及优先顺序';
COMMENT ON COLUMN model_suggestion.constraints IS '质量、成本和延迟约束';
COMMENT ON COLUMN model_suggestion.draft IS '可编辑的应用配置';
COMMENT ON COLUMN model_suggestion.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_suggestion.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_suggestion.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_suggestion.updated_at IS '最近修改时间（UTC）';

-- 外部账号身份绑定
CREATE TABLE sys_identity (
  id uuid PRIMARY KEY,
  issuer text NOT NULL,
  subject text NOT NULL,
  user_id uuid NOT NULL,
  UNIQUE (issuer,subject),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_identity IS '外部账号身份绑定';
COMMENT ON COLUMN sys_identity.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_identity.issuer IS '可信身份颁发者标识';
COMMENT ON COLUMN sys_identity.subject IS '颁发者内稳定用户标识';
COMMENT ON COLUMN sys_identity.user_id IS '本地用户标识';
COMMENT ON COLUMN sys_identity.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_identity.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_identity.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_identity.updated_at IS '最近修改时间（UTC）';

-- 组织到协作空间映射
CREATE TABLE space_org_mapping (
  id uuid PRIMARY KEY,
  issuer text NOT NULL,
  external_id text NOT NULL,
  space_id uuid NOT NULL,
  role text NOT NULL,
  UNIQUE (issuer,external_id,space_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE space_org_mapping IS '组织到协作空间映射';
COMMENT ON COLUMN space_org_mapping.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN space_org_mapping.issuer IS '可信身份颁发者标识';
COMMENT ON COLUMN space_org_mapping.external_id IS '外部组织标识';
COMMENT ON COLUMN space_org_mapping.space_id IS '归属空间标识';
COMMENT ON COLUMN space_org_mapping.role IS '授权角色';
COMMENT ON COLUMN space_org_mapping.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN space_org_mapping.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN space_org_mapping.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN space_org_mapping.updated_at IS '最近修改时间（UTC）';

-- 用户反馈及用途许可
CREATE TABLE eval_feedback (
  id uuid PRIMARY KEY,
  actor_id uuid NOT NULL,
  run_id uuid NOT NULL,
  rating int NOT NULL,
  comment text,
  consent boolean NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_feedback IS '用户反馈及用途许可';
COMMENT ON COLUMN eval_feedback.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_feedback.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN eval_feedback.run_id IS '关联运行实例标识';
COMMENT ON COLUMN eval_feedback.rating IS '用户评分';
COMMENT ON COLUMN eval_feedback.comment IS '用户纠错或意见';
COMMENT ON COLUMN eval_feedback.consent IS '是否同意用于评测';
COMMENT ON COLUMN eval_feedback.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_feedback.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_feedback.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_feedback.updated_at IS '最近修改时间（UTC）';

-- 反馈到发布的追踪链
CREATE TABLE eval_cycle (
  id uuid PRIMARY KEY,
  feedback_id uuid NOT NULL,
  experiment_id uuid NOT NULL,
  release_id uuid NOT NULL,
  lineage jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_cycle IS '反馈到发布的追踪链';
COMMENT ON COLUMN eval_cycle.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_cycle.feedback_id IS '用户反馈标识';
COMMENT ON COLUMN eval_cycle.experiment_id IS '对比实验标识';
COMMENT ON COLUMN eval_cycle.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN eval_cycle.lineage IS '样本、经验、实验和人工发布版本链';
COMMENT ON COLUMN eval_cycle.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_cycle.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_cycle.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_cycle.updated_at IS '最近修改时间（UTC）';

CREATE INDEX score_pairs ON eval_score(dataset_id,target_id,case_key);
COMMENT ON INDEX score_pairs IS '对齐不同版本的相同评测样本';

-- 权限、生命周期及恢复所需的辅助结构
-- 评测器与量表版本
CREATE TABLE eval_evaluator (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  kind text NOT NULL,
  rubric jsonb NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_evaluator IS '评测器与量表版本';
COMMENT ON COLUMN eval_evaluator.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_evaluator.space_id IS '归属空间标识';
COMMENT ON COLUMN eval_evaluator.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN eval_evaluator.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN eval_evaluator.kind IS '业务分类';
COMMENT ON COLUMN eval_evaluator.rubric IS '评分量表与裁判参数';
COMMENT ON COLUMN eval_evaluator.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_evaluator.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_evaluator.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_evaluator.updated_at IS '最近修改时间（UTC）';

-- 评分争议复核
CREATE TABLE eval_dispute (
  id uuid PRIMARY KEY,
  score_id uuid NOT NULL,
  reviewer_id uuid NOT NULL,
  decision text NOT NULL,
  reason text NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_dispute IS '评分争议复核';
COMMENT ON COLUMN eval_dispute.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_dispute.score_id IS '存在争议的评分记录';
COMMENT ON COLUMN eval_dispute.reviewer_id IS '复核用户标识';
COMMENT ON COLUMN eval_dispute.decision IS '审批决定';
COMMENT ON COLUMN eval_dispute.reason IS '操作或处置原因';
COMMENT ON COLUMN eval_dispute.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_dispute.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_dispute.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_dispute.updated_at IS '最近修改时间（UTC）';

-- 实验候选执行明细
CREATE TABLE eval_trial (
  id uuid PRIMARY KEY,
  experiment_id uuid NOT NULL,
  candidate_id uuid NOT NULL,
  case_key text NOT NULL,
  run_id uuid NOT NULL,
  snapshot jsonb NOT NULL,
  UNIQUE (experiment_id,candidate_id,case_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_trial IS '实验候选执行明细';
COMMENT ON COLUMN eval_trial.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_trial.experiment_id IS '对比实验标识';
COMMENT ON COLUMN eval_trial.candidate_id IS '候选对象标识';
COMMENT ON COLUMN eval_trial.case_key IS '数据集内用例编号';
COMMENT ON COLUMN eval_trial.run_id IS '关联运行实例标识';
COMMENT ON COLUMN eval_trial.snapshot IS '执行时冻结的配置快照';
COMMENT ON COLUMN eval_trial.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_trial.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_trial.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_trial.updated_at IS '最近修改时间（UTC）';

-- 经验审核与采纳
CREATE TABLE memory_adoption (
  id uuid PRIMARY KEY,
  candidate_id uuid NOT NULL,
  entry_id uuid NOT NULL,
  reviewer_id uuid NOT NULL,
  decision text NOT NULL,
  UNIQUE (candidate_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE memory_adoption IS '经验审核与采纳';
COMMENT ON COLUMN memory_adoption.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN memory_adoption.candidate_id IS '候选对象标识';
COMMENT ON COLUMN memory_adoption.entry_id IS '记忆条目标识';
COMMENT ON COLUMN memory_adoption.reviewer_id IS '复核用户标识';
COMMENT ON COLUMN memory_adoption.decision IS '审批决定';
COMMENT ON COLUMN memory_adoption.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN memory_adoption.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN memory_adoption.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN memory_adoption.updated_at IS '最近修改时间（UTC）';

-- 外部组织授予的成员关系
CREATE TABLE space_external_membership (
  id uuid PRIMARY KEY,
  mapping_id uuid NOT NULL,
  user_id uuid NOT NULL,
  role text NOT NULL,
  UNIQUE (mapping_id,user_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE space_external_membership IS '外部组织授予的成员关系';
COMMENT ON COLUMN space_external_membership.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN space_external_membership.mapping_id IS '外部组织映射标识';
COMMENT ON COLUMN space_external_membership.user_id IS '本地用户标识';
COMMENT ON COLUMN space_external_membership.role IS '授权角色';
COMMENT ON COLUMN space_external_membership.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN space_external_membership.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN space_external_membership.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN space_external_membership.updated_at IS '最近修改时间（UTC）';

-- 观测数据导出队列
CREATE TABLE obs_export (
  id uuid PRIMARY KEY,
  span_id uuid NOT NULL,
  sink text NOT NULL,
  attempts int NOT NULL,
  last_error text,
  UNIQUE (span_id,sink),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE obs_export IS '观测数据导出队列';
COMMENT ON COLUMN obs_export.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN obs_export.span_id IS '待导出的观测跨度标识';
COMMENT ON COLUMN obs_export.sink IS '导出接收端标识';
COMMENT ON COLUMN obs_export.attempts IS '已执行尝试次数';
COMMENT ON COLUMN obs_export.last_error IS '最后一次失败的脱敏错误码';
COMMENT ON COLUMN obs_export.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN obs_export.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN obs_export.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN obs_export.updated_at IS '最近修改时间（UTC）';

CREATE INDEX feedback_source ON eval_feedback(run_id,consent);
COMMENT ON INDEX feedback_source IS '按运行记录核查反馈使用许可';

CREATE INDEX trials_target ON eval_trial(candidate_id,state);
COMMENT ON INDEX trials_target IS '按候选版本分析试验完成状态';
