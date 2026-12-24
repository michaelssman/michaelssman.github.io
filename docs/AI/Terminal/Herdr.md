# Herdr 多项目终端配置

内容整理自 Dave Ebbelaar 的 [Herdr 完整指南视频](https://www.youtube.com/watch?v=Shqtk_2Jd3c)及文中官方资料，按操作主题编排。

## 1. 理解 Herdr 会话

### 1.1 本机 Server 在哪里？

**本机 Herdr Server 是运行在这台 Mac 上的后台服务，不在云端。** “Server”描述它的职责，不表示它是一台云服务器。

| 部分 | 作用 |
| --- | --- |
| Client | 终端中看到的 Herdr 界面 |
| Server | 后台管理各工作区的面板、Shell 和 Agent 进程 |
| 本机 socket | Client 与 Server 通信的入口，不是互联网地址 |

```bash
herdr status
```

本机默认会话 socket 为 `~/.config/herdr/herdr.sock`。

### 1.2 Workspace、Tab 与 Pane

```text
Session（会话，例如 default）
├─ Workspace / Space（项目，例如 java_demo）
│  ├─ Tab（标签，例如后端开发）
│  │  ├─ Pane（面板，运行 Codex）
│  │  └─ Pane（面板，运行测试）
│  └─ Tab（标签，例如查看代码）
└─ Workspace（项目，例如 flutter_workspace）
```

## 2. 安装、备份与启动

以下命令在本机 **zsh / Bash 终端**执行，是 Shell 命令。

修改 Herdr、Agent 集成或 Auto Title 插件前，先备份涉及的配置；备份只留在本机：

```bash
herdr_backup="$HOME/.local/state/herdr-setup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$herdr_backup"
chmod 700 "$herdr_backup"
for file in \
  ".config/herdr/config.toml" \
  ".codex/config.toml" \
  ".codex/hooks.json" \
  ".codex/herdr-agent-state.sh" \
  ".omp/agent/extensions/herdr-omp-agent-state.ts" \
  ".config/herdr-auto-title/config.env"; do
  if [ -f "$HOME/$file" ]; then
    mkdir -p "$herdr_backup/$(dirname "$file")"
    cp -p "$HOME/$file" "$herdr_backup/$file"
    chmod 600 "$herdr_backup/$file"
  fi
done
```

- `$(date ...)` 生成带时间的目录名；
- `for` 逐个处理文件。
- `if -f` 检查文件是否存在，只备份已存在的文件。
- `cp -p` 保留文件属性。目录权限 `700`、文件权限 `600` 将备份限制为当前用户访问。

安装并查看版本：

```bash
brew install herdr
herdr --version
herdr --help
```

在普通 Shell 中运行以下命令，首次创建默认会话，之后连接已有会话：

```bash
herdr
```

## 3. Herdr 配置与快捷键

### 3.1 config.toml 与重载

文件：`~/.config/herdr/config.toml`。

Herdr 使用 `config.toml` 管理主题、侧栏、快捷键和行为。可以向 Agent 描述需要的效果，让它结合官方配置文档修改。

```toml
# 本机配置已完成，直接进入工作区。
onboarding = false

[terminal]
default_shell = "/bin/zsh"
shell_mode = "login"

[theme.custom]
red = "#4e82ef"
teal = "#4e82ef"
yellow = "#a78bfa"
active_row_bg = "#45475a"

[keys]
prefix = "ctrl+b"
new_tab = ["prefix+c", "cmd+t"]
close_tab = ["prefix+shift+x", "cmd+w"]
goto = ["prefix+g", "cmd+k"]
previous_tab = ["prefix+p", "ctrl+alt+left"]
next_tab = ["prefix+n", "ctrl+alt+right"]
previous_workspace = "ctrl+alt+up"
next_workspace = "ctrl+alt+down"
cycle_pane_next = ["prefix+tab", "alt+up"]
cycle_pane_previous = ["prefix+shift+tab", "alt+down"]

[[keys.command]]
key = ["cmd+shift+g", "prefix+d"]
type = "popup"
command = "cd \"${HERDR_ACTIVE_PANE_CWD:-.}\" && exec lazygit"
description = "Git status"
width = "90%"
height = "85%"

[ui]
window_title = "{workspace} | {tab}"
show_agent_labels_on_pane_borders = true
agent_panel_sort = "priority"
prompt_new_tab_name = false
status_indicators = "dots"
copy_on_select = false

[ui.sidebar.agents]
row_gap = 1
rows = [["state_icon", "workspace"], ["tab"]]

[ui.sidebar.spaces]
row_gap = 1
rows = [["state_icon", "workspace"], ["branch", "git_status"]]

[ui.toast]
delivery = "herdr"

# 提示音
[ui.sound]
enabled = false
```

这里将 Shell 设为登录式 zsh，保留原有窗口标题、Agent 边框标签、应用内通知和静音。侧栏第一行显示状态和项目，第二行显示标签或 Git 分支；工作区额外保留 `git_status`。`copy_on_select = false` 表示选中文字后显式复制，不自动覆盖剪贴板。

修改后先检查，再重载正在运行的服务：

```bash
herdr config check
herdr server reload-config
```

看到 `config: ok` 和 `status: applied` 后，配置文件及服务端已接受变更。**在当前 Herdr 客户端再按 `Ctrl+b → Shift+r`**，使客户端外观、快捷键和选中服务端一起重载；无需停止服务。[配置参考](https://herdr.dev/tui/docs/config-reference/)

### 3.2 日常快捷键与鼠标

可用 `herdr --default-config` 查看默认配置，在 Herdr 内按「前缀 → `?`」查看当前绑定。

#### Herdr 自带的默认快捷键

| 操作 | 按完前缀后，再按 |
| --- | --- |
| 查看快捷键 / 打开设置 / 重载配置 | `?` / `s` / `Shift+r` |
| 打开工作区选择器 | `w` |
| 打开跳转窗口，搜索工作区、标签或 Agent | `g`；进入窗口后按 `/` 输入关键词 |
| 新建标签 / 关闭当前标签及其中程序 | `c` / `Shift+x` |
| 上一个 / 下一个标签 | `p` / `n` |
| 跳到第 1～9 个标签 / 重命名当前标签 | 数字 `1`～`9` / `Shift+t` |
| 左右分屏 / 上下分屏 | `v` / `-` |
| 聚焦左 / 下 / 上 / 右侧面板 | `h` / `j` / `k` / `l` |
| 循环到下一个 / 上一个面板 | `Tab` / `Shift+Tab` |
| 放大或还原当前面板 / 进入分屏尺寸调整模式 | `z` / `r` |
| 显示或收起侧栏 | `b` |
| 进入滚动与复制模式 | `[` |
| 跳到可用的通知目标 | `o` |
| 暂时离开会话，让任务在后台继续 | `q` |

#### 本机自定义快捷键

这些绑定来自第 3.1 节的 `[keys]` 和 `[[keys.command]]`。

| 本机按法 | 操作 |
| --- | --- |
| `Cmd+T` / `Cmd+W` | 新建 Herdr 标签 / 关闭当前 Herdr 标签及其中程序 |
| `Cmd+K` | 打开 Herdr 搜索跳转窗口，等效于默认的「前缀 → `g`」 |
| `Ctrl+Option+←` / `Ctrl+Option+→` | 上一个 / 下一个标签 |
| `Ctrl+Option+↑` / `Ctrl+Option+↓` | 上一个 / 下一个工作区；这两个动作默认未绑定 |
| `Option+↑` / `Option+↓` | 循环到下一个 / 上一个面板 |
| `Cmd+Shift+G` 或 前缀 → `d` | 在当前面板目录打开 Lazygit 浮动窗口。 |

**复制与鼠标：** 进入[复制模式](https://herdr.dev/tui/docs/keyboard/#copy-mode)后，用方向键或 `h/j/k/l` 移动，按 `v` 开始选择、`y` 复制、`q` 退出。`Esc` 优先取消选择或搜索。默认鼠标模式下，可拖动分屏边界调整大小，按住 Ctrl 单击网页链接打开。Herdr 默认在鼠标选中后自动复制；本机设了 `copy_on_select = false`，因此要在选中后按 `Ctrl+C` 复制。

## 4. 工作区、项目与 worktree

多个有关联的仓库可以放在同一个 Session 中，例如一个产品的后端、移动端和管理文档；完全独立的工作也可另建命名会话。

### 4.1 使用现有工作区

```bash
herdr workspace list
```

首次配置一台新机器时，可执行：

```bash
herdr workspace create --cwd "/Users/michael/Documents/java_demo" --label "java_demo"
herdr workspace create --cwd "/Users/michael/Documents/flutter_workspace" --label "flutter_workspace"
```

### 4.2 单独的命名会话

在普通 Shell 中执行，避免在 Herdr 面板内再嵌套一层 TUI：

```bash
herdr session list
herdr --session app
# 以后重新连接同一会话：
herdr session attach app
```

可以让 `app` 会话管理后端、移动端等有关联的工作区，也可以继续使用目前的默认会话。创建新 Session 不会自动搬走旧 Session 中的工作区和进程。

### 4.3 添加已有 Git worktree

先确认它确实属于源仓库：

```bash
git -C "/Users/michael/Desktop/yuncai/kjxy/ios-kjxy" worktree list
```

例如源仓库为 `/Users/michael/Desktop/yuncai/kjxy/ios-kjxy`，已有 worktree 为 `/Users/michael/Desktop/yuncai/kjxy/refactor1.0`：

```bash
herdr worktree open \
  --cwd "/Users/michael/Desktop/yuncai/kjxy/ios-kjxy" \
  --path "/Users/michael/Desktop/yuncai/kjxy/refactor1.0" \
  --label "重构1.0"
```

- `--cwd` 确定源仓库。
- `--path` 指向已存在的 worktree。
- `--label` 设置显示名称。

需要新建 worktree 时可用 `Ctrl+b → Shift+g` 打开 Herdr 新建界面。

### 4.4 关闭工作区

先在 Shell 中查询工作区，核对 ID 和项目名称：

```bash
herdr workspace list
herdr workspace get WORKSPACE_ID
```

将下面的 `WORKSPACE_ID` 替换为查询到的工作区 ID，`PRIMARY_WORKSPACE_ID` 替换为主项目的工作区 ID。按需选择一种关闭方式：

```bash
# 关闭单个工作区，包括某个子 worktree 的 Herdr 入口
herdr workspace close WORKSPACE_ID

# 关闭整个项目组：主工作区及其关联的 worktree 工作区
herdr workspace close PRIMARY_WORKSPACE_ID --group
```

主项目仍有打开的子 worktree 时，不加 `--group` 会返回 `workspace_group_close_required`；只有确实要关闭整个项目组时才加。

`herdr worktree remove` 和界面的 `Delete worktree checkout` 会删除 worktree 目录，不用于单纯关闭入口。参见 [Herdr CLI 工作区与 worktree 说明](https://herdr.dev/tui/docs/cli-reference/#worktrees)。

## 5. Agent 集成与状态

### 5.1 安装 Codex / OMP 集成

完成备份后运行：

```bash
herdr integration install codex
herdr integration install omp
herdr integration status
```

安装会写入 `~/.codex/herdr-agent-state.sh`、注册 `hooks.json` 的 `SessionStart` 事件，并确保 `config.toml` 中的 `[features] hooks = true`。

该 hook 向 Herdr 本机 socket 报告 Codex 会话身份，供重启后恢复对话使用；Codex 的工作状态仍由 Herdr 检测界面判断。

| 集成 | 写入或修改的文件 | 作用 |
| --- | --- | --- |
| Codex | `~/.codex/herdr-agent-state.sh`、`hooks.json`、`config.toml` | 注册 SessionStart，启用 hooks，记录原生会话身份 |
| OMP | `~/.omp/agent/extensions/herdr-omp-agent-state.ts` | 报告状态及原生会话，支持后续恢复 |

### 5.2 识别 Agent 工作状态

也可以在 Menu → Settings 的 Integrations 安装或更新 Agent 集成，并查看主题、状态指示和声音设置。

需要区分“屏幕上识别到了 Codex”和“已安装集成”。以本机 **Herdr 0.9.5** 为准，Codex v10 hook 只报告原生会话身份，工作状态主要由屏幕检测；OMP v10 扩展同时报告生命周期和会话。不能笼统说所有 Agent 都靠 hook 上报全部状态。

| 状态 | 含义 |
| --- | --- |
| `working` | 正在处理任务 |
| `blocked` | 等待问题回答或操作授权 |
| `done` | 在你查看别处时完成，尚未查看 |
| `idle` | 已查看，等待下一条提示词 |
| `unknown` | 无法可靠判断，不能据此认定完成 |

要让主 Agent 在其他面板派发任务，见 [Herdr Skill](../Skills/Herdr%20Skill.md)。要让标签和面板自动显示会话名，见 [Herdr 插件 Auto Title](../plugins/Herdr%20插件.md)。

## 6. 离开、关闭、恢复与升级

| 目的 | 操作 | 结果 |
| --- | --- | --- |
| 暂时离开 | `Ctrl+b → q` | 分离客户端，后台任务继续 |
| 回到默认会话 | 普通 Shell 中 `herdr` | 重新连接 |
| 回到命名会话 | `herdr --session app` | 连接或创建该会话 |
| 关闭当前面板 | `Ctrl+b → x` | 结束该面板及程序 |
| 关闭当前标签 | `Cmd+W` / `Ctrl+b → Shift+x` | 结束标签中的面板 |
| 关闭当前工作区 | `Ctrl+b → Shift+d` | 结束该工作区中的面板，保留项目文件 |
| 停止命令指向的 Server | `herdr server stop` | 结束该服务管理的全部面板进程 |
| 停止命名会话 | `herdr session stop app` | 结束 app 会话中的面板进程 |

Mac 重启会结束原进程。Herdr 默认启用 Agent 会话恢复，依赖有效的集成记录与 Agent 自身会话；它是新进程恢复对话，不是旧进程继续运行。无法恢复时回到相应目录的新 Shell。实验性 pane history 只是保存屏幕内容，可能保存敏感终端输出，本机没有开启。[会话恢复说明](https://herdr.dev/tui/docs/session-state/)

Homebrew 安装由 Homebrew 升级：

```bash
brew upgrade herdr
herdr --version
herdr status
herdr integration status
```

若以后使用远程服务器，可在普通终端运行 `herdr --remote 你的SSH别名`，此时界面在本机，面板进程在远端。先确认普通 SSH 能登录；本机这次没有配置远程机器。[SSH 与持久化](https://herdr.dev/tui/docs/persistence-remote/)

## 7. 配置记录与排查

日常开始工作：在终端运行 `herdr` → `Cmd+K` 找项目 → 新建标签 → 确认项目目录 → 运行 `codex` 或 `omp`。

| 现象 | 检查方法 |
| --- | --- |
| Herdr 颜色或快捷键还是旧的 | `herdr config check`，然后 `Ctrl+b → Shift+r` |

查看配置与备份目录：

```bash
open "$HOME/.config/herdr"
open "$HOME/.local/state/herdr-setup"
```
