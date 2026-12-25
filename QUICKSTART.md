# Asterloom 快速开始

[English README](README.en.md) · [项目介绍](README.md) · [路线图](ROADMAP.md)

这份说明只覆盖当前仓库能启动的工程：后端健康检查、AI Client / Studio 页面骨架，以及可选的 PostgreSQL。它还不包含模型对话、Agent 执行或知识检索。

正式交付目标为 Docker Compose，当前 Compose 只包含 PostgreSQL。五个版本均为待评审设计，范围见[设计目录](docs/README.md)。在旧工作目录首次执行 clean 前，请先按[迁移核对说明](docs/ARCHITECTURE.md#section-8)保全历史资料。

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

顶栏会显示后端健康状态。Studio 里有一张可以拖拽的示例图，它不会调用模型，也不会执行工作流。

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
