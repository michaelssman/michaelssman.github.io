# Orca Skills

Orca 技能告诉智能体何时使用 Orca，以及怎样从本机 CLI 读取配套的操作指南。先按[编排准备步骤](../Orca/Orchestration.md#orca-cli)注册 CLI，保持 Orca 运行。

| 需要智能体做什么 | 安装的技能 |
| --- | --- |
| 创建工作树、打开终端、读取工作区状态 | `orca-cli` |
| 拆分任务、派发给多个智能体、等待回报 | `orchestration` |
| 操作桌面应用的界面 | `orca-computer-use` |

## 安装与检查

在终端运行以下命令。第一条列出可安装的技能，第二条安装开发和评审协作所需的两项技能。

```bash
orca skills install
orca skills install --skill orca-cli --skill orchestration
```

默认按用户安装。只供当前项目使用时，加 `--local`。只装给 Codex 时，加 `--agent codex`。需要操作桌面应用时，另按需安装 `orca-computer-use`。

在项目中新开 Codex 会话，用 `/skills` 确认已安装的技能可见。先试运行一条只读请求。

```text
$orca-cli 请列出当前工作区和 Git 分支，不创建工作树，也不执行修改。
```

需要把开发和评审交给不同的智能体时，继续看[登录重构与独立评审](../Orca/Orchestration.md#login-review)。

## 查阅配套指南 { #guides }

安装后的 `SKILL.md` 可能很短。完整指南由当前 Orca CLI 提供。在终端查看编排指南、可选专题和跨主机派发说明。

```bash
orca skills get orchestration --full
orca skills get orchestration --references
orca skills get orchestration --reference placement-and-remote
```

专题名称以 `--references` 列出的结果为准。升级后可用 `orca skills update --all --dry-run` 预览变动，核对安装位置后再执行 `orca skills update --all`。[Orca 官方技能指南](https://orca.dev/docs/cli/skills)

要让多个智能体访问同一个外部服务，见 [Orca 管理 MCP 连接](../MCP.md#orca-mcp)。
