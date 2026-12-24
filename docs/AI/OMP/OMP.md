# OMP

OMP（Oh My Pi）是运行在终端中的 AI 编程工具，支持模型登录、文件操作、命令执行和子 Agent 调度。

## 1. 本机安装范围

| 内容 | 路径或用途 |
| --- | --- |
| OMP 程序 | `~/.local/bin/omp` |
| 全局配置 | `~/.omp/agent/config.yml` |
| 全局行为规范入口 | `~/.omp/agent/RULES.md` |
| 协作目录 | `/Users/michael/Documents/app-management` |
| 协作项目配置与规则 | 协作目录的 `.omp/config.yml`、`.omp/RULES.md` |
| 五角色入口 | 协作目录的 `.omp/agents/*.md` |

## 2. 安装官方稳定版

### 2.1 核对版本与现有安装

```sh
uname -m
command -v omp
```

已有 `omp` 时先执行 `omp --version` 并确认其安装方式，避免同时使用 Homebrew、Bun 和手动二进制管理同一命令。

### 2.2 下载并检查官方安装脚本

```sh
OMP_VERSION="v18.15.0"
OMP_INSTALL_SCRIPT="$(mktemp -t omp-install)"
curl --fail --location \
  "https://raw.githubusercontent.com/can1357/oh-my-pi/${OMP_VERSION}/scripts/install.sh" \
  --output "$OMP_INSTALL_SCRIPT"
sh -n "$OMP_INSTALL_SCRIPT"
less "$OMP_INSTALL_SCRIPT"
```

在 `less` 中按 `q` 退出。确认脚本来自官方仓库后安装：

```sh
PI_INSTALL_DIR="$HOME/.local/bin" \
  sh "$OMP_INSTALL_SCRIPT" --binary --ref "$OMP_VERSION"
"$HOME/.local/bin/omp" --version
```

- `PI_INSTALL_DIR` 指定安装目录，安装器没有 `--prefix` 参数。
- `--binary` 使用预编译程序，不需要额外安装 Bun 或 Rust 工具链。
- `--ref` 固定安装版本；必须与 `--binary` 一起使用，否则安装器可能选择源码安装。
- 安装器从官方构建服务获取二进制及 SHA-256，校验一致后替换程序，并执行版本检查。

### 2.3 确认终端可以找到命令

```sh
command -v omp
omp --version
```

在 `~/.zprofile` 中加入一次：

```sh
export PATH="$HOME/.local/bin:$PATH"
```

### 2.4 直接安装官方 Release 二进制

安装器下载不顺畅时，可以从同一官方 Release 下载文件并校验后安装。

