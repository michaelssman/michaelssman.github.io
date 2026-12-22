# ECS 自动发布操作指南

把本机代码打包并发布到阿里云 ECS（Elastic Compute Service，云服务器）。

第一次使用脚本，先按[第 2 节](#first-use)准备环境，核对[基金 Nacos 配置](#fund-nacos)。如果是空服务器，先看[手动部署的基础步骤](SpringBoot部署到阿里云ECS.md)和[服务启动顺序](ECS微服务启动顺序优化.md)。

<a id="daily-deploy"></a>

## 日常发布：在 Mac 上执行

四个服务已部署、当前处于预上线（`prelaunch`）阶段时，在**Mac普通本地终端**复制执行：

```bash
cd "$HOME/Documents/java_demo/hhjava" && python3 scripts/ecs/deploy.py deploy
```

`&&` 表示进入项目目录成功后才发布。如果已经在 `hhjava` 目录，只运行 `python3 scripts/ecs/deploy.py deploy` 即可。

- **执行时**：`deploy` 会检查 ECS、运行测试、打包、上传并依次启动服务。
- **看结果**：`BUILD_OK` 只表示构建成功；`DEPLOY_OK` 才表示发布和公网检查通过。

只检查不发布、有未提交改动或私钥换了位置，见[命令与参数](#deploy-commands)。如果中途断线或没有看到 `DEPLOY_OK`，先[核对发布结果](#release-results)，不要直接重发。正式环境必须[随发布验收登录后的接口](#business-checks)。

## 1. 发布脚本的分工

脚本和模板都在 `java_demo/hhjava/scripts/ecs/`。下方源码链接指向 GitHub 的 `main` 分支，实际操作以本机待发布版本为准。

| 入口 | 职责 |
| --- | --- |
| [deploy.py](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/deploy.py) | 本机入口：检查、测试打包、上传、调用服务器脚本并汇总结果 |
| [release-remote.py](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/release-remote.py) | 服务器执行器：检查阶段、校验产物、协调停机和证书续期、逐个启动服务 |

<a id="first-use"></a>

## 2. 第一次使用：准备与检查

### 2.1 准备本机环境

下文的 unit 是 systemd 管理服务的配置文件，Jar（Java Archive）是各服务打包后的 Java 程序。

先在本机终端执行：

```bash
cd "$HOME/Documents/java_demo/hhjava"
python3 scripts/ecs/deploy.py --help
java -version
mvn -version
```

目标由 `deploy.py` 中的 `HOST` 和[发布策略](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/deploy-policy.json)中的 `target` 共同限定。先核对两者与实际服务器一致，再将文中的 `<ECS公网IP>` 替换为该地址。`--identity` 只指定 SSH 私钥，不改变目标主机。若私钥不在脚本默认位置，给每条用 SSH 的发布命令追加该参数：

```bash
python3 scripts/ecs/deploy.py check \
  --identity "/你的安全目录/ECS私钥.pem"
```

`check` 核对本机发布策略、SSH 密钥条件及服务器阶段和运行条件，不构建、不停止服务、不上传发布包、不清库。源码和测试的完整检查在 `build`／`deploy` 中执行。

### 2.2 首次初始化服务器阶段

如果检查提示服务器阶段标记不存在，先确认目标仍是个人开发环境，四份主机配置和 unit 已准备好（基金服务见[首次接入](#fund-nacos)第 1～4 步），再显式执行一次：

```bash
python3 scripts/ecs/deploy.py init-prelaunch
python3 scripts/ecs/deploy.py check
```

初始化只建立本项目阶段标记，不发布 Jar、不清库。已有标记不用重建；`production` 不能降级。

<a id="fund-nacos"></a>

### 2.3 首次接入 fund 的 Nacos 配置

下面标注 **Mac** 的命令在 hhjava 根目录执行，**ECS** 的命令在同一个 root SSH 会话执行。任一步失败就停止。

**1. Mac：建立配置并确认读取权限。** 运行 `sh scripts/ecs-tunnel.sh`，保持隧道连接。打开 [Nacos 控制台](http://127.0.0.1:18848/nacos/)，用有配置管理权限的账号进入“配置管理 → 配置列表”。先按下面三项查找，**不存在才新建**，已存在则比对内容，不覆盖其他人的修改。

| 字段 | 填什么 |
| --- | --- |
| Namespace ID | `dev`（不是显示名称） |
| Group | `hhjava` |
| Data ID | `hhjava-fund-dev.yaml` |
| 格式与内容 | YAML，复制 [fund-nacos.yaml](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/fund-nacos.yaml) |

这里的“发布”只保存 Nacos 配置。用 `hhjava-fund.service` 中 `NACOS_USERNAME` 指定的运行账号重新读取，核对 `hhjava.fund.max-ledger-bytes` 为 `4194304`（4 MiB，限制增加基金或扩仓后的账本大小）。

**2. ECS：核对现场并备份。** 选没有发布、证书续期或其他配置变更的时段。记下当前版本、PID 和打印的两个目录。若 `FragmentPath` 不是下方 unit 路径、发现软链接或未知的 `DropInPaths`（额外覆盖配置），先核实。已有的内存限制保留。

```bash
# 查看基金服务实际加载的配置文件路径、
# 额外覆盖配置，以及内存软限制和硬限制
systemctl show hhjava-fund -p FragmentPath -p DropInPaths -p MemoryHigh -p MemoryMax

# 查看四个微服务的名称和主进程编号
# 用于操作前后对比，判断服务是否发生意外重启
systemctl show hhjava-{user,fund,backup-file,gateway} -p Id -p MainPID

# 查看 current 软链接实际指向的发布版本目录
readlink -f /opt/hhjava/current

# 限制后续新建文件和目录的默认访问权限
# 防止其他普通用户访问敏感备份
umask 077

# 创建一个名称随机的备份目录，保存旧配置
# 将创建出来的目录路径赋值给 fund_backup
fund_backup=$(mktemp -d /root/hhjava-fund-backup.XXXXXXXX)

# 创建一个名称随机的暂存目录，存放新配置
# 将创建出来的目录路径赋值给 fund_stage
fund_stage=$(mktemp -d /root/hhjava-fund-stage.XXXXXXXX)

# 打印两个目录的路径，方便记录和后续操作
printf '备份：%s\n暂存：%s\n' "$fund_backup" "$fund_stage"

# 备份 Spring Boot 配置、敏感配置和 systemd 启动配置
# -a 尽可能保留原有文件权限、属主和时间等属性
cp -a /etc/hhjava/fund/{application.yml,secrets.properties} \
      /etc/systemd/system/hhjava-fund.service \
      "$fund_backup/"

# 定义服务就绪检查脚本的路径
helper=/usr/local/libexec/hhjava-wait-ready.py

# 判断服务器原来是否存在就绪检查脚本
if test -f "$helper"; then

  # 如果存在，将原来的脚本一起备份
  cp -a "$helper" "$fund_backup/"

else

  # 如果不存在，创建一个空文件作为标记
  # 方便回退时知道原来没有这个脚本
  touch "$fund_backup/helper.absent"

# 结束条件判断
fi
```

脚本说明 [systemctl.md](../MAC/systemctl.md)

备份目录只供 root 访问，包含秘密，不下载、不提交 Git。就绪脚本首次安装时可能不存在，`helper.absent` 用于区分回退时应恢复还是移走。

**3. 准备三份模板和独立秘密文件。** 在 **Mac** 把 `<暂存目录>` 换成上一步打印的暂存路径，传送这三个非秘密文件：

```bash
scp -i "/你的安全目录/ECS私钥.pem" scripts/ecs/fund-application.yml scripts/ecs/hhjava-fund.service scripts/ecs/wait-ready.py "root@<ECS公网IP>:<暂存目录>/"
```

回到 **ECS**，对照备份合并以下内容，先不改正在用的文件：

| 暂存文件 | 核对重点 |
| --- | --- |
| [fund-application.yml](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/fund-application.yml) | 保留现有数据库、认证、回环监听与交易日历。关闭服务发现和动态刷新，保留 Nacos 配置读取。不要重复定义 `spring.config.import` 或账本限额 |
| [hhjava-fund.service](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/hhjava-fund.service) | `SPRING_CONFIG_ADDITIONAL_LOCATION` 追加主机目录，`HHJAVA_DEV_CONFIG_LOCATION` 指向 fund 自己的秘密文件。核对 Nacos 地址、账号、命名空间和分组；保留现场内存限制 |
| [wait-ready.py](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/wait-ready.py) | fund 启动前等待 MySQL、Nacos、user。已有脚本还要核对 TLS 主机与其他服务的检查条件 |
| `secrets.properties` | 保留 fund 的三个 `HHJAVA_FUND_DATASOURCE_*` 项，只补一行 `NACOS_PASSWORD`，用运行账号，不能用管理员 |

如果 gateway 与 fund **使用同一个只读 Nacos 账号**，且 fund 尚无该密码，可在 **ECS** 直接复制这一项，不经过屏幕或命令历史。否则先将 fund 原文件复制为 `$fund_stage/secrets.properties`，用受限编辑器在副本里维护唯一的 `NACOS_PASSWORD=实际口令`，按 Java properties 规则转义，不能复制整个 gateway 文件。下方示例只适用于单行密码项，遇到跨行值用编辑器处理。

```bash
(
  set -eu
  cd "$fund_stage"
  test ! -e secrets.properties
  test "$(grep -c '^HHJAVA_FUND_DATASOURCE_' "$fund_backup/secrets.properties")" = 3
  test "$(grep -cE '^[[:space:]]*NACOS_PASSWORD([[:space:]:=]|$)' /etc/hhjava/gateway/secrets.properties)" = 1
  grep -q '^NACOS_PASSWORD=[^[:space:]]' /etc/hhjava/gateway/secrets.properties
  test "$(grep -cE '^[[:space:]]*NACOS_PASSWORD([[:space:]:=]|$)' "$fund_backup/secrets.properties")" = 0
  awk 'FILENAME==ARGV[1] {print; next} /^NACOS_PASSWORD=./ {print}' \
    "$fund_backup/secrets.properties" /etc/hhjava/gateway/secrets.properties > secrets.properties
  chmod 600 secrets.properties
)
```

**4. ECS：安装、重读并验证。** 先确认没有其他待生效的 unit 修改。[daemon-reload](https://www.freedesktop.org/software/systemd/man/latest/systemctl.html#daemon-reload) 会让 systemd 重新读取整机服务定义，不会替你重启 fund。下面整段执行，拿不到发布锁就停止。

```bash
(
  set -eu
  flock -n 9 || { echo "发布锁被占用，停止操作"; exit 1; }
  test "$(systemctl show hhjava-certbot-renew.service -p ActiveState --value)" = inactive
  cd "$fund_stage"
  test "$(grep -cE '^[[:space:]]*NACOS_PASSWORD([[:space:]:=]|$)' secrets.properties)" = 1
  grep -q '^NACOS_PASSWORD=[^[:space:]]' secrets.properties
  test "$(grep -c '^HHJAVA_FUND_DATASOURCE_' secrets.properties)" = 3
  systemd-analyze verify "$fund_stage/hhjava-fund.service"
  install -o root -g root -m 0755 wait-ready.py "$helper"
  runuser -u hhjava-fund -- /usr/bin/python3 "$helper" fund-dependencies
  install -o root -g hhjava-fund -m 0640 secrets.properties /etc/hhjava/fund/secrets.properties
  install -o root -g hhjava-fund -m 0640 fund-application.yml /etc/hhjava/fund/application.yml
  install -o root -g root -m 0644 hhjava-fund.service /etc/systemd/system/hhjava-fund.service
  runuser -u hhjava-fund -- test -r /etc/hhjava/fund/secrets.properties
  systemd-analyze verify /etc/systemd/system/hhjava-fund.service
  systemctl daemon-reload
) 9>>/run/lock/hhjava-deploy.lock
```

**5. 验证后停止，发布由你手动执行。** 在 **ECS** 检查：

```bash
systemctl show hhjava-{user,fund,backup-file,gateway} -p Id -p ActiveState -p MainPID -p NeedDaemonReload
readlink -f /opt/hhjava/current
runuser -u hhjava-fund -- /usr/bin/python3 /usr/local/libexec/hhjava-wait-ready.py fund-dependencies
runuser -u hhjava-fund -- /usr/bin/python3 /usr/local/libexec/hhjava-wait-ready.py fund
```

四个服务应为 `active`，`NeedDaemonReload=no`，PID 和版本路径与第 2 步一致。两次检查均应提示“已就绪”；第二次验证的是**当前运行的服务**，不是新 Jar。

在 **Mac** 运行 `python3 scripts/ecs/deploy.py check`，应返回 `"status": "check-passed"`。它检查基础依赖、已加载的 unit、主机 YAML 和密码项，不验证 Nacos 配置正文。确认无误后，按第 3 节手动发布。候选 Jar 会在停服前校验基金限额（65536～67108864 字节）和实际数据库目标。发布后再用专用账号读取基金账本，按[耗时统计](https://github.com/michaelssman/java_demo/blob/main/hhjava/docs/architecture.md#latency)核对请求。

- `NACOS_UNIT_MISMATCH_FUND`：对照 unit 的附加目录、秘密文件路径、namespace、group 和 profile，确认没有额外配置覆盖。
- `NACOS_CONFIG_MISMATCH_FUND` 或 `FUND_LIMIT_SHADOWED`：检查主机是否禁用了 Nacos 配置，或重复定义容量上限。
- `NACOS_SECRET_MISSING_FUND`：检查密码项是否唯一、非空及权限是否合规。不要在终端打印秘密。
- `DATABASE_TARGET_NOT_VERIFIED_FUND`：同时排查 Data ID、读取权限、限额格式、数据库连接和目标库；不要跳过探针。

**初始化回退**：只在尚未发布、版本与 PID 未变时，在同一维护窗口恢复第 2 步备份的 `application.yml`、`secrets.properties` 和 `hhjava-fund.service`，保留原属主、权限。原有就绪脚本也要恢复；若备份中是 `helper.absent`，先确认没有其他 unit 在用，再将本次新增脚本移回受限暂存目录。执行 `systemctl daemon-reload` 并重新核对状态。若已经发布，先看第 3 节的回执与运行版本，不单独回退 YAML，也不要删除共享 Data ID。

<a id="deploy-commands"></a>

## 3. 日常发布

以下命令都在 Mac 的 `hhjava` 目录运行。

| 目的 | 命令 | 结果 |
| --- | --- | --- |
| 查看脚本支持的参数 | `python3 scripts/ecs/deploy.py --help` | 只显示帮助 |
| 只检查发布条件 | `python3 scripts/ecs/deploy.py check` | 通过 SSH 检查 ECS，成功返回 `check-passed`，不切换版本 |
| 只做本机测试和打包 | `python3 scripts/ecs/deploy.py build` | 不连接 ECS，成功显示 `BUILD_OK` |
| 更新 ECS 后端 | `python3 scripts/ecs/deploy.py deploy` | [完整发布](#daily-deploy)，成功显示 `DEPLOY_OK` |
| 只验收已发布的登录后接口 | [`verify-business` 和账号文件示例](#business-checks) | 通过 HTTPS 验收，不重新发布 |

省略子命令时默认执行 `check`，会连接 ECS。`deploy` 会重新构建当前源码，不复用上一次 `build` 的 Jar。

**常用可选参数**

- `--identity`：SSH 私钥换了位置时，在 `check` 或 `deploy` 后追加 `--identity "/你的安全目录/ECS私钥.pem"`。它只指定私钥，不更换目标服务器。
- `--offline`：仅让 Maven 使用本机缓存的依赖，缺少依赖会失败。可用于 `build` 和 `deploy`，发布仍需要联网。
- `--allow-dirty`：仅限预上线阶段。先用 `git status --short -- .` 确认改动范围，确实要把未提交的修改一起发布时才执行：

```bash
python3 scripts/ecs/deploy.py deploy --allow-dirty
```

这不会自动提交 Git。构建清单会分别记录提交号与未提交源码指纹。发布过程中不要继续编辑源码。

<a id="release-results"></a>

**如何核对发布结果**

成功构建后，在被 Git 忽略的 `target/ecs-release/<时间-提交号-随机标识>/` 查看 `manifest.json`（源码、测试和产物摘要）和 `build.log`（受限构建日志）。构建后进入容量检查及后续步骤的本机结果看同目录 `result.json`。没有固定的 `latest` 路径，以命令输出为准。

| 本机结果 | 怎么处理 |
| --- | --- |
| `phase=capacity`、`mkdir` 或 `upload`，`status=not-started` | 尚未发出切换命令；远端可能留有临时目录或残包，先定位连接或传输问题。 |
| `phase=deploy` 或 `public-checks` | 已尝试切换。`status` 取自本次服务器回执，`public_checks=passed` 才表示公网探针通过。远端成功不等于公网已验收。 |
| `phase=business-checks` | 公网检查已通过；仅 `business_checks=passed` 表示业务验收通过。若未确认，先核对账号和失败步骤，单独验收，不自动重新发布。 |
| `status=unknown`、`manual-recovery-required` 或缺少结果文件 | 不自动重发。先只读核对 `/opt/hhjava/current`、四个服务、本次远端目录与证书定时器；遇到 `RENEWAL_TIMER_RESTORE_FAILED` 还须按原状态恢复定时器。 |

`target/` 属于可清理的构建目录，后续 Maven `clean` 可能删除先前的本机记录；远端发布目录中的清单和结果不受本机 `clean` 影响。

<a id="business-checks"></a>

### 3.1 用专用账号验收登录后的接口

预上线不传账号时只做公网检查，结果为 `business_checks=not-requested`。要知道 App 登录后能否读到账本和备份，可随发布验收，也可单独重跑验收。正式环境的发布与阶段切换都必须提供账号。

1. 准备一个已设置密码、没有管理权限和真实业务数据的专用账号。使用本机私有目录，在仓库外创建仅自己可读写的 JSON 文件（权限 `600`），不要用真实用户账号。文件只包含以下三项；示例值须在本机替换，不能把密码写进命令行或提交到 Git。

   ```json
   {
     "issuer": "https://<ECS公网IP>/user",
     "phoneNumber": "<专用账号的手机号>",
     "password": "<该账号的密码>"
   }
   ```

2. 确认 `issuer` 与 [发布策略](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/deploy-policy.json) 完全一致。示例文件在本机 `~/.config/hhjava/ecs-check.json`，若存放在其他位置，请同步替换以下路径：

   ```bash
   chmod 600 "$HOME/.config/hhjava/ecs-check.json"
   python3 scripts/ecs/deploy.py verify-business --smoke-account "$HOME/.config/hhjava/ecs-check.json"
   ```

   上面的 `verify-business` 只验收已发布的版本，不用 SSH、不构建、不切换版本。如果要**发布后自动验收新版**，设置好文件权限后，改用下面这条命令，无需再单独运行 `verify-business`：

   ```bash
   python3 scripts/ecs/deploy.py deploy --smoke-account "$HOME/.config/hhjava/ecs-check.json"
   ```

3. [验收脚本](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/app-checks.py)先查公网 JWKS、OIDC 签发地址和匿名拒绝，再依次执行：密码登录 → 核对脱敏手机号 → 读取基金账本 → 查询 `flutter-01/backups` 首条备份（允许空列表）→ 刷新并核对同一用户和会话 → 用新令牌再次读取手机号 → 退出。它会创建、轮换和撤销测试会话，不发短信、不写账本或文件。拿到刷新凭据后，中途失败也会尝试退出；若超时或退出失败，先核查该会话，别反复提交凭据。

单独验收成功显示 `BUSINESS_CHECKS_OK`，随发布验收通过显示 `business_checks=passed`。仅账号文件路径交给本机程序，账号和令牌不进入 SSH、发布清单或结果文件。此检查不覆盖 App 界面、短信、上传与恢复。

## 4. 脚本实际会做什么

1. **固定本次输入。** 检查阶段与工作区，再运行本地测试。Python 的本机发布、远端发布、就绪、证书四组回归**每组至少一项实际通过**；缺失、空文件、全部跳过或任一测试失败，都不会进入 Maven 打包和上传。各 Java 测试模块也分别核对实际执行数；构建期间源码变化则不生成发布清单。构建还会比对 fund 和 ECS 模板的内地休市日期；配置缺失、重复定义或日期不一致时不生成清单。缺少当年或 12 月检查的次年休市工作日时只提示 `WARN`，请按[基金模块说明](https://github.com/michaelssman/java_demo/blob/main/hhjava/hhjava-service/hhjava-fund/README.md)核对公告及环境覆盖值。
2. **核对服务器。** 核对本机策略、服务器阶段标记、四份服务配置与候选清单中的签发地址，并检查发布目录、依赖和资源。`check` 和 `deploy` 的 SSH 预检均最多等 120 秒，给远端的依赖检查与建连留出时间。发布端和证书安装钩子对 `/run/lock/hhjava-deploy.lock` 非阻塞加锁。发布时确认定时器已加载，记录原状态后暂停。续期服务也必须已加载且明确处于 `inactive`，否则停止切换。加载和运行是[两个独立的 systemd 状态](https://www.freedesktop.org/software/systemd/man/latest/org.freedesktop.systemd1.html)。结束或失败时只恢复原本运行的定时器。
3. **上传校验。** 四服务 Jar、发布清单和检查工具进入独立发布目录；服务器核对摘要，失败时不切换当前版本。
4. **处理配置与迁移。** 保留服务器专属值及秘密，只更新脚本明确管理的配置。SQL 迁移按文件名、Java 迁移按全限定类名对照实际 Flyway 历史；Java 摘要包含外层类和内部类。已有迁移不能改写；有新增迁移时按阶段执行保护，不使用 `repair` 掩盖异常。若换编译工具链导致旧 Java 迁移字节码不同，也应先核对差异，不跳过摘要保护。
5. **逐服务切换。** 发布锁内先检查临时链接 `.current-next`：残留或断链一律在停服前拒绝，不自动删除。正常切换按 **user → fund → backup-file → gateway** 逐一启动并[等待就绪](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/wait-ready.py)。如果停服后出错、数据库尚不可能执行迁移，脚本会恢复旧配置；`current` 没变就直接重启旧版，变过才切回。回退未完成或迁移可能已开始时按 `manual-recovery-required` 处理，不盲目重发。
6. **检查并记录。** 核对正常 TLS、就绪接口、重启和内存，恢复证书 timer 原状态。从公网请求备份列表用 `GET /backup/files/database`；只有直连文件服务时才用 `/files/database`。公网匿名 401 **只说明访问被拒**。真实转发按[专用账号验收](#business-checks)检查。

**手工从归档恢复配置时**，不要把旧 YAML 原样覆盖到现用服务：按目标版本模板核对；用于当前版本时，确认四个服务的 `spring.web.error.include-message` 和 `spring.web.error.include-stacktrace` 都是 `never`。日常发布会强制写入这两个值；自动回退只恢复本次切换前保存的配置，不会选择早期归档。

**数据库怎样防止查错、备错库？** 普通发布在停服前，分别用候选 user、fund Jar 自己的 Spring 配置和服务账号执行只读查询，对比实际连接到的 **MySQL 实例 UUID + 当前库名**。备份端是本机 Docker 的 `mysql` 容器，user 应连 `app`，fund 应连 `hhjava_fund`。同名但不同实例也不放行。探针不启动业务或执行 Flyway；按两个服务串行运行，每个探针启动前要求至少 420 MiB 可用内存。核不准、配置超出当前单机模板的支持范围、或内存不足，均在停服前退出，不要绕过检查。整个发布窗口内不要并发修改 Nacos、外部配置、unit 或数据库映射。

若提示 `DATABASE_PROBE_UNIT_NEEDS_RELOAD`，表示 systemd 还没有重新读取磁盘上的服务定义。先比较主配置和附加配置（drop-in）与已加载配置，注意重载会作用于整台机器。确认没有意外变更后，再执行 `sudo systemctl daemon-reload`；它重读配置，不重启四个服务。用 `systemctl show hhjava-user hhjava-fund -p Id -p NeedDaemonReload -p MainPID` 核对重载标志已变为 `no`、服务 PID 未变。若提示 `UNVERIFIED_DATABASE_PROBE_CREDENTIALS`，说明不能证明该服务没有额外的 systemd 凭据来源；`systemctl show` 的 `[unprintable]` 不代表有值或为空。不要打印凭据或删除配置来强行通过。

若提示 `STALE_SWITCH_CANDIDATE`，不要先停服务或删除链接：先只读核对 `/opt/hhjava/current`、`/opt/hhjava/.current-next` 和对应发布目录中的 `result.json`，确认旧版本仍在服务且没有发布任务后，再单独处理残留。

服务器受限备份或日志可能含敏感内容，不要整份贴到聊天或提交 Git。

### 4.1 磁盘不足与历史清理

`check` 显示发布盘可用空间。上传前再扣除四个 Jar 和辅助文件的实际字节数，并预估两个业务库的导出空间（数据和索引占用之和的两倍，至少 64 MiB）；停服前按是否需要备份重新检查，不重复计入已上传文件。另留 4 MiB 文件开销。预计剩余低于 1 GiB 时告警，低于 512 MiB 时停止。估算不保证导出一定成功，也不代表数据库卷或 MinIO 桶的可用空间。

普通发布不会自动清理历史。以下操作仅在需要释放空间时执行：

```bash
python3 scripts/ecs/deploy.py cleanup
python3 scripts/ecs/deploy.py cleanup --release-id "<候选ID>"
```

第一条沿成功发布回执列出当前版、上一版和候选 ID；`tls` 只统计续期钩子的版本目录数和证书、密钥文件总字节数，不读取内容、不执行证书清理。第二条预览该版本的四个 Jar、字节数和 `confirm_cleanup` 摘要。当前版、上一版、数据库迁移前后版本及被链接引用的产物受保护。未进入成功回执链的目录不处理。

确认该版本不再需要直接运行后，才将预览中的 ID 和摘要填入下一条命令。脚本会在发布锁内再核对当前版本、目标和文件摘要。**删除 Jar 后不能直接切回该版本**；目录、SQL、配置备份、证书、清单、脚本和回执都保留。若现场变化或校验失败，重新检查，不要批量删除目录。

```bash
python3 scripts/ecs/deploy.py cleanup --release-id "<候选ID>" --confirm-cleanup "<对应摘要>"
```

## 5. 只有需要重新开始测试时：重置数据

此操作与普通发布独立。它会删除本项目白名单内认证库 `app` 和基金库 `hhjava_fund` 的表及数据，再由**当前已部署版本**初始化。先发布需要使用的版本，再根据实际需要重置，不用重置规避迁移校验。

执行前确认：服务器和本地均是 `prelaunch`；没有需要保留的账号或基金数据；可以接受短暂停机及所有测试账号重新注册。重置使用**当前已部署的** user/fund Jar 做同样的数据库身份核验。不能核实目标库、缺少探针或发现不属于预期的表，均在清理前停止，不扩大范围或跳过校验。

明确确认这两个测试库后，手动执行：

```bash
python3 scripts/ecs/deploy.py reset-test-data \
  --confirm-reset 'hhjava@<ECS公网IP>:app,hhjava_fund'
```

重置后账号、角色关联、授权/会话和基金账本数据需要重新建立，原登录态不能继续使用。App 可能仍保存旧 Token 或本地缓存，应退出登录并重新注册/登录；本机 App 数据不会被服务器脚本自动清除。

MinIO 原备份对象不会随数据库重置删除。新账号即便使用相同手机号，也不能假定获得原账号对象的访问权；对象清理或恢复必须另行核对，不绕过所有权验证。重置不是备份恢复工具，不承诺自动找回被删的测试数据。

## 6. 正式上线前：切换生产保护

当前仍使用预上线 IP。**没有长期域名时停在这里，不执行切换。** SSH 目标和 JWT 签发地址是两件事：换服务器时尽量保持签发地址不变。基金与备份按 [issuer 和 subject 的组合](https://openid.net/specs/openid-connect-core-1_0.html#ClaimStability) 区分账号；改 `iss` 可能使原账本和对象无法被新身份访问。脚本不合并账号、不迁移或删除数据。

1. 确定自己控制的长期 API 域名，制定备份、身份映射、数据迁移和恢复方案，核对 App 地址及 OAuth2 客户端。先在维护窗口完成 DNS、有效 HTTPS 证书、续期钩子与 systemd 就绪脚本的域名适配。当前 IP 证书模板不能直接用于域名。
2. 将 [发布策略](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/deploy-policy.json) 的 `stage` 改为 `production`，`issuer` 使用 `https://你的正式域名/user`。同步四份服务模板和服务器生效配置：user 的 `issuer`、三个资源服务的 `issuer-uri`、网关的 `external-issuer`；[就绪脚本](https://github.com/michaelssman/java_demo/blob/main/hhjava/scripts/ecs/wait-ready.py) 的 `TLS_HOST` 使用同一主机名。提交并检查干净源码。先独立完成域名切换并验证，普通发布不会替你修改这些地址。
3. 更新专用账号文件中的 `issuer`，核实公网服务及原有数据归属。以下命令先做业务验收，成功后将正式域名锁定到服务器阶段标记；这一步不发布 Jar，也不清库：

   ```bash
   python3 scripts/ecs/deploy.py promote-production \
     --confirm-production 'hhjava@<ECS公网IP>' \
     --smoke-account "$HOME/.config/hhjava/ecs-check.json"
   python3 scripts/ecs/deploy.py check
   ```

工具不提供 `production → prelaunch` 降级入口。以后即使检出旧分支，本地配置变回 `prelaunch`，服务器仍应拒绝重置。生产部署发现迁移文件变化时会停止，必须先安排有备份、验证与恢复边界的单独迁移流程；不是删掉生产标记后继续执行。

<a id="install-checks"></a>

## 安装模板与验收

**这是单独的基础设施变更，不是日常发布的下一步。** 应用发布脚本负责这一批 Jar 的顺序；涉及 Nacos 配置入口、整机启动顺序或常驻证书逻辑时，在单独批准的维护窗口安装相应模板。模板是否生效，以 ECS 上已加载的 unit 和运行状态为准。

1. **在本机准备。** 模板在 [scripts/ecs/](https://github.com/michaelssman/java_demo/tree/main/hhjava/scripts/ecs)。检查脚本语法，并运行项目发布回归；四组必需的测试都要有真实通过的用例：

   ```bash
   bash -n scripts/ecs/deploy-certificate.sh
   python3 -B scripts/ecs/check-python-tests.py src/test/python
   ```

2. **在 ECS 比对、备份再安装。** 记录证书 timer 原状态，确认没有续期任务正在运行；若本次会重启 gateway，维护期间协调暂停 timer，结束或中止后均恢复原状态。备份将替换的文件及对应 drop-in，保留服务器专属的 JDK、配置路径、短信环境文件和基金内存限额。将下列**本次批准且已合并现场配置**的文件从受控目录安装，不整套覆盖：

   **证书钩子须单独安装。** 常规 `deploy` 不会替换 `/usr/local/sbin/hhjava-deploy-certificate`。先确认 ECS 上有 `flock`，并按下表核对安装版本；只有两端使用同一把锁，才能防止续期安装与服务切换同时重启 gateway。

   | 目的 | 仓库文件 → ECS 位置（属主均为 root） |
   | --- | --- |
   | 启动时等待就绪 | `wait-ready.py` → `/usr/local/libexec/hhjava-wait-ready.py`（0755）；四个应用的 `hhjava-*.service`（user、fund、backup-file、gateway）→ `/etc/systemd/system/` 对应同名文件（0644） |
   | 续期后核对网关实际证书 | `deploy-certificate.sh` → `/usr/local/sbin/hhjava-deploy-certificate`（0755）；`hhjava-certbot-renew.service` → `/etc/systemd/system/hhjava-certbot-renew.service`（0644）。不要因此重签证书或改动 timer 的启用策略 |

3. **检查再重载。** 安装启动门控时，先以服务账号运行 `sudo -u hhjava-user /usr/bin/python3 /usr/local/libexec/hhjava-wait-ready.py user-dependencies`。对实际更改的 unit 执行 `sudo systemd-analyze verify`（参数为文件的绝对路径），通过并确认没有无关的待生效变更后再执行 `sudo systemctl daemon-reload`。重载只重读定义，不代表服务已按新顺序启动。
4. **仅安装应用启动门控时**，在获批窗口内停这四个服务、确认均已启用，然后将四个启动任务交给 systemd：

   ```bash
   sudo systemctl stop hhjava-gateway.service hhjava-backup-file.service hhjava-fund.service hhjava-user.service
   sudo systemctl enable hhjava-user.service hhjava-fund.service hhjava-backup-file.service hhjava-gateway.service
   sudo systemctl start hhjava-user.service hhjava-fund.service hhjava-backup-file.service hhjava-gateway.service
   ```

   每个 unit 的 `ExecStartPre` 等依赖，`ExecStartPost` 等本服务 HTTP 就绪；同批启动时由 `After=` 排出 user → fund → backup-file → gateway 的顺序。依赖失败时先排查 MySQL、Nacos 或上游服务，不通过停用探针或重启整机解决。不要停共享基础设施做故障注入。

5. **分别验收。** 检查有效 unit、启动顺序、HTTP 就绪、重启次数、基金内存限额；涉及证书时使用正常 TLS 校验，核对实际握手叶证书与配置的公共证书一致，并确认续期 timer 恢复原状态。未触发真实续期时不宣称已完成续期演练。用 App 测试账号单独验证登录、基金查询和文件备份；匿名检查不覆盖这些流程。
