# MinIO：阿里云 Docker 部署与 hhjava 接入

MinIO 是兼容 S3 接口的对象存储：**桶（bucket）**装对象，**对象键（key）**标识文件。hhjava 通过 Java SDK 上传、分页列举、下载和删除；`mc` 是管理员使用的命令行客户端。

安装 **AIStor Free 单节点版**。许可证由本人申请并确认条款。[官方容器安装](https://docs.min.io/aistor/installation/container/install/)、[许可证](https://docs.min.io/aistor/operations/licenses/)。

## 1. 部署结构

```text
App → HTTPS :443 gateway → 127.0.0.1:63030 backup-file
                                      ├─ Nacos：读取连接配置
                                      ├─ user JWKS 验签 + 内部接口确认 Token 状态
                                      └─ 127.0.0.1:9000 MinIO → 私有桶 hhjava-backup
```

| 项目 | 本实例约定 |
| --- | --- |
| Docker 与持久化数据 | `/opt/hhjava-minio/compose.yaml`、`/opt/hhjava-minio/data/` |
| 许可证与管理员凭据 | `/opt/hhjava-minio/minio.license`、`secrets/root_user`、`secrets/root_password` |
| 应用凭据 | `secrets/app_user`、`secrets/app_password`，仅有指定桶权限 |
| 文件服务配置 | `/etc/hhjava/backup-file/application.yml`、`secrets.properties` |
| 文件请求入口 | `https://47.120.56.43/backup/files/...` |

MinIO API `9000` 和控制台 `9001` 仅绑定 ECS 回环地址。Mac 管理 MinIO、Nacos 和 MySQL，或运行本机 hhjava，统一按 [SSH 隧道](SSH隧道访问ECS服务.md)连接。

## 2. Mac：上传许可证与安装脚本

先确认服务器 9000/9001 未占用，且没有同名 MinIO 数据目录。以下初始化步骤只执行一次。

```sh
cd /Users/michael/Documents/java_demo/hhjava
HHJAVA_KEY=/Users/michael/Downloads/ecs260818.pem
HHJAVA_SERVER=root@47.120.56.43
ssh -i "$HHJAVA_KEY" "$HHJAVA_SERVER" 'install -d -m 700 /opt/hhjava-minio'
scp -i "$HHJAVA_KEY" /Users/michael/Downloads/minio.license scripts/ecs/prepare-minio.py scripts/ecs/configure-minio.py scripts/ecs/minio-compose.yml "$HHJAVA_SERVER:/opt/hhjava-minio/"
ssh -i "$HHJAVA_KEY" "$HHJAVA_SERVER"
```

部署模板保存在 `hhjava/scripts/ecs/`。

## 3. ECS：启动 MinIO，创建私有桶

以下命令在 **ECS root 终端**执行，任一步失败先处理，不继续后面的步骤。

```sh
cd /opt/hhjava-minio
docker pull quay.io/minio/aistor/minio:latest
docker pull quay.io/minio/aistor/mc:latest

# 从官方客户端镜像取出 mc；提取容器不运行，也没有业务数据。
docker create --name hhjava-mc-extract quay.io/minio/aistor/mc:latest
docker cp hhjava-mc-extract:/usr/bin/mc /opt/hhjava-minio/mc-client
chmod 700 mc-client
docker rm hhjava-mc-extract
./mc-client --version

python3 prepare-minio.py
install -m 600 minio-compose.yml compose.yaml
docker compose config --quiet
docker compose up -d
curl --fail http://127.0.0.1:9000/minio/health/ready
python3 configure-minio.py
```

`prepare-minio.py` 把实际镜像摘要写入 `.env`，生成随机管理员/应用密码，凭据文件权限为 600。

`configure-minio.py` 创建私有桶、5 GiB 配额、最小权限应用账号，并验证上传内容、下载一致性、删除和匿名/管理操作拒绝。成功才生成 `configured` 标记。

本次服务器版本为 `RELEASE.2026-09-19T17-05-25Z`。重新启动使用 `.env` 中的固定摘要；升级前备份并重新验证，不直接用 `latest` 覆盖运行实例。禁止执行 `docker compose down -v` 或删除 `data/` 来排障。

## 4. Nacos：发布连接配置，不保存真实密钥

先通过 [SSH 隧道打开 Nacos 控制台](SSH隧道访问ECS服务.md#nacos-mysql)。在配置管理中选择 `dev`，新建 `hhjava-backup-file-dev.yaml`，Group 为 `hhjava`，格式 YAML，内容采用项目的 `scripts/ecs/backup-file-nacos.yaml`。已有同名配置时先导出备份，再合并，不整份覆盖。

关键部分：

```yaml
minio:
  endpoint: ${HHJAVA_MINIO_ENDPOINT:http://127.0.0.1:9000}
  read-path: ${HHJAVA_MINIO_READ_PATH:http://127.0.0.1:9000}
  bucket: hhjava-backup
  access-key: ${HHJAVA_MINIO_ACCESS_KEY}
  secret-key: ${HHJAVA_MINIO_SECRET_KEY}
```

`endpoint` 是 Java 连接的 **API** 地址，不是控制台 9001；`read-path` 是返回给调用方的稳定对象定位前缀。`${…}` 由 Java 进程解析。模板还设置 10 MB 单文件、12 MB 整请求限制。发布后确认运行账号 `hhjava_dev_runtime` 能读回相同内容。

## 5. 部署文件服务并添加网关路由

先完成 [ECS 教程的独立 JDK 安装与校验](SpringBoot部署到阿里云ECS.md#hhjava-jdk)：当前文件服务 unit 与 user/gateway 一样使用 `/opt/hhjava/jdks/current/bin/java`，不依赖系统 `/usr/bin/java`。已有系统 Dragonwell 可以保留，不能只上传新版 unit 却遗漏它要求的 JDK 路径。

本节是**首次添加文件服务**。前置 user/gateway 必须已经按当前代码部署，数据库由完整 V1 初始化并含账号安全版本。涉及三服务认证契约变化时，统一按 [ECS 教程第 8.4 节](SpringBoot部署到阿里云ECS.md#hhjava-update)同时发布 Jar、配置和 unit，不用下面的单服务安装步骤替代协同发布。`backup-file-application.yml` 的 `hhjava.security.token-status-uri` 必须直连 user：单机默认 `http://127.0.0.1:8080/user/internal/auth/token-status`，不能填公网 gateway；状态不可确认时拒绝请求，不退回仅验签。

**Mac，hhjava 根目录**：先测试再打包，上传到新的发布目录。`files-20261019-01` 是本次目录，后续发布改成新的唯一名称，不覆盖旧 JAR。

```sh
mvn -pl hhjava-service/hhjava-backup-file -am test
mvn -pl hhjava-service/hhjava-backup-file -am -DskipTests package
ssh -i "$HHJAVA_KEY" "$HHJAVA_SERVER" 'install -d -m 755 /opt/hhjava/releases/files-20261019-01/ecs'
scp -i "$HHJAVA_KEY" hhjava-service/hhjava-backup-file/target/hhjava-backup-file-1.0-SNAPSHOT.jar "$HHJAVA_SERVER:/opt/hhjava/releases/files-20261019-01/backup-file.jar"
scp -i "$HHJAVA_KEY" scripts/ecs/hhjava-backup-file.service scripts/ecs/backup-file-application.yml scripts/ecs/gateway-application.yml scripts/ecs/install-backup-file-secrets.py "$HHJAVA_SERVER:/opt/hhjava/releases/files-20261019-01/ecs/"
```

**ECS，首次安装**：

```sh
useradd --system --user-group --home-dir /var/lib/hhjava/backup-file --shell /sbin/nologin hhjava-backup-file
install -d -m 750 -o root -g hhjava-backup-file /etc/hhjava/backup-file
python3 /opt/hhjava/releases/files-20261019-01/ecs/install-backup-file-secrets.py
install -m 640 -o root -g hhjava-backup-file /opt/hhjava/releases/files-20261019-01/ecs/backup-file-application.yml /etc/hhjava/backup-file/application.yml
install -m 644 /opt/hhjava/releases/files-20261019-01/ecs/hhjava-backup-file.service /etc/systemd/system/hhjava-backup-file.service
ln -s /opt/hhjava/releases/files-20261019-01/backup-file.jar /opt/hhjava/current/backup-file.jar
systemctl daemon-reload
systemctl enable --now hhjava-backup-file
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:63030/files
```

最后一条预期 **401**：服务已响应，但匿名不能访问。该服务只持有 Nacos 与 MinIO 凭据，不持有 user 的 RSA 私钥、数据库密码或 OAuth 客户端秘密。

在 `/etc/hhjava/gateway/application.yml` 的 `spring.cloud.gateway.server.webflux.routes` 保留现有 user 路由，再加入：

```yaml
- id: hhjava-backup-file-ecs
  uri: http://127.0.0.1:63030
  predicates:
    - Path=/backup/files,/backup/files/**
  filters:
    - StripPrefix=1
```

项目 `scripts/ecs/gateway-application.yml` 已含此路由，并保留 Gateway 5 的转发头边界及内部状态地址。在 ECS 对比差异；只有确认目标配置中的原有环境设置均可保留时才整体安装。存在其他环境差异则只合并路由，不能通过复制模板丢弃既有配置：

```sh
diff -u /etc/hhjava/gateway/application.yml /opt/hhjava/releases/files-20261019-01/ecs/gateway-application.yml
cp -p /etc/hhjava/gateway/application.yml /etc/hhjava/gateway/application.before-minio.yml
install -m 640 -o root -g hhjava-gateway /opt/hhjava/releases/files-20261019-01/ecs/gateway-application.yml /etc/hhjava/gateway/application.yml
systemctl restart hhjava-gateway
```

备份文件已存在时另取新名称，不覆盖旧备份。`StripPrefix=1` 把 `/backup/files/database` 转为下游 `/files/database`。ECS 使用本地静态路由覆盖共享 Nacos 路由，因此只改远端网关配置不会生效。

检查 `https://47.120.56.43/user/oauth2/jwks` 仍为 200；失败时恢复网关备份并重启。MinIO 连接参数调整后重启文件服务，不假定已有 SDK 客户端会自动刷新。

## 6. 验收与使用

用 App/Reqable 按项目认证指南取得包含 `hhjava.api` scope 的 Access Token；每个文件请求带 `Authorization: Bearer <Access Token>`，不使用 Refresh Token 调业务。

| 请求 | 参数 / 预期 |
| --- | --- |
| `POST /backup/files/image` | multipart 的 `file` 字段；图片业务 |
| `POST /backup/files/html` | multipart 的 `file` 字段；HTML 业务 |
| `POST /backup/files/database` | multipart 的 `file` 字段；数据库文件业务 |
| `GET /backup/files/database` | 可选 `prefix`、`cursor`、`limit`；分页列出当前主体的数据库备份，默认每页 20 条 |
| `GET /backup/files/database/download?key=…` | `key` 使用列表返回的对象键，由工具编码；返回文件流，不是 JSON |
| `DELETE /backup/files?key=…` | Query 参数 `key` 填上传响应 `data` 或列表中的完整对象键，交给工具编码一次；只能删除自己的对象 |

上传可带 `prefix`，例如 `backups/app`；每段只允许字母数字开头及字母数字、下划线、连字符。省略时分别使用 `images`、`htmls`、`databases`。对象按用户/服务客户端、issuer 和主体隔离，并使用 UUID 文件名；同名上传不会覆盖。

上传返回的是**对象键（key），不是 URL**。不要拼接服务器地址或桶名。数据库备份通过上表带 Bearer 的下载接口获取，不能为了让 MinIO URL 可直接打开而把桶设为公开。服务不检测文件真实内容类型。浏览器 H5 跨域访问需要单独配置精确 Origin；App/Reqable 不需要放宽 CORS。

验收至少覆盖：上传后分页可见、下载内容一致、同名不覆盖、本人删除成功、跨主体访问拒绝、匿名 401、非法路径 400，以及 MinIO 匿名读取 403。还需确认改密前旧 Token 无法访问文件、状态服务故障时以 503 拒绝。检查完成后删除专用测试对象。这些检查需要实际执行，教程本身不是验收结果。

<a id="private-files"></a>

### 6.1 私有文件服务为什么不能只校验登录

**存储端点**是程序连接存储服务的地址，**桶**是存放对象的容器，**对象键**是对象在桶中的名字。例如 `owners/u42/books/a.zip` 是完整的键；斜线可以帮助按前缀列举，但不会自动形成权限边界。

1. 服务端根据已验证身份生成主体前缀，区分用户和服务账号。客户端只能选择允许的业务子目录。上传时生成新的对象名，原文件名不能决定存储路径。扩展名和客户端声明的类型不能证明内容安全。
2. 列表、下载、删除都检查对象归属。先验证路径段，再检查带末尾斜线的完整前缀：`owners/u4/` 不应匹配 `owners/u42/`。即使知道另一个用户的键，也不能访问其对象。
3. 下载先授权再打开流，完成或中止时关闭。若返回临时签名地址，还需考虑有效期和转发风险；对象键本身不是授权凭证。

### 6.2 流式传输与容量限制

流式传输是边读边发，避免一次把整个文件放入内存。Java 的 `InputStream.available()` 只估计现在不阻塞能读取多少，不能当作文件总长度。已知长度时提供准确字节数；未知长度可用 MinIO Java 客户端的 `.stream(input, -1, 10L * 1024 * 1024)`，表示由客户端按 10 MiB 分片读取。创建流的一方要明确谁负责关闭。

**单文件上限、整个请求上限、每个账号的配额和桶配额是四件事。** 例如单账号限制 20 个文件、合计 100 MiB（1 MiB = 1,048,576 字节），现有 19 个、98 MiB，再传 2 MiB 可以，传 3 MiB 不行。表单包装也占字节，请求上限需考虑额外开销。若总长度未知，仍要限制实际读取量。

两个上传同时查余额都可能通过。单进程可按主体加锁覆盖检查和上传；多实例或其他程序能直接写桶时，本地锁无法保证全局额度。可设计共享的原子预占及失败对账；超时先核对对象是否已写入，不能盲目返还额度。

### 6.3 游标分页：为什么多读一条

假设同一业务前缀下有按键排序的 A、B、C，每页只显示 2 条：

- 第一页最多读 3 条，看到 C 才知道有下一页。返回 A、B，游标取最后**返回**的 B，不能用探测到的 C。
- 第二页从 B 之后开始，返回 C，下一页游标为空。即便 B 已删除，仍可按这个键的位置继续。
- MinIO 列表可按 `prefix`、`startAfter` 和 `maxKeys` 查询。客户端迭代器可能自动翻页，业务代码也要在 `limit + 1` 条处停止。游标要校验所属用户和目录，翻页不是同一时刻的完整快照。

**验证**：用隔离测试桶和两个测试账号，分别检查同名上传不覆盖、越权访问拒绝、配额边界、删除上一页末项后继续翻页、下载内容与原件一致。不要在已有业务桶上练习批量删除。

参考：[Java 输入流](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/io/InputStream.html)、[MinIO 上传参数](https://minio-java.min.io/io/minio/PutObjectArgs.Builder.html)、[对象列表](https://minio-java.min.io/io/minio/MinioClient.html)、[OWASP 文件上传](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html)。

## 7. 控制台、日常检查与备份

控制台访问、端口转发及登录步骤见 [SSH 隧道访问 ECS 服务](SSH隧道访问ECS服务.md)。

**ECS** 常用检查：

```sh
cd /opt/hhjava-minio
docker compose ps
docker stats --no-stream hhjava-minio
curl --fail http://127.0.0.1:9000/minio/health/ready
systemctl is-active hhjava-backup-file hhjava-user hhjava-gateway
systemctl show hhjava-backup-file -p MemoryCurrent -p MemoryPeak -p NRestarts
```

启动失败先看服务状态和受控日志，排查许可证、未解析变量、Nacos 权限及内存限制；不要通过公开桶、放开所有端口或关闭 JWT 校验解决。持久化数据、许可证、MinIO 身份配置和服务秘密需要另做受控异地备份；单纯保留 Docker 镜像或复制 JAR 不能恢复文件。