以下示例仅适用于 **v18.15.0、macOS arm64**。更新版本或更换架构时，必须重新从[官方构建元数据](https://build.stencil.so/api/products/omp/versions/18.15.0/macos-arm64)获取对应 `file.sha256`，不能沿用旧值。

```sh
OMP_BINARY="$(mktemp -t omp-binary)"
curl --fail --location \
  "https://github.com/can1357/oh-my-pi/releases/download/v18.15.0/omp-darwin-arm64" \
  --output "$OMP_BINARY"
printf '%s  %s\n' \
  "d36dfabf0ee52d6f08efadb59c46f0349545c6f6975522417adae29646e73e34" \
  "$OMP_BINARY" | shasum -a 256 -c -
```

只有看到 `OK` 才继续；已有程序时先退出 OMP 并备份旧程序：

```sh
mkdir -p "$HOME/.local/bin"
install -m 755 "$OMP_BINARY" "$HOME/.local/bin/omp"
"$HOME/.local/bin/omp" --version
```

## 3. 配置全局行为

创建目录：

```sh
mkdir -p "$HOME/.omp/agent"
```

编辑 `~/.omp/agent/config.yml`：

```yaml
tools:
  approvalMode: write
```

`write` 让主会话自动批准读写类工具，执行命令、派工等执行类工具需要审批。显式工具策略可能进一步改变结果。要沿用 Codex 中的 Git 等工作流，按[在 OMP 中复用技能](../Skills/Agent%20Skills.md#omp)配置并验证。

创建 `~/.omp/agent/RULES.md`，引用现有个人规则：

```markdown
# 个人协作规范

默认使用简体中文。遵循 `~/.codex/AGENTS.md` 的个人规范。已设置 `CODEX_HOME` 时从该目录读取。进入项目时读取仓库及目标目录适用的 `AGENTS.md`，由项目入口按任务引用工程、文档等分册。

保留用户改动，不读取无关凭据，不在配置、交付或日志中写入明文密钥。Git 写操作、发布、真实数据修改和收费操作须有明确授权。OMP 工具审批、额外工作目录和角色工具列表不能替代系统级隔离。
```

个人偏好集中在全局入口。工程与文档分册由各项目的 `AGENTS.md` 引用，普通问答无需加载整套规范。

## 4. 接入 Java／Flutter 协作目录

### 4.1 配置目录与并发

```sh
mkdir -p "/Users/michael/Documents/app-management/.omp/agents"
```

编辑 `/Users/michael/Documents/app-management/.omp/config.yml`：

```yaml
task:
  maxConcurrency: 3
  maxRecursionDepth: 1
  isolation:
    enabled: false
workspace:
  additionalDirectories:
    - /Users/michael/Documents/java_demo
    - /Users/michael/Documents/flutter_workspace
```

- 最多同时运行 3 个子 Agent，子 Agent 不再派工。
- 额外目录让会话发现两个项目的上下文；它不是文件访问白名单。
- `omp config set` 默认修改全局配置；项目配置应直接编辑本文件。

### 4.2 创建 OMP 的协作规则

编辑协作目录的 `.omp/RULES.md`：

```markdown
# OMP 协作入口

先读取协作目录的 `AGENTS.md`，按其入口加载适用规则。各子 Agent 独立读取全局、协作和目标项目规则，不假定已继承父会话的指令。

- OMP 支持时，用 `task` 的 `agent` 字段选择 `.omp/agents/` 下的角色。角色不可用时，按 `AGENTS.workflow.md` 的派工规则处理，保留对应角色的工具限制。
- 仅复用 `.codex/agents/<角色>.toml` 中的职责说明。工具与权限以当前 OMP 会话为准，使用 Figma 前确认连接和目标文件权限。
- 协作目录不属于 Git 仓库，额外工作目录不会隔离其他路径。Java 和 Flutter 使用各自仓库或分配的实际 worktree，不合并仓库，不假定 OMP 自动隔离任务。
```

OMP 子 Agent 不自动继承名为 `AGENTS.md` 的上下文文件，所以这里及各角色入口显式要求读取。[任务上下文限制](https://github.com/can1357/oh-my-pi/blob/v18.15.0/docs/tools/task.md#gotchas)。

### 4.3 创建五个角色入口

OMP 不直接加载 `.codex/agents/*.toml`。本配置新增 Markdown 入口，要求 Agent 读取原 TOML 的 `developer_instructions`，让职责继续只有一个维护位置。

| 角色 | 内置工具 | 职责来源 |
| --- | --- | --- |
| product | read、grep、glob | `.codex/agents/product.toml` |
| designer | 上述工具及 write、edit、bash | `.codex/agents/designer.toml` |
| backend | 上述工具及 write、edit、bash | `.codex/agents/backend.toml` |
| flutter | 上述工具及 write、edit、bash | `.codex/agents/flutter.toml` |
| reviewer | read、grep、glob、bash | `.codex/agents/reviewer.toml` |

例如 `.omp/agents/product.md`：

```markdown
---
name: product
description: 小木记账产品经理：梳理现有逻辑、范围和验收条件。
tools: [read, grep, glob]
spawns: []
---

你担任 product。执行任务前必须读取 `/Users/michael/Documents/app-management/.codex/agents/product.toml`，以其中的 `developer_instructions` 为职责和工作约束。
同时读取 `/Users/michael/.codex/AGENTS.md`、`/Users/michael/Documents/app-management/AGENTS.md`、`/Users/michael/Documents/app-management/docs/current-iteration.md`，并按任务读取目标项目规范。
仅执行主 Agent 本次分配的范围，返回成果和验证证据；不再派工，不修改共享迭代记录，不执行 Git 提交、推送或发布。
```

在另一台机器重建时，可用以下 Python 3 脚本生成全部五个入口。执行目录不限；目标角色文件已经存在时会停止，不覆盖已有内容：

```sh
python3 - <<'PY'
from pathlib import Path
import json

root = Path('/Users/michael/Documents/app-management')
roles = {
    'product': ('产品流程、范围和验收条件', ['read', 'grep', 'glob']),
    'designer': ('UI、交互规范和可点击原型', ['read', 'grep', 'glob', 'write', 'edit', 'bash']),
    'backend': ('Java 后端开发和测试', ['read', 'grep', 'glob', 'write', 'edit', 'bash']),
    'flutter': ('Flutter 移动端开发和测试', ['read', 'grep', 'glob', 'write', 'edit', 'bash']),
    'reviewer': ('独立审查与验收', ['read', 'grep', 'glob', 'bash']),
}
for role in roles:
    assert (root / f'.codex/agents/{role}.toml').is_file(), f'缺少职责文件：{role}'
    assert not (root / f'.omp/agents/{role}.md').exists(), f'角色已存在：{role}'
(root / '.omp/agents').mkdir(parents=True, exist_ok=True)
for role, (description, tools) in roles.items():
    text = (
        f'---\nname: {role}\ndescription: {description}\n'
        f'tools: {json.dumps(tools)}\nspawns: []\n---\n\n'
        f'你担任 {role}。先读取 `{root}/.codex/agents/{role}.toml`，'
        '遵循其中的 developer_instructions。\n'
        f'再读取 `/Users/michael/.codex/AGENTS.md`、`{root}/AGENTS.md`、'
        f'`{root}/docs/current-iteration.md` 及目标项目适用规范。\n'
        '仅执行本次分配范围，返回成果和验证证据；不再派工，不修改共享迭代记录，'
        '不提交、推送或发布。\n'
    )
    (root / f'.omp/agents/{role}.md').write_text(text, encoding='utf-8')
print('已创建五个 OMP 角色入口')
PY
```

以后修改职责时维护原 TOML；角色名称、描述或工具列表变化时同步 Markdown 入口。`spawns: []` 禁止角色继续委派。工具列表仅限制内置工具，接入 [MCP](../MCP.md) 或扩展后还要检查实际可用工具；reviewer 的 bash 可运行测试，也具有执行命令的能力。[官方角色契约](https://github.com/can1357/oh-my-pi/blob/v18.15.0/docs/task-agent-discovery.md)。

## 5. 登录模型与首次启动

1. **连接模型服务。** 使用 ChatGPT 订阅时：

   ```sh
   omp login openai-codex
   ```

   使用其他服务时运行 `omp login`，选择对应服务并按提示操作。

2. **进入协作目录启动：**

   ```sh
   cd "/Users/michael/Documents/app-management"
   omp
   ```

3. **在 OMP 会话输入 `/model`。** 选择已经登录且有权限的模型；若希望下次沿用，在模型角色设置中配置 `default`。五个角色未固定独立模型，初次使用不必配置多供应商路由。
4. **输入 `/agents`。** 确认有 `product`、`designer`、`backend`、`flutter`、`reviewer`；它们是角色定义列表。`Alt+A` 打开的是运行中的 Agent Hub，两者用途不同。
5. **先做只读检查：**

   ```text
   先读取协作规范和当前迭代，仅核对两个 Git 仓库状态。
   告诉我当前迭代、下一步及可用的五个角色。
   不修改业务文件，不执行提交、推送或发布，不派发开发任务。
   ```

## 6. 日常使用

### 发起一个新需求

```text
按现有协作规范推进本轮需求：改善【具体页面或流程】。
先让 product 调查现有实现，给我一个推荐方案、范围和验收条件。
产品方案批准后交 designer 做可点击原型；原型批准后再开发。
前后端有接口依赖时先明确契约，再安排 backend 和 flutter。
完成后由 reviewer 独立验收，给我可运行入口与实际验证证据。
当前先停在产品审核节点，不提前改业务代码。
```

### 恢复已有工作

```text
读取 docs/current-iteration.md，核对实际 Git 状态。
沿用已有批准范围，从记录的下一步继续；不要重复启动已完成的迭代。
本轮只处理【具体范围】，交付后更新迭代记录。
```

### 常用入口

| 操作 | 命令或快捷键 |
| --- | --- |
| 模型选择 | `/model` |
| 角色定义与设置 | `/agents` |
| 运行中子 Agent 的状态、对话和干预 | `Alt+A` |
| 配置设置 | `/settings` |
| 历史会话选择 | `/resume` |
| 调用已有技能 | 见 [OMP 技能的发现与调用](../Skills/Agent%20Skills.md#omp) |
| 查看当前快捷键 | `/hotkeys` |

## 7. 审批与能力边界

- **主会话与子 Agent 的审批不同。** 主会话采用 `write`；子 Agent 因没有交互审批界面，会使用 `yolo`。显式拒绝策略仍生效，需要交互确认的策略在无界面时会阻止执行。批准父任务前先检查其范围，不能假定子任务每条命令都会再次询问。
- **行为规范不等于沙箱。** OMP 进程使用当前账户权限，额外目录、角色职责和工具审批都不提供与 Codex `workspace-write` 等价的操作系统隔离。
- **本次未配置自动 worktree 合并。** 单仓库后续要使用隔离时，需要从该 Git 仓库启动，配置隔离能力，并给任务显式设置 `isolated: true`；不能从本协调目录自动隔离两个外部仓库。
- **设计工具。** 本例使用本地 HTML 原型。需要操作 Figma 时，先按 [OMP 的 MCP 接入与验证](../MCP.md#omp-mcp)核对连接和文件权限。
- **未安装 Java 语言服务器或额外调试器。** 本配置通过现有 Maven／Flutter 命令开展验证，没有承诺后台 Agent 已获得 LSP 语义分析。需要时再按 [LSP 官方配置](https://github.com/can1357/oh-my-pi/blob/v18.15.0/docs/lsp-config.md) 配置真实模块目录及语言服务器，并核对 `task.enableLsp`。

来源：[审批模式](https://github.com/can1357/oh-my-pi/blob/v18.15.0/docs/approval-mode.md)、[任务隔离](https://github.com/can1357/oh-my-pi/blob/v18.15.0/docs/tools/task.md)。

## 8. 检查配置

### 检查实际生效值

在协作目录执行：

```sh
cd "/Users/michael/Documents/app-management"
omp --version
omp config path
omp config get tools.approvalMode --json
omp config get task.maxConcurrency --json
omp config get task.maxRecursionDepth --json
omp config get task.isolation.enabled --json
omp config get workspace.additionalDirectories --json
```

预期分别为已安装版本、全局配置目录、`write`、`3`、`1`、`false`、两个项目目录。配置命令不需要先发起模型对话。

如果角色没有出现，检查启动目录、`.omp/agents/*.md` 的 frontmatter，以及被引用的职责文件是否存在。`omp agents` 没有 `list` 子命令；不要运行 `omp agents unpack` 来检查，它会写出内置角色文件。
