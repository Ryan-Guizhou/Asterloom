# Asterloom 快速开始

[English README](README.en.md) · [项目介绍](README.md) · [路线图](ROADMAP.md)

## 个人私有版

适用于单机、单实例和一位所有者。准备 Docker Desktop 或 Docker Engine + Compose v2，以及支持 Chat Completions 的模型服务。所有业务页面使用同源的 Spring Boot 服务。数据库只接入 Compose 内部网络。

### 配置和启动

在仓库根目录执行。首次部署才复制模板，已有配置请保留。

```powershell
cd deploy
if (!(Test-Path .env)) { Copy-Item .env.example .env }
notepad .env
```

Linux 可在 deploy 目录运行 `test -f .env || cp .env.example .env`，并执行 `chmod 600 .env`。逐项填写以下配置。不要提交 .env，不要把密钥放到网页或聊天记录里。使用单引号保护含特殊字符的值。

| 变量 | 如何填写 |
| --- | --- |
| POSTGRES_ADMIN_PASSWORD | 数据库初始管理员密码 |
| AGENT_DB_PASSWORD | 应用数据库密码，与管理员密码分开设置 |
| ADMIN_PASSWORD | 网页登录密码，16 至 256 字符。建议三个密码分别使用随机生成的 32 字符以上字符串 |
| MODEL_URL | API 根地址，通常以 /v1 结束。外部服务使用 HTTPS。Docker Desktop 访问宿主机上的本地服务可使用 http://host.docker.internal:11434/v1，确保服务允许容器访问 |
| MODEL_KEY | 服务商密钥。仅无鉴权的本地服务可留空 |
| CHAT_MODELS | 一个或多个实际开通的模型 ID，用英文逗号分隔。需支持非流式 /chat/completions 和 max_tokens |
| EMBED_MODEL | 可选，服务需同时支持 /embeddings 浮点向量和批量输入。留空使用词项检索 |
| AGENT_PORT | 宿主机端口，默认 8080 |
| COOKIE_SECURE | 本机 HTTP 保持 false，HTTPS 反向代理设为 true |

```bash
docker compose -f personal.yml config -q
docker compose -f personal.yml up -d --build --wait
docker compose -f personal.yml ps
```

