-- v1.2.0 增量设计稿。按版本顺序评审后再分配 Flyway 迁移号，禁止直接覆盖现有库。
-- 扩展资源包
CREATE TABLE ext_package (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  source text NOT NULL,
  digest text NOT NULL,
  manifest jsonb NOT NULL,
  UNIQUE (space_id,digest),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_package IS '扩展资源包';
COMMENT ON COLUMN ext_package.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_package.space_id IS '归属空间标识';
COMMENT ON COLUMN ext_package.source IS '资源来源及固定版本';
COMMENT ON COLUMN ext_package.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN ext_package.manifest IS '资源清单、依赖及权限声明';
COMMENT ON COLUMN ext_package.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_package.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_package.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_package.updated_at IS '最近修改时间（UTC）';

-- 应用版本与扩展动作绑定
CREATE TABLE ext_binding (
  id uuid PRIMARY KEY,
  release_id uuid NOT NULL,
  package_id uuid NOT NULL,
  actions jsonb NOT NULL,
  UNIQUE (release_id,package_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_binding IS '应用版本与扩展动作绑定';
COMMENT ON COLUMN ext_binding.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_binding.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN ext_binding.package_id IS '不可变扩展包标识';
COMMENT ON COLUMN ext_binding.actions IS '获准执行的动作集合';
COMMENT ON COLUMN ext_binding.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_binding.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_binding.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_binding.updated_at IS '最近修改时间（UTC）';

-- 技能版本
CREATE TABLE skill_version (
  id uuid PRIMARY KEY,
  package_id uuid NOT NULL,
  author text NOT NULL,
  name text NOT NULL,
  version text NOT NULL,
  body_ref uuid NOT NULL,
  UNIQUE (package_id,name,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE skill_version IS '技能版本';
COMMENT ON COLUMN skill_version.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN skill_version.package_id IS '不可变扩展包标识';
COMMENT ON COLUMN skill_version.author IS '技能发布者';
COMMENT ON COLUMN skill_version.name IS '显示名称';
COMMENT ON COLUMN skill_version.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN skill_version.body_ref IS '技能正文文件引用';
COMMENT ON COLUMN skill_version.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN skill_version.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN skill_version.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN skill_version.updated_at IS '最近修改时间（UTC）';

-- MCP服务连接及能力目录
CREATE TABLE mcp_server (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  transport text NOT NULL,
  endpoint text NOT NULL,
  credential_id uuid,
  catalog jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE mcp_server IS 'MCP服务连接及能力目录';
COMMENT ON COLUMN mcp_server.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN mcp_server.space_id IS '归属空间标识';
COMMENT ON COLUMN mcp_server.transport IS 'MCP传输协议';
COMMENT ON COLUMN mcp_server.endpoint IS '经校验的服务地址，不含凭证';
COMMENT ON COLUMN mcp_server.credential_id IS '受管凭证标识';
COMMENT ON COLUMN mcp_server.catalog IS '远端能力目录快照';
COMMENT ON COLUMN mcp_server.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN mcp_server.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN mcp_server.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN mcp_server.updated_at IS '最近修改时间（UTC）';

-- 第三方授权连接
CREATE TABLE ext_connection (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL,
  space_id uuid,
  app_id uuid,
  provider text NOT NULL,
  scope text NOT NULL,
  credential_id uuid,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_connection IS '第三方授权连接';
COMMENT ON COLUMN ext_connection.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_connection.owner_id IS '所属用户标识';
COMMENT ON COLUMN ext_connection.space_id IS '归属空间标识';
COMMENT ON COLUMN ext_connection.app_id IS '所属应用标识';
COMMENT ON COLUMN ext_connection.provider IS '提供方类型';
COMMENT ON COLUMN ext_connection.scope IS '适用的资源边界';
COMMENT ON COLUMN ext_connection.credential_id IS '受管凭证标识';
COMMENT ON COLUMN ext_connection.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_connection.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_connection.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_connection.updated_at IS '最近修改时间（UTC）';

-- OAuth一次性事务
CREATE TABLE ext_oauth_tx (
  id uuid PRIMARY KEY,
  actor_id uuid NOT NULL,
  connection_id uuid NOT NULL,
  state_hash text NOT NULL,
  expires_at timestamptz NOT NULL,
  verifier_ref uuid NOT NULL,
  UNIQUE (state_hash),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_oauth_tx IS 'OAuth一次性事务';
COMMENT ON COLUMN ext_oauth_tx.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_oauth_tx.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN ext_oauth_tx.connection_id IS '已授权连接标识';
COMMENT ON COLUMN ext_oauth_tx.state_hash IS '一次性授权状态校验摘要';
COMMENT ON COLUMN ext_oauth_tx.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN ext_oauth_tx.verifier_ref IS '受保护的PKCE校验材料引用';
COMMENT ON COLUMN ext_oauth_tx.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_oauth_tx.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_oauth_tx.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_oauth_tx.updated_at IS '最近修改时间（UTC）';

-- 连接器调用参数摘要
CREATE TABLE ext_action (
  id uuid PRIMARY KEY,
  invocation_id uuid NOT NULL,
  connection_id uuid NOT NULL,
  action text NOT NULL,
  params_digest text NOT NULL,
  UNIQUE (invocation_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_action IS '连接器调用参数摘要';
COMMENT ON COLUMN ext_action.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_action.invocation_id IS '工具调用意图标识';
COMMENT ON COLUMN ext_action.connection_id IS '已授权连接标识';
COMMENT ON COLUMN ext_action.action IS '业务动作标识';
COMMENT ON COLUMN ext_action.params_digest IS '实际调用参数摘要';
COMMENT ON COLUMN ext_action.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_action.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_action.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_action.updated_at IS '最近修改时间（UTC）';

-- 外部事件订阅
CREATE TABLE ext_subscription (
  id uuid PRIMARY KEY,
  connection_id uuid NOT NULL,
  release_id uuid NOT NULL,
  mapping jsonb NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_subscription IS '外部事件订阅';
COMMENT ON COLUMN ext_subscription.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_subscription.connection_id IS '已授权连接标识';
COMMENT ON COLUMN ext_subscription.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN ext_subscription.mapping IS '事件字段到流程变量的映射';
COMMENT ON COLUMN ext_subscription.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_subscription.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_subscription.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_subscription.updated_at IS '最近修改时间（UTC）';

-- 外部事件去重与投递回执
CREATE TABLE ext_delivery (
  id uuid PRIMARY KEY,
  subscription_id uuid NOT NULL,
  event_key text NOT NULL,
  payload_ref uuid NOT NULL,
  run_id uuid NOT NULL,
  UNIQUE (subscription_id,event_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_delivery IS '外部事件去重与投递回执';
COMMENT ON COLUMN ext_delivery.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_delivery.subscription_id IS '事件订阅标识';
COMMENT ON COLUMN ext_delivery.event_key IS '提供方事件去重标识';
COMMENT ON COLUMN ext_delivery.payload_ref IS '受限原始事件引用';
COMMENT ON COLUMN ext_delivery.run_id IS '关联运行实例标识';
COMMENT ON COLUMN ext_delivery.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_delivery.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_delivery.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_delivery.updated_at IS '最近修改时间（UTC）';

-- 资源市场发行条目
CREATE TABLE ext_listing (
  id uuid PRIMARY KEY,
  package_id uuid NOT NULL,
  channel text NOT NULL,
  version text NOT NULL,
  digest text NOT NULL,
  UNIQUE (package_id,channel,version),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_listing IS '资源市场发行条目';
COMMENT ON COLUMN ext_listing.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_listing.package_id IS '不可变扩展包标识';
COMMENT ON COLUMN ext_listing.channel IS '市场分发频道';
COMMENT ON COLUMN ext_listing.version IS '业务发行版本，与乐观锁版本独立';
COMMENT ON COLUMN ext_listing.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN ext_listing.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_listing.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_listing.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_listing.updated_at IS '最近修改时间（UTC）';

-- 对外MCP能力清单
CREATE TABLE mcp_export (
  id uuid PRIMARY KEY,
  release_id uuid NOT NULL,
  actions jsonb NOT NULL,
  UNIQUE (release_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE mcp_export IS '对外MCP能力清单';
COMMENT ON COLUMN mcp_export.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN mcp_export.release_id IS '固定的应用发布版本标识';
COMMENT ON COLUMN mcp_export.actions IS '获准执行的动作集合';
COMMENT ON COLUMN mcp_export.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN mcp_export.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN mcp_export.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN mcp_export.updated_at IS '最近修改时间（UTC）';

-- 扩展撤权审计
CREATE TABLE ext_revocation (
  id uuid PRIMARY KEY,
  binding_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  reason text NOT NULL,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_revocation IS '扩展撤权审计';
COMMENT ON COLUMN ext_revocation.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_revocation.binding_id IS '被撤销的能力绑定';
COMMENT ON COLUMN ext_revocation.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN ext_revocation.reason IS '操作或处置原因';
COMMENT ON COLUMN ext_revocation.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_revocation.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_revocation.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_revocation.updated_at IS '最近修改时间（UTC）';

-- 权限、生命周期及恢复所需的辅助结构
-- 空间安装记录
CREATE TABLE ext_installation (
  id uuid PRIMARY KEY,
  space_id uuid NOT NULL,
  package_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  granted jsonb NOT NULL,
  digest text NOT NULL,
  UNIQUE (space_id,package_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_installation IS '空间安装记录';
COMMENT ON COLUMN ext_installation.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_installation.space_id IS '归属空间标识';
COMMENT ON COLUMN ext_installation.package_id IS '不可变扩展包标识';
COMMENT ON COLUMN ext_installation.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN ext_installation.granted IS '用户实际同意的权限范围';
COMMENT ON COLUMN ext_installation.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN ext_installation.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_installation.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_installation.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_installation.updated_at IS '最近修改时间（UTC）';

-- 扩展动作定义
CREATE TABLE ext_capability (
  id uuid PRIMARY KEY,
  package_id uuid NOT NULL,
  action text NOT NULL,
  descriptor jsonb NOT NULL,
  risk text NOT NULL,
  UNIQUE (package_id,action),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_capability IS '扩展动作定义';
COMMENT ON COLUMN ext_capability.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_capability.package_id IS '不可变扩展包标识';
COMMENT ON COLUMN ext_capability.action IS '业务动作标识';
COMMENT ON COLUMN ext_capability.descriptor IS '能力描述及输入输出约束';
COMMENT ON COLUMN ext_capability.risk IS '风险标签及复核信息';
COMMENT ON COLUMN ext_capability.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_capability.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_capability.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_capability.updated_at IS '最近修改时间（UTC）';

-- 插件运行入口
CREATE TABLE ext_plugin (
  id uuid PRIMARY KEY,
  package_id uuid NOT NULL,
  runtime text NOT NULL,
  entry_ref text NOT NULL,
  isolation jsonb NOT NULL,
  UNIQUE (package_id),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_plugin IS '插件运行入口';
COMMENT ON COLUMN ext_plugin.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_plugin.package_id IS '不可变扩展包标识';
COMMENT ON COLUMN ext_plugin.runtime IS '插件运行环境类型';
COMMENT ON COLUMN ext_plugin.entry_ref IS '审核后的插件入口引用';
COMMENT ON COLUMN ext_plugin.isolation IS '沙箱及资源隔离策略';
COMMENT ON COLUMN ext_plugin.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_plugin.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_plugin.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_plugin.updated_at IS '最近修改时间（UTC）';

-- MCP工具快照
CREATE TABLE mcp_tool (
  id uuid PRIMARY KEY,
  server_id uuid NOT NULL,
  tool_key text NOT NULL,
  schema_digest text NOT NULL,
  descriptor jsonb NOT NULL,
  UNIQUE (server_id,tool_key),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE mcp_tool IS 'MCP工具快照';
COMMENT ON COLUMN mcp_tool.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN mcp_tool.server_id IS 'MCP服务标识';
COMMENT ON COLUMN mcp_tool.tool_key IS '远端工具名称';
COMMENT ON COLUMN mcp_tool.schema_digest IS '工具协议结构摘要';
COMMENT ON COLUMN mcp_tool.descriptor IS '能力描述及输入输出约束';
COMMENT ON COLUMN mcp_tool.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN mcp_tool.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN mcp_tool.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN mcp_tool.updated_at IS '最近修改时间（UTC）';

-- 技能包资源文件
CREATE TABLE skill_resource (
  id uuid PRIMARY KEY,
  version_id uuid NOT NULL,
  relative_path text NOT NULL,
  file_id uuid NOT NULL,
  digest text NOT NULL,
  UNIQUE (version_id,relative_path),
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE skill_resource IS '技能包资源文件';
COMMENT ON COLUMN skill_resource.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN skill_resource.version_id IS '技能版本标识';
COMMENT ON COLUMN skill_resource.relative_path IS '校验后的包内相对路径';
COMMENT ON COLUMN skill_resource.file_id IS '文件对象标识';
COMMENT ON COLUMN skill_resource.digest IS '内容摘要，绑定不可变版本';
COMMENT ON COLUMN skill_resource.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN skill_resource.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN skill_resource.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN skill_resource.updated_at IS '最近修改时间（UTC）';

-- 连接器授权同意记录
CREATE TABLE ext_consent (
  id uuid PRIMARY KEY,
  connection_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  scopes jsonb NOT NULL,
  expires_at timestamptz,
  state text NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ext_consent IS '连接器授权同意记录';
COMMENT ON COLUMN ext_consent.id IS '记录主键，由服务端生成';
COMMENT ON COLUMN ext_consent.connection_id IS '已授权连接标识';
COMMENT ON COLUMN ext_consent.actor_id IS '实际操作用户标识';
COMMENT ON COLUMN ext_consent.scopes IS '允许访问的权限范围';
COMMENT ON COLUMN ext_consent.expires_at IS '失效时间（UTC）';
COMMENT ON COLUMN ext_consent.state IS '生命周期状态，受业务状态机约束';
COMMENT ON COLUMN ext_consent.revision IS '乐观锁版本，更新时比较后递增';
COMMENT ON COLUMN ext_consent.created_at IS '创建时间（UTC）';
COMMENT ON COLUMN ext_consent.updated_at IS '最近修改时间（UTC）';

CREATE INDEX list_channel ON ext_listing(channel,state,created_at);
COMMENT ON INDEX list_channel IS '按频道浏览已发布资源';

CREATE INDEX expiry_consent ON ext_consent(state,expires_at);
COMMENT ON INDEX expiry_consent IS '检查到期连接器授权';
