这段脚本的核心目的只有一个：在修改基金微服务的配置之前，先记录服务器当前的运行状态，并备份原有配置文件。

注意：这段脚本属于首次接入 fund 的 Nacos 配置时的准备工作，平时执行 deploy.py deploy 不需要重复执行这段脚本。

下面逐行解释。

## 一、查看基金微服务的配置

systemctl show hhjava-fund -p FragmentPath -p DropInPaths -p MemoryHigh -p MemoryMax

### 1. systemctl 是什么？

Linux 中有一个叫 systemd 的**服务管理器**，负责管理应用程序的启动、停止、重启、开机自启动等。

systemctl 就是操作这个服务管理器的命令行工具。

`.service` 文件描述服务怎样运行。新增的 **drop-in（附加配置）**放在 `.service.d/` 中，不覆盖原服务文件，方便回退。

例如：

| 命令                          | 作用               |
| ----------------------------- | ------------------ |
| systemctl start hhjava-fund   | 启动基金服务       |
| systemctl stop hhjava-fund    | 停止基金服务       |
| systemctl restart hhjava-fund | 重启基金服务       |
| systemctl status hhjava-fund  | 查看服务运行状态   |
| systemctl show hhjava-fund    | 查看服务的详细属性 |
| systemctl enable hhjava-fund  | 设置开机自动启动   |

这里使用的是 show，只查看信息，不修改服务。

### 2. -p 是什么意思？

-p 是 --property 的缩写，表示只显示指定的属性。

相当于 Java 中从一个对象里获取指定的字段。

### 3. 四个属性分别是什么意思？

| 属性         | 含义                         |
| ------------ | ---------------------------- |
| FragmentPath | 当前加载的主服务配置文件路径 |
| DropInPaths  | 额外加载的补充或覆盖配置文件 |
| MemoryHigh   | 内存使用软限制               |
| MemoryMax    | 内存使用硬限制               |

例如，可能输出：

FragmentPath=/etc/systemd/system/hhjava-fund.service
DropInPaths=
MemoryHigh=301989888
MemoryMax=335544320

#### FragmentPath

/etc/systemd/system/hhjava-fund.service

这个文件告诉 Linux：

- 使用哪个 Java 环境。
- 启动哪个 Jar 文件。
- 使用什么启动参数。
- 加载哪些配置文件。
- 限制多少内存。
- 程序异常退出后如何处理。

当前项目中对应的模板是：

hhjava-fund.service

你可以把 .service 文件理解为 Linux 管理 Java 微服务的启动配置文件。

#### DropInPaths

假设存在以下两个文件：

/etc/systemd/system/
├── hhjava-fund.service
└── hhjava-fund.service.d/
    └── override.conf

主配置文件中设置：

MemoryMax=320M

而 override.conf 中设置：

[Service]
MemoryMax=512M

那么最终应用的 MemoryMax 是 512M。

