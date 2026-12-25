-- v1.0.0 增量设计稿。按版本顺序评审后再分配 Flyway 迁移号，禁止直接覆盖现有库。
-- 用户账号与平台身份
CREATE TABLE sys_user (
  id uuid PRIMARY KEY,
  login text NOT NULL,
  password_hash text NOT NULL,
  is_admin boolean NOT NULL,
  enabled boolean NOT NULL,
  UNIQUE (login),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_user IS '用户账号与平台身份';
COMMENT ON COLUMN sys_user.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_user.login IS '规范化登录名';
COMMENT ON COLUMN sys_user.password_hash IS '密码单向校验值，禁止返回';
COMMENT ON COLUMN sys_user.is_admin IS '是否为平台管理员';
COMMENT ON COLUMN sys_user.enabled IS '是否允许使用';
COMMENT ON COLUMN sys_user.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_user.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_user.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_user.updated_at IS '最近修改时间（UTC）';

-- 空间及授权版本
CREATE TABLE space (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  name text NOT NULL,
  kind text NOT NULL,
  is_default boolean NOT NULL,
  auth_epoch bigint NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE space IS '空间及授权版本';
COMMENT ON COLUMN space.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN space.owner_id IS '当前空间所有者，移交时与成员关系原子更新';
COMMENT ON COLUMN space.name IS '显示名称';
COMMENT ON COLUMN space.kind IS '业务分类';
COMMENT ON COLUMN space.is_default IS '是否为不可直接删除的默认个人空间';
COMMENT ON COLUMN space.auth_epoch IS '授权代次，成员变更时递增';
COMMENT ON COLUMN space.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN space.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN space.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN space.updated_at IS '最近修改时间（UTC）';

-- 空间成员与固定角色
CREATE TABLE space_member (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  user_id uuid NOT NULL,
  role text NOT NULL,
  UNIQUE (space_id,user_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE space_member IS '空间成员与固定角色';
COMMENT ON COLUMN space_member.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN space_member.space_id IS '归属空间标识';
COMMENT ON COLUMN space_member.user_id IS '本地用户标识';
COMMENT ON COLUMN space_member.role IS '授权角色';
COMMENT ON COLUMN space_member.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN space_member.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN space_member.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN space_member.updated_at IS '最近修改时间（UTC）';

-- 协作空间邀请
CREATE TABLE space_invitation (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  invitee_id uuid NOT NULL,
  role text NOT NULL,
  expires_at timestamptz NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE space_invitation IS '协作空间邀请';
COMMENT ON COLUMN space_invitation.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN space_invitation.space_id IS '归属空间标识';
COMMENT ON COLUMN space_invitation.invitee_id IS '受邀用户标识';
COMMENT ON COLUMN space_invitation.role IS '授权角色';
COMMENT ON COLUMN space_invitation.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN space_invitation.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN space_invitation.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN space_invitation.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN space_invitation.updated_at IS '最近修改时间（UTC）';

-- 跨空间资源授权
CREATE TABLE space_grant (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  resource_id uuid NOT NULL,
  target_space_id uuid NOT NULL,
  actions jsonb NOT NULL,
  UNIQUE (resource_id,target_space_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE space_grant IS '跨空间资源授权';
COMMENT ON COLUMN space_grant.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN space_grant.space_id IS '归属空间标识';
COMMENT ON COLUMN space_grant.resource_id IS '授权资源标识';
COMMENT ON COLUMN space_grant.target_space_id IS '获授权的目标空间';
COMMENT ON COLUMN space_grant.actions IS '获准执行的动作集合';
COMMENT ON COLUMN space_grant.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN space_grant.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN space_grant.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN space_grant.updated_at IS '最近修改时间（UTC）';

-- 分周期资源配额与预占台账
CREATE TABLE sys_quota (
  id uuid PRIMARY KEY,
  subject_id uuid NOT NULL,
  metric text NOT NULL,
  period_start timestamptz NOT NULL,
  ceiling bigint NOT NULL,
  reserved bigint NOT NULL,
  spent bigint NOT NULL,
  UNIQUE (subject_id,metric,period_start),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_quota IS '分周期资源配额与预占台账';
COMMENT ON COLUMN sys_quota.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_quota.subject_id IS '配额归属主体';
COMMENT ON COLUMN sys_quota.metric IS '计量项目';
COMMENT ON COLUMN sys_quota.period_start IS '结算周期起点';
COMMENT ON COLUMN sys_quota.ceiling IS '本周期或本任务允许的最大用量';
COMMENT ON COLUMN sys_quota.reserved IS '已预占未结算用量';
COMMENT ON COLUMN sys_quota.spent IS '累计实际消耗';
COMMENT ON COLUMN sys_quota.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_quota.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_quota.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_quota.updated_at IS '最近修改时间（UTC）';

-- 凭证引用与使用范围
CREATE TABLE sys_credential (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid,
  vault_ref text NOT NULL,
  scope text NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_credential IS '凭证引用与使用范围';
COMMENT ON COLUMN sys_credential.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_credential.owner_id IS '所属用户标识';
COMMENT ON COLUMN sys_credential.space_id IS '归属空间标识';
COMMENT ON COLUMN sys_credential.vault_ref IS '受管密钥引用，禁止存放明文';
COMMENT ON COLUMN sys_credential.scope IS '适用的资源边界';
COMMENT ON COLUMN sys_credential.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_credential.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_credential.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_credential.updated_at IS '最近修改时间（UTC）';

-- 敏感操作审计
CREATE TABLE audit_event (
  id uuid PRIMARY KEY,
  actor_id uuid NOT NULL,
  resource_id uuid NOT NULL,
  action text NOT NULL,
  reason text NOT NULL,
  trace_id uuid NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE audit_event IS '敏感操作审计';
COMMENT ON COLUMN audit_event.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN audit_event.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN audit_event.resource_id IS '授权资源标识';
COMMENT ON COLUMN audit_event.action IS '业务动作标识';
COMMENT ON COLUMN audit_event.reason IS '操作或处置原因';
COMMENT ON COLUMN audit_event.trace_id IS '审计关联的链路标识';
COMMENT ON COLUMN audit_event.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN audit_event.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN audit_event.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN audit_event.updated_at IS '最近修改时间（UTC）';

-- 开放接口访问密钥
CREATE TABLE sys_api_key (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  release_id uuid NOT NULL,
  digest text NOT NULL,
  scopes jsonb NOT NULL,
  expires_at timestamptz NOT NULL,
  UNIQUE (digest),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_api_key IS '开放接口访问密钥';
COMMENT ON COLUMN sys_api_key.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_api_key.owner_id IS '所属用户标识';
COMMENT ON COLUMN sys_api_key.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN sys_api_key.digest IS 'API密钥的单向校验摘要，不存明文';
COMMENT ON COLUMN sys_api_key.scopes IS '允许访问的权限范围';
COMMENT ON COLUMN sys_api_key.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN sys_api_key.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_api_key.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_api_key.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_api_key.updated_at IS '最近修改时间（UTC）';

-- 幂等请求收据
CREATE TABLE sys_request (
  id uuid PRIMARY KEY,
  actor_id uuid NOT NULL,
  scope_key text NOT NULL,
  idem_key text NOT NULL,
  digest text NOT NULL,
  receipt jsonb NOT NULL,
  UNIQUE (actor_id,scope_key,idem_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_request IS '幂等请求收据';
COMMENT ON COLUMN sys_request.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_request.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN sys_request.scope_key IS '幂等隔离范围';
COMMENT ON COLUMN sys_request.idem_key IS '调用方幂等键';
COMMENT ON COLUMN sys_request.digest IS '规范化请求摘要，用于拒绝同键异参';
COMMENT ON COLUMN sys_request.receipt IS '脱敏执行回执';
COMMENT ON COLUMN sys_request.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_request.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_request.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_request.updated_at IS '最近修改时间（UTC）';

-- 模型供应商
CREATE TABLE model_provider (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  adapter text NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_provider IS '模型供应商';
COMMENT ON COLUMN model_provider.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_provider.name IS '显示名称';
COMMENT ON COLUMN model_provider.adapter IS '供应商适配器标识';
COMMENT ON COLUMN model_provider.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_provider.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_provider.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_provider.updated_at IS '最近修改时间（UTC）';

-- 模型定义与能力声明
CREATE TABLE model_definition (
  id uuid PRIMARY KEY,
  provider_id uuid NOT NULL,
  kind text NOT NULL,
  model_code text NOT NULL,
  abilities jsonb NOT NULL,
  pricing jsonb NOT NULL,
  UNIQUE (provider_id,model_code,kind),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_definition IS '模型定义与能力声明';
COMMENT ON COLUMN model_definition.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_definition.provider_id IS '模型供应商标识';
COMMENT ON COLUMN model_definition.kind IS '业务分类';
COMMENT ON COLUMN model_definition.model_code IS '供应商模型编码';
COMMENT ON COLUMN model_definition.abilities IS '声明的模型能力';
COMMENT ON COLUMN model_definition.pricing IS '计价单位与单价配置';
COMMENT ON COLUMN model_definition.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_definition.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_definition.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_definition.updated_at IS '最近修改时间（UTC）';

-- 模型部署实例
CREATE TABLE model_instance (
  id uuid PRIMARY KEY,
  definition_id uuid NOT NULL,
  owner_id uuid NOT NULL,
  space_id uuid,
  endpoint text NOT NULL,
  credential_id uuid NOT NULL,
  verified jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_instance IS '模型部署实例';
COMMENT ON COLUMN model_instance.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_instance.definition_id IS '对应定义标识';
COMMENT ON COLUMN model_instance.owner_id IS '所属用户标识';
COMMENT ON COLUMN model_instance.space_id IS '归属空间标识';
COMMENT ON COLUMN model_instance.endpoint IS '经校验的服务地址，不含凭证';
COMMENT ON COLUMN model_instance.credential_id IS '受管凭证标识';
COMMENT ON COLUMN model_instance.verified IS '探测通过的能力和运行限制';
COMMENT ON COLUMN model_instance.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_instance.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_instance.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_instance.updated_at IS '最近修改时间（UTC）';

-- 模型路由分组
CREATE TABLE model_group (
  id uuid PRIMARY KEY,
  space_id uuid,
  name text NOT NULL,
  policy jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_group IS '模型路由分组';
COMMENT ON COLUMN model_group.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_group.space_id IS '归属空间标识';
COMMENT ON COLUMN model_group.name IS '显示名称';
COMMENT ON COLUMN model_group.policy IS '路由优先级和降级策略';
COMMENT ON COLUMN model_group.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_group.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_group.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_group.updated_at IS '最近修改时间（UTC）';

-- 分组实例权重
CREATE TABLE model_member (
  id uuid PRIMARY KEY,
  group_id uuid NOT NULL,
  instance_id uuid NOT NULL,
  priority int NOT NULL,
  weight int NOT NULL,
  UNIQUE (group_id,instance_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_member IS '分组实例权重';
COMMENT ON COLUMN model_member.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_member.group_id IS '模型分组标识';
COMMENT ON COLUMN model_member.instance_id IS '实际模型实例标识';
COMMENT ON COLUMN model_member.priority IS '选择优先级，数值越小越优先';
COMMENT ON COLUMN model_member.weight IS '同级路由权重';
COMMENT ON COLUMN model_member.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_member.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_member.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_member.updated_at IS '最近修改时间（UTC）';

-- 模型调用计量
CREATE TABLE model_usage (
  id uuid PRIMARY KEY,
  actor_id uuid NOT NULL,
  instance_id uuid NOT NULL,
  run_id uuid,
  request_id uuid NOT NULL,
  units jsonb NOT NULL,
  cost numeric NOT NULL,
  estimated boolean NOT NULL,
  UNIQUE (request_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE model_usage IS '模型调用计量';
COMMENT ON COLUMN model_usage.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN model_usage.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN model_usage.instance_id IS '实际模型实例标识';
COMMENT ON COLUMN model_usage.run_id IS '关联运行实例标识';
COMMENT ON COLUMN model_usage.request_id IS '唯一调用请求标识';
COMMENT ON COLUMN model_usage.units IS '输入输出Token、媒体时长或调用次数等实际用量';
COMMENT ON COLUMN model_usage.cost IS '本次调用费用';
COMMENT ON COLUMN model_usage.estimated IS '是否使用估算费用';
COMMENT ON COLUMN model_usage.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN model_usage.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN model_usage.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN model_usage.updated_at IS '最近修改时间（UTC）';

-- 调度任务定义
CREATE TABLE job_definition (
  id uuid PRIMARY KEY,
  space_id uuid,
  handler text NOT NULL,
  cron text NOT NULL,
  zone text NOT NULL,
  spec jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE job_definition IS '调度任务定义';
COMMENT ON COLUMN job_definition.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN job_definition.space_id IS '归属空间标识';
COMMENT ON COLUMN job_definition.handler IS '已注册的任务处理器名称';
COMMENT ON COLUMN job_definition.cron IS '触发时间表达式';
COMMENT ON COLUMN job_definition.zone IS '计划时区';
COMMENT ON COLUMN job_definition.spec IS '任务参数和重试策略';
COMMENT ON COLUMN job_definition.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN job_definition.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN job_definition.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN job_definition.updated_at IS '最近修改时间（UTC）';

-- 持久化任务与执行租约
CREATE TABLE job_execution (
  id uuid PRIMARY KEY,
  kind text NOT NULL,
  ref_id uuid NOT NULL,
  unique_key text NOT NULL,
  available_at timestamptz NOT NULL,
  lease_until timestamptz,
  fence bigint NOT NULL,
  UNIQUE (unique_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE job_execution IS '持久化任务与执行租约';
COMMENT ON COLUMN job_execution.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN job_execution.kind IS '业务分类';
COMMENT ON COLUMN job_execution.ref_id IS '关联业务对象标识';
COMMENT ON COLUMN job_execution.unique_key IS '防止重复派发的任务键';
COMMENT ON COLUMN job_execution.available_at IS '最早可领取时间（UTC）';
COMMENT ON COLUMN job_execution.lease_until IS '当前执行者租约截止时间';
COMMENT ON COLUMN job_execution.fence IS '防止旧执行者提交的递增代次';
COMMENT ON COLUMN job_execution.state IS '排队、已领取、等待、完成、失败或待核对';
COMMENT ON COLUMN job_execution.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN job_execution.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN job_execution.updated_at IS '最近修改时间（UTC）';

-- 单次领取的执行结果
CREATE TABLE job_attempt (
  id uuid PRIMARY KEY,
  execution_id uuid NOT NULL,
  fence bigint NOT NULL,
  result jsonb NOT NULL,
  UNIQUE (execution_id,fence),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE job_attempt IS '单次领取的执行结果';
COMMENT ON COLUMN job_attempt.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN job_attempt.execution_id IS '调度执行实例标识';
COMMENT ON COLUMN job_attempt.fence IS '防止旧执行者提交的递增代次';
COMMENT ON COLUMN job_attempt.result IS '步骤或批次结果及异常摘要';
COMMENT ON COLUMN job_attempt.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN job_attempt.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN job_attempt.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN job_attempt.updated_at IS '最近修改时间（UTC）';

-- 存储实例
CREATE TABLE file_store (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  provider text NOT NULL,
  config jsonb NOT NULL,
  secret_ref uuid,
  UNIQUE (name),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_store IS '存储实例';
COMMENT ON COLUMN file_store.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_store.name IS '显示名称';
COMMENT ON COLUMN file_store.provider IS '提供方类型';
COMMENT ON COLUMN file_store.config IS '非敏感实例参数';
COMMENT ON COLUMN file_store.secret_ref IS '密钥管理服务中的凭证引用';
COMMENT ON COLUMN file_store.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_store.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_store.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_store.updated_at IS '最近修改时间（UTC）';

-- 文件上传会话
CREATE TABLE file_upload (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  owner_id uuid NOT NULL,
  object_key text NOT NULL,
  name text NOT NULL,
  byte_size bigint NOT NULL,
  expires_at timestamptz NOT NULL,
  UNIQUE (object_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_upload IS '文件上传会话';
COMMENT ON COLUMN file_upload.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_upload.space_id IS '归属空间标识';
COMMENT ON COLUMN file_upload.owner_id IS '所属用户标识';
COMMENT ON COLUMN file_upload.object_key IS '存储区域内的对象键';
COMMENT ON COLUMN file_upload.name IS '显示名称';
COMMENT ON COLUMN file_upload.byte_size IS '实际文件或分片字节数';
COMMENT ON COLUMN file_upload.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN file_upload.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_upload.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_upload.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_upload.updated_at IS '最近修改时间（UTC）';

-- 上传分片
CREATE TABLE file_part (
  id uuid PRIMARY KEY,
  upload_id uuid NOT NULL,
  part_no int NOT NULL,
  digest text NOT NULL,
  byte_size bigint NOT NULL,
  UNIQUE (upload_id,part_no),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_part IS '上传分片';
COMMENT ON COLUMN file_part.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_part.upload_id IS '上传会话标识';
COMMENT ON COLUMN file_part.part_no IS '分片序号，从1开始';
COMMENT ON COLUMN file_part.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN file_part.byte_size IS '实际文件或分片字节数';
COMMENT ON COLUMN file_part.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_part.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_part.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_part.updated_at IS '最近修改时间（UTC）';

-- 正式文件对象及安全结论
CREATE TABLE file_object (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  owner_id uuid NOT NULL,
  store_id uuid NOT NULL,
  object_key text NOT NULL,
  object_version text NOT NULL,
  digest text NOT NULL,
  byte_size bigint NOT NULL,
  verdict text NOT NULL,
  UNIQUE (store_id,object_key,object_version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_object IS '正式文件对象及安全结论';
COMMENT ON COLUMN file_object.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_object.space_id IS '归属空间标识';
COMMENT ON COLUMN file_object.owner_id IS '所属用户标识';
COMMENT ON COLUMN file_object.store_id IS '存储实例标识';
COMMENT ON COLUMN file_object.object_key IS '存储区域内的对象键';
COMMENT ON COLUMN file_object.object_version IS '操作所针对的不可变存储版本';
COMMENT ON COLUMN file_object.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN file_object.byte_size IS '实际文件或分片字节数';
COMMENT ON COLUMN file_object.verdict IS '文件安全判定结果';
COMMENT ON COLUMN file_object.state IS '文件生命周期，扫描与晋升均通过后才可使用';
COMMENT ON COLUMN file_object.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_object.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_object.updated_at IS '最近修改时间（UTC）';

-- 业务资源到文件的引用
CREATE TABLE file_reference (
  id uuid PRIMARY KEY,
  file_id uuid NOT NULL,
  resource_id uuid NOT NULL,
  purpose text NOT NULL,
  UNIQUE (file_id,resource_id,purpose),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_reference IS '业务资源到文件的引用';
COMMENT ON COLUMN file_reference.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_reference.file_id IS '文件对象标识';
COMMENT ON COLUMN file_reference.resource_id IS '授权资源标识';
COMMENT ON COLUMN file_reference.purpose IS '引用用途';
COMMENT ON COLUMN file_reference.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_reference.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_reference.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_reference.updated_at IS '最近修改时间（UTC）';

-- 存储清理与补偿记录
CREATE TABLE file_cleanup (
  id uuid PRIMARY KEY,
  object_key text NOT NULL,
  object_version text NOT NULL,
  reason text NOT NULL,
  result jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_cleanup IS '存储清理与补偿记录';
COMMENT ON COLUMN file_cleanup.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_cleanup.object_key IS '存储区域内的对象键';
COMMENT ON COLUMN file_cleanup.object_version IS '操作所针对的不可变存储版本';
COMMENT ON COLUMN file_cleanup.reason IS '操作或处置原因';
COMMENT ON COLUMN file_cleanup.result IS '步骤或批次结果及异常摘要';
COMMENT ON COLUMN file_cleanup.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_cleanup.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_cleanup.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_cleanup.updated_at IS '最近修改时间（UTC）';

-- 入库或检索流水线版本
CREATE TABLE kb_pipeline (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  kind text NOT NULL,
  graph jsonb NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_pipeline IS '入库或检索流水线版本';
COMMENT ON COLUMN kb_pipeline.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_pipeline.space_id IS '归属空间标识';
COMMENT ON COLUMN kb_pipeline.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN kb_pipeline.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN kb_pipeline.kind IS '业务分类';
COMMENT ON COLUMN kb_pipeline.graph IS '节点、边与配置的版本化定义';
COMMENT ON COLUMN kb_pipeline.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_pipeline.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_pipeline.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_pipeline.updated_at IS '最近修改时间（UTC）';

-- 知识库及生效配置
CREATE TABLE kb_dataset (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  name text NOT NULL,
  ingestion_id uuid NOT NULL,
  retrieval_id uuid NOT NULL,
  active_index_id uuid,
  overrides jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_dataset IS '知识库及生效配置';
COMMENT ON COLUMN kb_dataset.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_dataset.space_id IS '归属空间标识';
COMMENT ON COLUMN kb_dataset.name IS '显示名称';
COMMENT ON COLUMN kb_dataset.ingestion_id IS '入库流水线发布版本';
COMMENT ON COLUMN kb_dataset.retrieval_id IS '检索流水线发布版本';
COMMENT ON COLUMN kb_dataset.active_index_id IS '当前在线索引标识';
COMMENT ON COLUMN kb_dataset.overrides IS '允许局部覆盖的参数';
COMMENT ON COLUMN kb_dataset.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_dataset.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_dataset.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_dataset.updated_at IS '最近修改时间（UTC）';

-- 知识文档版本
CREATE TABLE kb_document (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  series_id uuid NOT NULL,
  version int NOT NULL,
  file_id uuid NOT NULL,
  ir_ref uuid,
  risk jsonb NOT NULL,
  UNIQUE (series_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_document IS '知识文档版本';
COMMENT ON COLUMN kb_document.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_document.dataset_id IS '数据集标识';
COMMENT ON COLUMN kb_document.series_id IS '同一业务对象多版本共享的标识';
COMMENT ON COLUMN kb_document.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN kb_document.file_id IS '文件对象标识';
COMMENT ON COLUMN kb_document.ir_ref IS '解析产生的统一文档结构文件引用';
COMMENT ON COLUMN kb_document.risk IS '风险标签及复核信息';
COMMENT ON COLUMN kb_document.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_document.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_document.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_document.updated_at IS '最近修改时间（UTC）';

-- 候选索引与构建清单
CREATE TABLE kb_index (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  pipeline_id uuid NOT NULL,
  vector_space text NOT NULL,
  expected jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_index IS '候选索引与构建清单';
COMMENT ON COLUMN kb_index.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_index.dataset_id IS '数据集标识';
COMMENT ON COLUMN kb_index.pipeline_id IS '固定的流水线版本标识';
COMMENT ON COLUMN kb_index.vector_space IS '模型、维度与预处理共同确定的向量空间';
COMMENT ON COLUMN kb_index.expected IS '发布前核对的文档与批次清单';
COMMENT ON COLUMN kb_index.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_index.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_index.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_index.updated_at IS '最近修改时间（UTC）';

-- 入库阶段批次
CREATE TABLE ingest_batch (
  id uuid PRIMARY KEY,
  document_id uuid NOT NULL,
  index_id uuid NOT NULL,
  batch int NOT NULL,
  stage text NOT NULL,
  result jsonb NOT NULL,
  UNIQUE (document_id,index_id,batch,stage),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ingest_batch IS '入库阶段批次';
COMMENT ON COLUMN ingest_batch.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ingest_batch.document_id IS '知识文档版本标识';
COMMENT ON COLUMN ingest_batch.index_id IS '索引版本标识';
COMMENT ON COLUMN ingest_batch.batch IS '批次序号';
COMMENT ON COLUMN ingest_batch.stage IS '流水线阶段';
COMMENT ON COLUMN ingest_batch.result IS '步骤或批次结果及异常摘要';
COMMENT ON COLUMN ingest_batch.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ingest_batch.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ingest_batch.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ingest_batch.updated_at IS '最近修改时间（UTC）';

-- 知识切片与检索索引
CREATE TABLE kb_chunk (
  id uuid PRIMARY KEY,
  index_id uuid NOT NULL,
  document_id uuid NOT NULL,
  ordinal int NOT NULL,
  body text NOT NULL,
  locator jsonb NOT NULL,
  search tsvector NOT NULL,
  embedding vector NOT NULL,
  parent_id uuid,
  UNIQUE (index_id,document_id,ordinal),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_chunk IS '知识切片与检索索引';
COMMENT ON COLUMN kb_chunk.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_chunk.index_id IS '索引版本标识';
COMMENT ON COLUMN kb_chunk.document_id IS '知识文档版本标识';
COMMENT ON COLUMN kb_chunk.ordinal IS '文档内稳定的切片序号';
COMMENT ON COLUMN kb_chunk.body IS '清洗后的切片文本';
COMMENT ON COLUMN kb_chunk.locator IS '原始位置及定位信息';
COMMENT ON COLUMN kb_chunk.search IS '全文检索分词向量';
COMMENT ON COLUMN kb_chunk.embedding IS '语义向量，限定同一向量空间比较';
COMMENT ON COLUMN kb_chunk.parent_id IS '所属父块标识，空值表示根切片';
COMMENT ON COLUMN kb_chunk.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_chunk.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_chunk.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_chunk.updated_at IS '最近修改时间（UTC）';

-- 检索排名与耗时追踪
CREATE TABLE retrieval_trace (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  index_ids jsonb NOT NULL,
  ranks jsonb NOT NULL,
  elapsed_ms int NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE retrieval_trace IS '检索排名与耗时追踪';
COMMENT ON COLUMN retrieval_trace.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN retrieval_trace.space_id IS '归属空间标识';
COMMENT ON COLUMN retrieval_trace.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN retrieval_trace.index_ids IS '本次检索涉及的索引版本';
COMMENT ON COLUMN retrieval_trace.ranks IS '各路召回排名和融合得分';
COMMENT ON COLUMN retrieval_trace.elapsed_ms IS '端到端耗时（毫秒）';
COMMENT ON COLUMN retrieval_trace.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN retrieval_trace.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN retrieval_trace.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN retrieval_trace.updated_at IS '最近修改时间（UTC）';

-- 召回评测基线
CREATE TABLE eval_retrieval (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  index_id uuid NOT NULL,
  cases jsonb NOT NULL,
  scores jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE eval_retrieval IS '召回评测基线';
COMMENT ON COLUMN eval_retrieval.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN eval_retrieval.dataset_id IS '数据集标识';
COMMENT ON COLUMN eval_retrieval.index_id IS '索引版本标识';
COMMENT ON COLUMN eval_retrieval.cases IS '测试输入与标注集合';
COMMENT ON COLUMN eval_retrieval.scores IS '按指标汇总的得分';
COMMENT ON COLUMN eval_retrieval.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN eval_retrieval.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN eval_retrieval.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN eval_retrieval.updated_at IS '最近修改时间（UTC）';

-- 应用草稿与线上版本指针
CREATE TABLE app_definition (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  name text NOT NULL,
  kind text NOT NULL,
  draft jsonb NOT NULL,
  active_release_id uuid,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE app_definition IS '应用草稿与线上版本指针';
COMMENT ON COLUMN app_definition.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN app_definition.space_id IS '归属空间标识';
COMMENT ON COLUMN app_definition.name IS '显示名称';
COMMENT ON COLUMN app_definition.kind IS '业务分类';
COMMENT ON COLUMN app_definition.draft IS '可编辑的应用配置';
COMMENT ON COLUMN app_definition.active_release_id IS '当前生效的发布指针';
COMMENT ON COLUMN app_definition.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN app_definition.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN app_definition.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN app_definition.updated_at IS '最近修改时间（UTC）';

-- 应用不可变发行版本
CREATE TABLE app_release (
  id uuid PRIMARY KEY,
  app_id uuid NOT NULL,
  version int NOT NULL,
  snapshot jsonb NOT NULL,
  digest text NOT NULL,
  UNIQUE (app_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE app_release IS '应用不可变发行版本';
COMMENT ON COLUMN app_release.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN app_release.app_id IS '所属应用标识';
COMMENT ON COLUMN app_release.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN app_release.snapshot IS '执行时冻结的配置快照';
COMMENT ON COLUMN app_release.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN app_release.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN app_release.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN app_release.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN app_release.updated_at IS '最近修改时间（UTC）';

-- 用户私有会话
CREATE TABLE memory_conversation (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid NOT NULL,
  summary text,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE memory_conversation IS '用户私有会话';
COMMENT ON COLUMN memory_conversation.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN memory_conversation.owner_id IS '所属用户标识';
COMMENT ON COLUMN memory_conversation.space_id IS '归属空间标识';
COMMENT ON COLUMN memory_conversation.summary IS '内容摘要';
COMMENT ON COLUMN memory_conversation.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN memory_conversation.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN memory_conversation.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN memory_conversation.updated_at IS '最近修改时间（UTC）';

-- 会话消息
CREATE TABLE memory_message (
  id uuid PRIMARY KEY,
  conversation_id uuid NOT NULL,
  seq bigint NOT NULL,
  role text NOT NULL,
  parts jsonb NOT NULL,
  UNIQUE (conversation_id,seq),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE memory_message IS '会话消息';
COMMENT ON COLUMN memory_message.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN memory_message.conversation_id IS '用户会话标识';
COMMENT ON COLUMN memory_message.seq IS '同一聚合内递增序号';
COMMENT ON COLUMN memory_message.role IS '消息角色，如用户、助手或工具';
COMMENT ON COLUMN memory_message.parts IS '有序消息片段及文件引用';
COMMENT ON COLUMN memory_message.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN memory_message.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN memory_message.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN memory_message.updated_at IS '最近修改时间（UTC）';

-- 业务运行实例
CREATE TABLE run_instance (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid NOT NULL,
  release_id uuid NOT NULL,
  conversation_id uuid,
  budget jsonb NOT NULL,
  snapshot jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_instance IS '业务运行实例';
COMMENT ON COLUMN run_instance.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_instance.owner_id IS '所属用户标识';
COMMENT ON COLUMN run_instance.space_id IS '归属空间标识';
COMMENT ON COLUMN run_instance.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN run_instance.conversation_id IS '用户会话标识';
COMMENT ON COLUMN run_instance.budget IS '运行预算上限和预占信息';
COMMENT ON COLUMN run_instance.snapshot IS '执行时冻结的配置快照';
COMMENT ON COLUMN run_instance.state IS '运行状态，外部动作回执不明时进入NEEDS_RECONCILIATION';
COMMENT ON COLUMN run_instance.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_instance.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_instance.updated_at IS '最近修改时间（UTC）';

-- 运行步骤及尝试
CREATE TABLE run_step (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  path text NOT NULL,
  attempt int NOT NULL,
  result jsonb NOT NULL,
  UNIQUE (run_id,path,attempt),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_step IS '运行步骤及尝试';
COMMENT ON COLUMN run_step.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_step.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_step.path IS '含分支与迭代序号的步骤路径';
COMMENT ON COLUMN run_step.attempt IS '第几次执行';
COMMENT ON COLUMN run_step.result IS '步骤或批次结果及异常摘要';
COMMENT ON COLUMN run_step.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_step.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_step.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_step.updated_at IS '最近修改时间（UTC）';

-- 运行事件流
CREATE TABLE run_event (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  seq bigint NOT NULL,
  event_type text NOT NULL,
  data jsonb NOT NULL,
  UNIQUE (run_id,seq),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_event IS '运行事件流';
COMMENT ON COLUMN run_event.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_event.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_event.seq IS '同一聚合内递增序号';
COMMENT ON COLUMN run_event.event_type IS '事件类型';
COMMENT ON COLUMN run_event.data IS '事件载荷，不含敏感凭证明文';
COMMENT ON COLUMN run_event.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_event.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_event.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_event.updated_at IS '最近修改时间（UTC）';

-- 运行恢复检查点
CREATE TABLE run_checkpoint (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  seq bigint NOT NULL,
  frame jsonb NOT NULL,
  UNIQUE (run_id,seq),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_checkpoint IS '运行恢复检查点';
COMMENT ON COLUMN run_checkpoint.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_checkpoint.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_checkpoint.seq IS '同一聚合内递增序号';
COMMENT ON COLUMN run_checkpoint.frame IS '可恢复帧与序列化格式版本';
COMMENT ON COLUMN run_checkpoint.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_checkpoint.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_checkpoint.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_checkpoint.updated_at IS '最近修改时间（UTC）';

-- 外部工具调用意图与回执
CREATE TABLE ext_invocation (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  action_key text NOT NULL,
  digest text NOT NULL,
  expires_at timestamptz NOT NULL,
  receipt jsonb,
  UNIQUE (run_id,action_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_invocation IS '外部工具调用意图与回执';
COMMENT ON COLUMN ext_invocation.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_invocation.run_id IS '关联运行实例标识';
COMMENT ON COLUMN ext_invocation.action_key IS '外部动作幂等键';
COMMENT ON COLUMN ext_invocation.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN ext_invocation.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN ext_invocation.receipt IS '脱敏执行回执';
COMMENT ON COLUMN ext_invocation.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_invocation.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_invocation.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_invocation.updated_at IS '最近修改时间（UTC）';

-- 观测跨度
CREATE TABLE obs_span (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  parent_id uuid,
  operation text NOT NULL,
  duration_ms int NOT NULL,
  attrs jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE obs_span IS '观测跨度';
COMMENT ON COLUMN obs_span.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN obs_span.run_id IS '关联运行实例标识';
COMMENT ON COLUMN obs_span.parent_id IS '上级记录标识';
COMMENT ON COLUMN obs_span.operation IS '观测操作名称';
COMMENT ON COLUMN obs_span.duration_ms IS '持续时间（毫秒）';
COMMENT ON COLUMN obs_span.attrs IS '脱敏属性集合';
COMMENT ON COLUMN obs_span.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN obs_span.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN obs_span.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN obs_span.updated_at IS '最近修改时间（UTC）';

CREATE UNIQUE INDEX space_default ON space(owner_id) WHERE is_default;
COMMENT ON INDEX space_default IS '每位用户只能有一个默认个人空间';

CREATE INDEX job_ready ON job_execution(state,available_at,lease_until);
COMMENT ON INDEX job_ready IS '按状态及可用时间领取任务';

CREATE INDEX upload_expiry ON file_upload(state,expires_at);
COMMENT ON INDEX upload_expiry IS '查找到期上传并复核任务租约';


CREATE INDEX kb_fts ON kb_chunk USING gin(search);
COMMENT ON INDEX kb_fts IS '切片全文检索';

CREATE INDEX run_owner ON run_instance(space_id,owner_id,created_at);
COMMENT ON INDEX run_owner IS '个人任务按空间与创建时间分页';

-- 权限、生命周期及恢复所需的辅助结构
-- 个人偏好
CREATE TABLE sys_preference (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL,
  locale text NOT NULL,
  theme text NOT NULL,
  memory_enabled boolean NOT NULL,
  UNIQUE (user_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_preference IS '个人偏好';
COMMENT ON COLUMN sys_preference.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_preference.user_id IS '本地用户标识';
COMMENT ON COLUMN sys_preference.locale IS '界面语言';
COMMENT ON COLUMN sys_preference.theme IS '主题偏好';
COMMENT ON COLUMN sys_preference.memory_enabled IS '是否允许长期记忆';
COMMENT ON COLUMN sys_preference.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_preference.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_preference.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_preference.updated_at IS '最近修改时间（UTC）';

-- 登录会话
CREATE TABLE sys_session (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL,
  token_digest text NOT NULL,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  UNIQUE (token_digest),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_session IS '登录会话';
COMMENT ON COLUMN sys_session.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_session.user_id IS '本地用户标识';
COMMENT ON COLUMN sys_session.token_digest IS '会话令牌校验摘要';
COMMENT ON COLUMN sys_session.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN sys_session.revoked_at IS '撤销生效时间';
COMMENT ON COLUMN sys_session.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_session.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_session.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_session.updated_at IS '最近修改时间（UTC）';

-- 资源授权目录
CREATE TABLE sys_resource (
  id uuid PRIMARY KEY,
  resource_id uuid NOT NULL,
  kind text NOT NULL,
  owner_id uuid NOT NULL,
  space_id uuid,
  visibility text NOT NULL,
  auth_epoch bigint NOT NULL,
  UNIQUE (resource_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_resource IS '资源授权目录';
COMMENT ON COLUMN sys_resource.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_resource.resource_id IS '授权资源标识';
COMMENT ON COLUMN sys_resource.kind IS '业务分类';
COMMENT ON COLUMN sys_resource.owner_id IS '所属用户标识';
COMMENT ON COLUMN sys_resource.space_id IS '归属空间标识';
COMMENT ON COLUMN sys_resource.visibility IS '可见范围，私有、空间或指定成员';
COMMENT ON COLUMN sys_resource.auth_epoch IS '授权代次，成员变更时递增';
COMMENT ON COLUMN sys_resource.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_resource.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_resource.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_resource.updated_at IS '最近修改时间（UTC）';

-- 资源级访问控制条目
CREATE TABLE sys_resource_acl (
  id uuid PRIMARY KEY,
  resource_id uuid NOT NULL,
  principal_kind text NOT NULL,
  principal_id uuid NOT NULL,
  actions jsonb NOT NULL,
  expires_at timestamptz,
  UNIQUE (resource_id,principal_kind,principal_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_resource_acl IS '资源级访问控制条目';
COMMENT ON COLUMN sys_resource_acl.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_resource_acl.resource_id IS '授权资源标识';
COMMENT ON COLUMN sys_resource_acl.principal_kind IS '授权主体类型';
COMMENT ON COLUMN sys_resource_acl.principal_id IS '授权主体标识';
COMMENT ON COLUMN sys_resource_acl.actions IS '获准执行的动作集合';
COMMENT ON COLUMN sys_resource_acl.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN sys_resource_acl.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_resource_acl.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_resource_acl.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_resource_acl.updated_at IS '最近修改时间（UTC）';

-- 私人资源定向分享
CREATE TABLE sys_share (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  resource_id uuid NOT NULL,
  recipient_id uuid NOT NULL,
  allowed_fields jsonb NOT NULL,
  expires_at timestamptz NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE sys_share IS '私人资源定向分享';
COMMENT ON COLUMN sys_share.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN sys_share.owner_id IS '所属用户标识';
COMMENT ON COLUMN sys_share.resource_id IS '授权资源标识';
COMMENT ON COLUMN sys_share.recipient_id IS '分享接收人标识';
COMMENT ON COLUMN sys_share.allowed_fields IS '允许分享的字段白名单';
COMMENT ON COLUMN sys_share.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN sys_share.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN sys_share.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN sys_share.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN sys_share.updated_at IS '最近修改时间（UTC）';

-- 文件扫描记录
CREATE TABLE file_scan (
  id uuid PRIMARY KEY,
  upload_id uuid NOT NULL,
  object_version text NOT NULL,
  engine_version text NOT NULL,
  verdict text NOT NULL,
  evidence_ref uuid,
  checked_at timestamptz NOT NULL,
  UNIQUE (upload_id,object_version,engine_version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_scan IS '文件扫描记录';
COMMENT ON COLUMN file_scan.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_scan.upload_id IS '上传会话标识';
COMMENT ON COLUMN file_scan.object_version IS '操作所针对的不可变存储版本';
COMMENT ON COLUMN file_scan.engine_version IS '扫描引擎和规则库版本';
COMMENT ON COLUMN file_scan.verdict IS '文件安全判定结果';
COMMENT ON COLUMN file_scan.evidence_ref IS '受限扫描报告引用';
COMMENT ON COLUMN file_scan.checked_at IS '扫描完成时间';
COMMENT ON COLUMN file_scan.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_scan.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_scan.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_scan.updated_at IS '最近修改时间（UTC）';

-- 文件晋升与补偿状态
CREATE TABLE file_promotion (
  id uuid PRIMARY KEY,
  upload_id uuid NOT NULL,
  file_id uuid,
  source_version text NOT NULL,
  target_key text NOT NULL,
  lease_until timestamptz,
  UNIQUE (upload_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE file_promotion IS '文件晋升与补偿状态';
COMMENT ON COLUMN file_promotion.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN file_promotion.upload_id IS '上传会话标识';
COMMENT ON COLUMN file_promotion.file_id IS '文件对象标识';
COMMENT ON COLUMN file_promotion.source_version IS '来源版本';
COMMENT ON COLUMN file_promotion.target_key IS '正式区目标对象键';
COMMENT ON COLUMN file_promotion.lease_until IS '当前执行者租约截止时间';
COMMENT ON COLUMN file_promotion.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN file_promotion.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN file_promotion.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN file_promotion.updated_at IS '最近修改时间（UTC）';

-- 知识来源
CREATE TABLE kb_source (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  kind text NOT NULL,
  locator text NOT NULL,
  credential_id uuid,
  cursor_value text,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_source IS '知识来源';
COMMENT ON COLUMN kb_source.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_source.dataset_id IS '数据集标识';
COMMENT ON COLUMN kb_source.kind IS '业务分类';
COMMENT ON COLUMN kb_source.locator IS '原始位置及定位信息';
COMMENT ON COLUMN kb_source.credential_id IS '受管凭证标识';
COMMENT ON COLUMN kb_source.cursor_value IS '上次同步位置';
COMMENT ON COLUMN kb_source.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_source.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_source.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_source.updated_at IS '最近修改时间（UTC）';

-- 内容安全与质量复核
CREATE TABLE kb_review (
  id uuid PRIMARY KEY,
  document_id uuid NOT NULL,
  digest text NOT NULL,
  findings jsonb NOT NULL,
  reviewer_id uuid,
  decision text,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_review IS '内容安全与质量复核';
COMMENT ON COLUMN kb_review.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_review.document_id IS '知识文档版本标识';
COMMENT ON COLUMN kb_review.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN kb_review.findings IS '风险发现及原始位置';
COMMENT ON COLUMN kb_review.reviewer_id IS '复核用户标识';
COMMENT ON COLUMN kb_review.decision IS '审批决定';
COMMENT ON COLUMN kb_review.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_review.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_review.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_review.updated_at IS '最近修改时间（UTC）';

-- 知识库流水线绑定
CREATE TABLE kb_pipeline_binding (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL,
  pipeline_id uuid NOT NULL,
  purpose text NOT NULL,
  overrides jsonb NOT NULL,
  UNIQUE (dataset_id,purpose),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_pipeline_binding IS '知识库流水线绑定';
COMMENT ON COLUMN kb_pipeline_binding.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_pipeline_binding.dataset_id IS '数据集标识';
COMMENT ON COLUMN kb_pipeline_binding.pipeline_id IS '固定的流水线版本标识';
COMMENT ON COLUMN kb_pipeline_binding.purpose IS '引用用途';
COMMENT ON COLUMN kb_pipeline_binding.overrides IS '允许局部覆盖的参数';
COMMENT ON COLUMN kb_pipeline_binding.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_pipeline_binding.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_pipeline_binding.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_pipeline_binding.updated_at IS '最近修改时间（UTC）';

-- 消息引用与原文位置
CREATE TABLE kb_citation (
  id uuid PRIMARY KEY,
  message_id uuid NOT NULL,
  chunk_id uuid NOT NULL,
  answer_range jsonb NOT NULL,
  source_version int NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kb_citation IS '消息引用与原文位置';
COMMENT ON COLUMN kb_citation.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN kb_citation.message_id IS '被引用关联的消息标识';
COMMENT ON COLUMN kb_citation.chunk_id IS '证据切片标识';
COMMENT ON COLUMN kb_citation.answer_range IS '回答中引用覆盖的字符区间';
COMMENT ON COLUMN kb_citation.source_version IS '来源版本';
COMMENT ON COLUMN kb_citation.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN kb_citation.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN kb_citation.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN kb_citation.updated_at IS '最近修改时间（UTC）';

-- 调度配置历史
CREATE TABLE job_history (
  id uuid PRIMARY KEY,
  definition_id uuid NOT NULL,
  version int NOT NULL,
  snapshot jsonb NOT NULL,
  actor_id uuid NOT NULL,
  UNIQUE (definition_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE job_history IS '调度配置历史';
COMMENT ON COLUMN job_history.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN job_history.definition_id IS '对应定义标识';
COMMENT ON COLUMN job_history.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN job_history.snapshot IS '执行时冻结的配置快照';
COMMENT ON COLUMN job_history.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN job_history.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN job_history.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN job_history.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN job_history.updated_at IS '最近修改时间（UTC）';

-- 事务事件待投递箱
CREATE TABLE job_outbox (
  id uuid PRIMARY KEY,
  aggregate_id uuid NOT NULL,
  seq bigint NOT NULL,
  event_type text NOT NULL,
  payload jsonb NOT NULL,
  attempts int NOT NULL,
  UNIQUE (aggregate_id,seq),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE job_outbox IS '事务事件待投递箱';
COMMENT ON COLUMN job_outbox.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN job_outbox.aggregate_id IS '产生事件的聚合标识';
COMMENT ON COLUMN job_outbox.seq IS '同一聚合内递增序号';
COMMENT ON COLUMN job_outbox.event_type IS '事件类型';
COMMENT ON COLUMN job_outbox.payload IS '待投递的脱敏事件数据';
COMMENT ON COLUMN job_outbox.attempts IS '已执行尝试次数';
COMMENT ON COLUMN job_outbox.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN job_outbox.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN job_outbox.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN job_outbox.updated_at IS '最近修改时间（UTC）';

-- 工具审批决定
CREATE TABLE run_approval (
  id uuid PRIMARY KEY,
  invocation_id uuid NOT NULL,
  approver_id uuid NOT NULL,
  digest text NOT NULL,
  decision text NOT NULL,
  decided_at timestamptz NOT NULL,
  UNIQUE (invocation_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_approval IS '工具审批决定';
COMMENT ON COLUMN run_approval.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_approval.invocation_id IS '工具调用意图标识';
COMMENT ON COLUMN run_approval.approver_id IS '作出决定的用户标识';
COMMENT ON COLUMN run_approval.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN run_approval.decision IS '审批决定';
COMMENT ON COLUMN run_approval.decided_at IS '审批时间';
COMMENT ON COLUMN run_approval.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_approval.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_approval.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_approval.updated_at IS '最近修改时间（UTC）';

-- 运行产物版本
CREATE TABLE run_artifact (
  id uuid PRIMARY KEY,
  run_id uuid NOT NULL,
  file_id uuid NOT NULL,
  version int NOT NULL,
  purpose text NOT NULL,
  UNIQUE (run_id,file_id,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE run_artifact IS '运行产物版本';
COMMENT ON COLUMN run_artifact.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN run_artifact.run_id IS '关联运行实例标识';
COMMENT ON COLUMN run_artifact.file_id IS '文件对象标识';
COMMENT ON COLUMN run_artifact.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN run_artifact.purpose IS '引用用途';
COMMENT ON COLUMN run_artifact.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN run_artifact.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN run_artifact.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN run_artifact.updated_at IS '最近修改时间（UTC）';

ALTER TABLE space_member ADD CHECK (role IN ('OWNER','EDITOR','VIEWER'));

ALTER TABLE file_upload ADD CHECK (byte_size > 0);

ALTER TABLE file_object ADD COLUMN visibility_key text NOT NULL;
COMMENT ON COLUMN file_object.visibility_key IS '文件去重所需的可见范围标识';
CREATE INDEX file_hash ON file_object(space_id,visibility_key,digest);
COMMENT ON INDEX file_hash IS '在同一空间和可见范围内按摘要查重';

ALTER TABLE model_definition ADD COLUMN defaults jsonb NOT NULL DEFAULT '{}';
COMMENT ON COLUMN model_definition.defaults IS '默认调用参数';

ALTER TABLE kb_chunk ADD COLUMN metadata jsonb NOT NULL DEFAULT '{}';
COMMENT ON COLUMN kb_chunk.metadata IS '过滤和追溯使用的元数据';

CREATE INDEX outbox_pending ON job_outbox(state,created_at);
COMMENT ON INDEX outbox_pending IS '扫描待投递事件';

CREATE INDEX acl_lookup ON sys_resource_acl(principal_id,resource_id);
COMMENT ON INDEX acl_lookup IS '按主体复核资源授权';

CREATE INDEX scan_lookup ON file_scan(upload_id,checked_at);
COMMENT ON INDEX scan_lookup IS '检索指定上传的最近扫描结果';

CREATE INDEX space_resources ON sys_resource(space_id,kind,state);
COMMENT ON INDEX space_resources IS '按空间列出指定类别的可用资源';

CREATE INDEX event_feed ON run_instance(owner_id,updated_at);
COMMENT ON INDEX event_feed IS '个人任务按更新时间同步';