打开 [个人工作区](http://127.0.0.1:8080/)，用 ADMIN_PASSWORD 登录。模型配置变更后再次执行 up 命令，登录会话将失效。数据库角色只在首次初始化时创建，已存在的数据卷需要在数据库中同步轮换密码。个人版使用独立卷，不自动导入开发库。

### 上线前验收

1. 选择模型进行两轮对话，刷新页面后从左侧重新打开会话。确认能看到回答与步骤耗时，模型未返回用量时 token 计数显示为 0。
2. 工作室上传一份 UTF-8 的 Markdown 或 TXT，最多 400 KB 且不超过 10 万 UTF-16 单元。测试检索后用知识问答提问，核对引用原文。更换向量模型后旧资料需要删除重导。文档名唯一，删除不清除已有会话中的证据快照。
3. 新建工作流，选中检索，填写一至五条顺序指令并发布。切回对话选择版本运行，展开追踪核对检索及每一步。重新发布同名工作流生成新版本，旧版本仍可选择。流程只允许检索和模型调用。
4. 退出后验证无法读取历史。重启 app 后再次登录检查持久化。启动时未完成的运行会标为 INTERRUPTED，不自动重复计费调用。长请求按每次模型调用 60 秒超时，反向代理需允许足够的总耗时。
5. 检查模型服务的数据保留政策。会话、证据、工作流和文档在 PostgreSQL 中以明文保存。启用向量时全文切片发送给模型服务，对话会发送最近最多六轮及所选证据。不要导入不允许外发的资料。引用编号校验不能保证事实正确。
6. 保持端口仅绑定本机。远程访问应使用受控网络、HTTPS 和访问控制。单实例同时最多四个运行。该版本不支持共享账户下的用户隔离或多实例部署。

### 维护与恢复

在 deploy 目录执行。使用容器内备份和文件复制，避免 Windows PowerShell 重定向二进制数据。备份单独加密保存，并同时保留当前版本、配置和密钥。

```bash
docker compose -f personal.yml exec -T postgres pg_dump -U postgres -d asterloom -Fc -f /tmp/workspace.dump
docker compose -f personal.yml cp postgres:/tmp/workspace.dump ./workspace.dump
docker compose -f personal.yml exec -T postgres rm /tmp/workspace.dump
docker compose -f personal.yml logs --tail=100 app
docker compose -f personal.yml stop
```

恢复演练时使用**全新项目名和空卷**，先停止旧实例以释放端口，保留旧卷。完成恢复后启动相同版本并重新验收。恢复失败时停止演练项目，启动原项目。升级前同样先备份，避免以旧程序直接读写已升级的库。

```bash
docker compose -p asterloom-restore -f personal.yml up -d --wait postgres
docker compose -p asterloom-restore -f personal.yml cp ./workspace.dump postgres:/tmp/workspace.dump
docker compose -p asterloom-restore -f personal.yml exec -T postgres pg_restore --exit-on-error -U postgres -d asterloom /tmp/workspace.dump
docker compose -p asterloom-restore -f personal.yml up -d --build --wait
```

## 本地开发与基础健康检查

以下步骤使用 local 或单独的 postgres 配置。业务接口需要同时激活 postgres,personal，并向 Java 进程传入上述环境变量。

## 1. 准备环境

| 工具 | 要求 | 检查命令 |
| --- | --- | --- |
| JDK | 21，且低于 22 | `java -version` |
| Maven | 3.9.x，且低于 4 | `mvn -version` |
| Node.js | 22.12 及以上，且属于 22.x | `node -v` |
| npm | 随 Node.js 22 安装 | `npm -v` |

`java -version` 和 `mvn -version` 里的 Java 必须是同一套 JDK 21。如果终端仍指向 JDK 8 或 Maven 3.8，构建会在版本检查处停止。先改 `JAVA_HOME`，再新开一个终端。

默认 `local` Profile 不需要模型 API Key、数据库、Redis、Nacos 或 Docker。

## 2. 取得代码

```bash
git clone https://github.com/Ryan-Guizhou/Asterloom.git
cd Asterloom
```

已经在仓库目录中时，跳过克隆，直接从下一步开始。

## 3. 启动后端

在仓库根目录执行：

```bash
mvn -B -ntp clean verify
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

看到星织启动 banner，并且日志停留在已启动状态后，打开：

http://127.0.0.1:8080/actuator/health

预期响应：

```json
{"status":"UP"}
```

这个结果只说明进程健康。保持这个终端运行。

默认监听 `127.0.0.1:8080`。需要改端口时，启动前设置环境变量。

Bash：

```bash
export AGENT_PORT=8081
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Windows PowerShell：

```powershell
$env:AGENT_PORT = '8081'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

端口改过之后，同步修改 [asterloom-ui/vite.config.ts](asterloom-ui/vite.config.ts) 里的代理地址。

## 4. 启动界面

另开一个终端，在仓库根目录执行：

```bash
cd asterloom-ui
npm ci
npm run dev
```

打开 http://127.0.0.1:5173/ 。

- AI Client：http://127.0.0.1:5173/#/client
- Studio：http://127.0.0.1:5173/#/studio

默认 local 模式仅用于检查基础服务。业务界面需要按上文启用个人版。

## 5. 把界面打进同一个 JAR（可选）

先停掉第 3 步的后端。在仓库根目录执行：

```bash
cd asterloom-ui
npm ci
npm run build
cd ..
mvn -B -ntp -Pweb-assets -pl asterloom-server -am clean package
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

然后只开 http://127.0.0.1:8080/ 。两个入口仍通过 hash 路由访问：`/#/client` 和 `/#/studio`。

## 6. 启用 PostgreSQL（可选）

需要 Docker 与 Compose v2。数据库只用于后续开发，当前迁移只启用 `vector` 扩展，没有业务表。

在 `deploy/` 目录复制环境文件。

Bash：

```bash
cd deploy
cp .env.example .env
```

Windows PowerShell：

```powershell
cd deploy
Copy-Item .env.example .env
```

编辑 `deploy/.env`，填写 `AGENT_DB_PASSWORD`。不要提交这个文件。然后在 `deploy/` 执行：

```bash
docker compose up -d
```

PostgreSQL 监听 `127.0.0.1:5432`，库名和用户名都是 `asterloom`。

停掉使用 `local` Profile 的后端，回到仓库根目录，用同一个密码启动。Compose 不会把 `.env` 自动带进当前终端。

Bash：

```bash
export SPRING_PROFILES_ACTIVE=postgres
export AGENT_DB_PASSWORD='<你的本地密码>'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

Windows PowerShell：

```powershell
$env:SPRING_PROFILES_ACTIVE = 'postgres'
$env:AGENT_DB_PASSWORD = '<你的本地密码>'
java -jar asterloom-server/target/asterloom-server-1.0.0-SNAPSHOT.jar
```

不要同时启用 `local` 和 `postgres`。如果改了库名或用户名，同时设置 `AGENT_DB_URL` 和 `AGENT_DB_USER`。

## 常见问题

| 现象 | 处理 |
| --- | --- |
| Maven 提示 Java 不在 `[21,22)` 或 Maven 不在 `[3.9,4)` | 安装 JDK 21 与 Maven 3.9，并让当前终端的 `JAVA_HOME` 指向 JDK 21 |
| `8080` 或 `5173` 已被占用 | 关闭占用进程，或按第 3 步修改后端端口和 Vite 代理。前端端口在 `vite.config.ts` 中是固定的 `5173` |
| `npm ci` 失败 | 确认当前目录是 `asterloom-ui`，并且 Node.js 属于 22.x |
| 健康检查打不开 | 确认后端终端仍在运行，地址是 `http://127.0.0.1:8080/actuator/health` |
| `postgres` Profile 启动失败 | 确认数据库容器健康、密码与 `deploy/.env` 一致，且没有同时激活 `local` |

## 下一步

- 项目说明：[README.md](README.md)
- 版本范围：[ROADMAP.md](ROADMAP.md)
- 仓库约定：[AGENTS.md](AGENTS.md)