所以修改主配置文件之前，需要确认有没有其他配置文件覆盖它。systemd 属性说明 (https://www.freedesktop.org/software/systemd/man/latest/org.freedesktop.systemd1.html)

#### MemoryHigh 和 MemoryMax

当前项目的基金服务模板中配置了：

MemoryHigh=288M
MemoryMax=320M

| 内存使用情况                  | Linux 的处理方式               |
| ----------------------------- | ------------------------------ |
| 低于 288 MiB                  | 不触发该软限制                 |
| 超过 288 MiB                  | 加强内存回收，限制进程运行速度 |
| 无法将内存控制在 320 MiB 以内 | 可能触发 OOM，终止进程         |

OOM（Out Of Memory）就是内存不足。systemd 内存限制说明 (https://www.freedesktop.org/software/systemd/man/latest/systemd.resource-control.html)

这里限制的是整个服务的内存，不仅仅是 JVM 堆内存。

## 二、查看四个微服务的进程编号

systemctl show hhjava-{user,fund,backup-file,gateway} -p Id -p MainPID

### 1. 大括号是什么意思？

这是 Bash 的大括号展开语法。

hhjava-{user,fund,backup-file,gateway}

执行前会展开成：

hhjava-user
hhjava-fund
hhjava-backup-file
hhjava-gateway

也就是一次查询四个微服务。

### 2. Id 和 MainPID 是什么？

- Id：服务名称。
- MainPID：服务主进程的编号。

示例输出：

Id=hhjava-user.service
MainPID=12301

Id=hhjava-fund.service
MainPID=12302

Id=hhjava-backup-file.service
MainPID=12303

Id=hhjava-gateway.service
MainPID=12304

PID 全称是 Process ID，即进程编号。

每启动一个 Java 程序，Linux 都会为其分配一个进程编号。

### 3. 为什么需要记录 PID？

因为本次操作只是准备和修改配置，还没有正式发布，不应该导致微服务意外重启。

例如：

| 服务    | 修改前 PID | 修改后 PID | 判断                 |
| ------- | ---------: | ---------: | -------------------- |
| user    |      12301 |      12301 | 未发现进程变化       |
| fund    |      12302 |      18965 | 进程已变化，需要检查 |
| gateway |      12304 |      12304 | 未发现进程变化       |

通过对比 PID，可以辅助判断操作过程中是否发生了服务重启。

## 三、查看当前部署的项目版本

readlink -f /opt/hhjava/current

### 1. readlink 是什么？

用于读取软链接指向的位置。

-f 表示解析路径中的软链接，获取最终的规范化绝对路径。

### 2. 什么是软链接？

软链接（Symbolic Link）可以简单理解为 Windows 中的快捷方式。

你的 ECS 发布目录采用类似下面的结构：

/opt/hhjava/
├── current ──────────────┐
└── releases/             │
    ├── 版本A/             │
    ├── 版本B/             │
    └── 版本C/  ◀──────────┘
        ├── user.jar
        ├── fund.jar
        ├── gateway.jar
        └── backup-file.jar

current 指向当前选用的发布版本目录。

根据刚才发布成功后的核验结果，它指向：

/opt/hhjava/releases/20261220T175908Z-0f3b111-e1c78222

其中：

| 内容             | 含义                       |
| ---------------- | -------------------------- |
| 20261220T175908Z | UTC 发布时间标识           |
| 0f3b111          | Git 提交号的前七位         |
| e1c78222         | 随机标识，避免版本目录重名 |

这样启动服务时，只需要使用固定路径：

java -jar /opt/hhjava/current/fund.jar

发布新版本时，切换 current 的指向并重新启动服务即可，不需要每次修改启动命令。

为什么要记录这个路径？

为了知道修改配置之前使用的是哪个版本，方便后续核对和恢复。

这里的 current 本身就是设计好的软链接。文档中提醒需要核实的软链接，主要是指待修改的配置文件出现了意料之外的软链接。

## 四、创建备份目录

fund_backup=$(mktemp -d /root/hhjava-fund-backup.XXXXXXXX)

这行代码可以拆成三部分理解。

### 1. mktemp -d

mktemp 用于创建名称不重复的临时文件或目录。

-d 表示创建目录。

### 2. XXXXXXXX

/root/hhjava-fund-backup.XXXXXXXX

这里的 XXXXXXXX 是占位符，执行时会被替换成随机字符。

例如：

/root/hhjava-fund-backup.a8Kp2LmQ

这样即使多次执行，也不会直接覆盖以前的备份。mktemp 命令说明 (https://man7.org/linux/man-pages/man1/mktemp.1.html)

### 3. $() 是什么意思？

$() 是 Shell 的命令替换语法。

先执行括号中的命令，然后获取命令的输出结果。

fund_backup=$(mktemp -d /root/hhjava-fund-backup.XXXXXXXX)

相当于：

fund_backup="/root/hhjava-fund-backup.a8Kp2LmQ"

区别是前者实际创建了目录，而后者只是给变量赋值。

如果用 Java 类比：

Path fundBackup = Files.createTempDirectory(
        Path.of("/root"),
        "hhjava-fund-backup."
);

fund_backup 就是一个变量，保存备份目录的路径。

## 五、创建暂存目录

fund_stage=$(mktemp -d /root/hhjava-fund-stage.XXXXXXXX)

和上一行的语法完全一样，只是用途不同。

例如创建：

/root/hhjava-fund-stage.b9Xp3KnL

### 为什么需要两个目录？

| 目录        | 用途                         |
| ----------- | ---------------------------- |
| fund_backup | 保存修改前的旧配置，方便恢复 |
| fund_stage  | 存放准备上传和修改的新配置   |

可以这样理解：

ECS 服务器
│
├── 正在使用的配置
│   └── /etc/hhjava/fund/
│
├── 备份目录 fund_backup
│   └── 保存修改前的配置
│
└── 暂存目录 fund_stage
    └── 准备安装的新配置

先在暂存目录中检查新配置，确认没有问题后，再替换正式配置。

这两个目录虽然通过 mktemp 创建，但不会因为关闭 SSH 窗口就自动删除。

## 六、打印两个目录的路径

printf '备份：%s\n暂存：%s\n' "$fund_backup" "$fund_stage"

printf 是格式化输出命令，和 Java 中的 System.out.printf() 类似。

| 语法         | 含义                         |
| ------------ | ---------------------------- |
| %s           | 字符串占位符                 |
| \n           | 换行                         |
| $fund_backup | 获取备份目录变量的值         |
| $fund_stage  | 获取暂存目录变量的值         |
| "$变量"      | 将变量值作为一个完整参数传递 |

对应的 Java 写法：

System.out.printf(
    "备份：%s\n暂存：%s\n",
    fundBackup,
    fundStage
);

执行结果示例：

备份：/root/hhjava-fund-backup.a8Kp2LmQ
暂存：/root/hhjava-fund-stage.b9Xp3KnL

为什么需要记下这两个路径？

因为后续需要：

- 使用暂存目录接收 Mac 上传的新配置。
- 使用备份目录恢复原有配置。

关闭 SSH 会话后，这两个 Shell 变量会消失，但目录和文件仍然存在。

所以文档要求在同一个 SSH 会话中执行这些操作。

## 七、备份三个配置文件

cp -a /etc/hhjava/fund/{application.yml,secrets.properties} /etc/systemd/system/hhjava-fund.service "$fund_backup/"

这是整个脚本中最核心的一行。

### 1. cp -a 是什么？

cp 是复制文件的命令。

-a 是归档模式，复制时尽可能保留文件原有的：

- 文件内容。
- 文件权限。
- 文件所有者和用户组。
- 修改时间。
- 软链接等属性。

这样恢复时，可以尽量保持原来的配置状态。cp 命令说明 (https://man7.org/linux/man-pages/man1/cp.1.html)

### 2. 大括号展开

/etc/hhjava/fund/{application.yml,secrets.properties}

展开后是两个文件：

/etc/hhjava/fund/application.yml
/etc/hhjava/fund/secrets.properties

因此整条命令等价于：

cp -a /etc/hhjava/fund/application.yml "$fund_backup/"

cp -a /etc/hhjava/fund/secrets.properties "$fund_backup/"

cp -a /etc/systemd/system/hhjava-fund.service "$fund_backup/"

### 3. 为什么备份这三个文件？

| 文件                | 作用                             |
| ------------------- | -------------------------------- |
| application.yml     | Spring Boot 应用配置             |
| secrets.properties  | 数据库密码、Nacos 密码等敏感配置 |
| hhjava-fund.service | Linux 管理基金微服务的启动配置   |

备份完成后，目录结构类似：

/root/hhjava-fund-backup.a8Kp2LmQ/
├── application.yml
├── secrets.properties
└── hhjava-fund.service

注意，这里是复制，不是移动，原来的配置文件仍然存在。

## 八、定义就绪检查脚本的路径

helper=/usr/local/libexec/hhjava-wait-ready.py

这一行只是定义一个变量：

变量名：helper
变量值：/usr/local/libexec/hhjava-wait-ready.py

相当于 Java 中：

String helper = "/usr/local/libexec/hhjava-wait-ready.py";

此时还没有执行 Python 脚本。

### hhjava-wait-ready.py 是什么？

它是项目中的服务就绪检查脚本。

对应本机源码：

wait-ready.py

例如，启动基金服务之前，需要确认它所依赖的服务已经准备好。

检查依赖服务是否就绪
        ↓
依赖未就绪 → 等待或失败退出
        ↓
依赖已就绪
        ↓
启动 fund 微服务
        ↓
检查 fund 自身是否就绪

你之前处理 ECS 启动顺序、避免多个微服务同时启动造成 CPU 和内存压力时，就涉及这类机制。

## 九、判断就绪检查脚本是否存在

if test -f "$helper"; then

这是 Shell 中的条件判断。

| 语法      | 含义                               |
| --------- | ---------------------------------- |
| if        | 如果                               |
| test      | 判断条件                           |
| -f        | 判断路径是否指向一个存在的普通文件 |
| "$helper" | 取出前面定义的文件路径             |
| then      | 条件成立时执行下面的代码           |

等价写法：

if [ -f "$helper" ]; then

用 Java 类比：

if (Files.isRegularFile(Path.of(helper))) {
    // 文件存在时执行
}

## 十、如果脚本存在，则备份

  cp -a "$helper" "$fund_backup/"

等价于：

cp -a /usr/local/libexec/hhjava-wait-ready.py "$fund_backup/"

假设原来的就绪检查脚本已经存在，就将它一起备份。

此时备份目录包含四个文件：

/root/hhjava-fund-backup.a8Kp2LmQ/
├── application.yml
├── secrets.properties
├── hhjava-fund.service
└── hhjava-wait-ready.py

如果新的就绪检查脚本有问题，可以恢复原来的版本。

## 十一、如果脚本不存在

else

表示前面的条件不成立时，执行下面的代码。

和 Java 中的 else 一样。

## 十二、创建一个不存在的标记文件

  touch "$fund_backup/helper.absent"

### 1. touch 是什么？

touch 是 Linux 命令：

- 文件不存在时，创建一个空文件。
- 文件已经存在时，默认更新文件的访问时间和修改时间。

这里会创建：

helper.absent

absent 的意思是“不存在”。

这个文件不需要保存任何内容，它的文件名本身就代表一种状态。

### 2. 为什么要创建一个空文件？

假设你第一次安装 hhjava-wait-ready.py，服务器之前根本没有这个文件。

安装后发现存在问题，需要恢复修改前的状态。

这时就需要知道：原来到底有没有这个脚本？

| 备份目录中的文件     | 表示的状态       | 回退时如何处理                           |
| -------------------- | ---------------- | ---------------------------------------- |
| hhjava-wait-ready.py | 原来存在这个脚本 | 恢复旧脚本                               |
| helper.absent        | 原来没有这个脚本 | 确认没有其他服务使用后，移走新安装的脚本 |
| 两者都没有           | 备份可能不完整   | 停止操作，先核实                         |

这就是标记文件的作用。

用 Java 类比，相当于记录了一个布尔值：

boolean helperExisted = false;

只不过 Shell 使用文件保存这个状态，即使关闭终端，状态也不会消失。

## 十三、结束条件判断

Shell 使用 fi 表示 if 条件判断结束。

完整语法：

```sh
if 条件; then
    条件成立时执行
else
    条件不成立时执行
fi
```

## 十四、最后总结

整个脚本实际上只做了五件事：

① 查看当前服务配置和内存限制
              ↓
② 记录当前版本和服务进程编号
              ↓
③ 创建备份目录和暂存目录
              ↓
④ 备份当前正在使用的配置文件
              ↓
⑤ 备份就绪检查脚本或记录其不存在

它不会主动重启微服务，不会修改数据库，不会发布新代码，也不会替换正在使用的配置文件。

它的本质就是为接下来的配置修改准备一条可以恢复原状的退路。