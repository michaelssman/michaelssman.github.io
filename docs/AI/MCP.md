# MCP（Model Context Protocol）

MCP（模型上下文协议）让 AI 应用通过统一接口访问外部工具和数据。比如你给 Codex 一个 Figma 节点链接，Codex 中的 MCP 客户端就可以请求 Figma 的 MCP 服务器读取该节点。能读取哪些内容，取决于服务器提供的工具和授权账号的权限。[MCP 架构](https://modelcontextprotocol.io/docs/learn/architecture)

## 什么时候用 MCP { #mcp-skills-subagents }

如果任务需要查最新文档、读取抓包记录或把结果写入外部系统，先检查当前会话是否已有相应工具。缺少连接时，再选择可信的 MCP 服务器。

例如，主智能体可以让一个[子智能体](Agent/Subagents.md)按 [Skill](Skills/Agent%20Skills.md) 审查代码，让另一个通过 MCP 查询错误日志，最后核对两边的结果。如何选择和组合这些能力，见[扩展能力](扩展能力.md)。

## Codex 配置与验证 { #codex-mcp }

Codex 支持两种连接方式。**stdio** 由客户端启动本地程序，例如 Context7 或 Reqable。**Streamable HTTP** 通过 URL 连接服务器，例如 [Figma](#figma)。本地程序也可能访问网络，安装前要核实程序来源和授权范围。

### 添加服务器

下面以查询开发文档的 Context7 为例。先确认本机可用 `npx`，再任选一种方式配置。

在终端执行以下命令，`--` 后面是 Codex 用来启动服务器的命令和参数。

```bash
codex mcp add context7 -- npx -y @upstash/context7-mcp
```

也可以直接编辑用户配置 `~/.codex/config.toml`。只供受信任项目使用时，写入项目的 `.codex/config.toml`。

```toml
[mcp_servers.context7]
command = "npx"
args = ["-y", "@upstash/context7-mcp"]
```

同一 Codex 主机上的桌面端、CLI 和 IDE 扩展共享 MCP 配置。需要向本地程序传递环境变量时，用 `env_vars` 指定变量名，避免将密钥写入仓库。[Codex MCP 配置](https://learn.chatgpt.com/docs/extend/mcp?surface=cli)

### 确认能用

| 检查项 | 在哪里操作 | 如何判断 |
| --- | --- | --- |
| 配置已登记 | 终端执行 `codex mcp list` 和 `codex mcp get context7` | 名称、启动命令和启用状态符合预期 |
| 会话已连接 | 在目标项目新建 Codex 会话，输入 `/mcp` | 能看到对应的服务器和工具。CLI 中可用 `/mcp verbose` 排查连接问题 |
| 实际可调用 | 向 Codex 发送只读请求 | 例如“请使用 Context7 查 Flutter 的 ListView.builder 用法，注明来源”。核对工具调用和返回结果 |

换用其他服务器时，将 `context7` 替换为该服务器的名称。若远程服务需要 OAuth，按提示登录并授权。[Codex 命令参考](https://learn.chatgpt.com/docs/developer-commands)

## Figma

先在实际使用的 Codex 会话中输入 `/mcp`。已有可用的 Figma 工具时，直接做下面的只读检查。尚未接入时，选择一种方式。

- **安装插件**。在桌面端打开 **Plugins**，找到 Figma，点击 **+ → Install Figma**，按提示选择 **Allow access**。CLI 也可在 `/plugins` 中查找并安装可用的官方 Figma 插件。通用操作见 [Codex 插件管理](plugins/Plugins.md)。
- **手动连接远程服务器**。在终端运行下面的命令，按提示使用 Figma 账号授权。该方式只添加 MCP 连接，需要配套技能时另按 [Figma 接入指南](https://developers.figma.com/docs/figma-mcp-server/remote-server-installation/#codex)安装。

```bash
codex mcp add figma --url https://mcp.figma.com/mcp
```

手动接入后若未弹出登录提示，或需要重新授权，执行 `codex mcp login figma`。然后在项目或协作目录启动新会话，例如 `codex -C "/path/to/workspace"`，将示例路径换成实际目录。

在 Codex 输入框中附上目标文件或节点链接，进行只读检查。

```text
请检查 Figma 连接。若有身份查询工具，核对当前账号。
只读访问我提供的节点，返回节点名和主要组件。
分别说明能否读取设计、生成设计和直接编辑画布。无法确认的权限标为未验证。
不要创建测试页面、修改设计稿或业务代码。
```

直接编辑画布要求客户端支持该功能、连接远程 Figma MCP、使用 Professional、Education、Organization 或 Enterprise 套餐，并且账号拥有目标文件的编辑权限。只读成功只能证明有读取权限。[Figma 画布写入条件](https://developers.figma.com/docs/figma-mcp-server/write-to-canvas/)

## Reqable 抓包分析 { #codex-reqable-mcp }

打开 Reqable，在 **工具** 菜单查看 MCP 服务器配置指引。macOS 应用内置服务器，无需安装 Node.js。以下示例使用默认应用路径，其他安装位置以指引给出的路径为准。[Reqable MCP 服务器](https://reqable.com/zh-CN/docs/mcp)

需要常用的读写工具时，可以在终端直接添加。

```bash
codex mcp add reqable -- \
  /Applications/Reqable.app/Contents/Helpers/mcp-server \
  --scope minimal
```

`--scope minimal` 包含切换代理、启停抓包等写操作。**只做接口分析时，跳过上面的命令**，直接在 `~/.codex/config.toml` 中配置工具白名单。已有 `[mcp_servers.reqable]` 时修改原段落，避免重复声明。

```toml
[mcp_servers.reqable]
command = "/Applications/Reqable.app/Contents/Helpers/mcp-server"
args = ["--scope", "minimal"]
enabled_tools = [
  "capture_live_filter",
  "capture_live_get_by_id",
  "capture_live_generate_curl",
]
default_tools_approval_mode = "prompt"
```

以上配置只允许通过这个连接筛选记录、按 ID 查看请求和响应、生成 cURL 命令，并默认要求调用前确认。抓包详情和 cURL 可能包含令牌、Cookie 或个人信息，先在数据源脱敏，仅测试获授权的请求。[Codex 工具权限配置](https://learn.chatgpt.com/docs/config-file/config-reference)

在终端执行 `codex mcp get reqable` 和 `codex mcp list`，核对启用状态与白名单。手动抓取一条测试请求，在新会话用 `/mcp` 确认工具后尝试以下请求。

```text
筛选 Reqable 中路径含 /login 的测试请求，只返回记录 ID 和响应状态码。
如有异常，说明可能原因。不要输出凭据、完整请求体或执行 cURL。
```

## OMP 配置与验证 { #omp-mcp }

在 [OMP](OMP/OMP.md) 对话框中输入 `/mcp list`，查看服务器和配置来源。即使 Codex 已经能读取 Figma，也要在 OMP 中单独核对授权和可用工具。

1. 缺少连接时，用 `/mcp add` 按提示添加。例如接入 Figma 时，填写服务器名 `figma` 和上文的[远程地址](#figma)，按提示授权。
2. 如果手动编辑 JSON，项目用 `.omp/mcp.json`，默认用户配置用 `~/.omp/agent/mcp.json`。修改后输入 `/mcp reload` 重新加载。
3. 用 `/mcp test figma` 测试连接，再对目标节点执行一次只读检查。若服务器名称不同，替换命令中的 `figma`。

[OMP 官方 MCP 配置](https://github.com/can1357/oh-my-pi/blob/v19.7.0/docs/mcp-config.md)列出了配置来源、权限和排障方法。

## Orca 统一管理连接 { #orca-mcp }

如果希望同一主机上的多个 Agent 共用同一服务和授权，可以在 Orca 集中配置。

1. 打开 **Settings → MCP servers**，先在 **In your agents** 检查已有连接。选择 **Move to Orca** 会备份并移除原 Agent 配置中的对应项，**Copy to Orca** 会保留原配置。
2. 新增连接时选择 **Add a server**，从目录添加，或选择 **Custom server** 粘贴 URL、本地启动命令或 `codex mcp add` 命令。按提示完成登录。
3. 新服务器默认提供给所有 Agent。在服务器详情的 **Agents** 和 **Workspaces** 中限制使用范围，然后在目标工作区新建会话，确认工具可见并执行一次只读查询。

参见 [Orca MCP 服务器](https://orca.dev/docs/agents/mcp-servers)和 [Orca 技能与 MCP](https://orca.dev/docs/cli/skills)。

## 通过 Hook 调用 MCP 工具 { #claude-hooks-mcp }

在 Claude Code 和 Codex CLI 中，[Hook](Claude-Code-and-Codex-Hooks.md) 可以筛选工具调用，也可以在事件发生时调用已连接的外部工具。

| 目标 | 配置要点 |
| --- | --- |
| 在 Claude Code 中监听服务器请求用户输入或收到答复 | 分别使用 `Elicitation` 和 `ElicitationResult` 事件 |
| 匹配工具调用 | 在 `PreToolUse` 或 `PostToolUse` 中按 `mcp__<服务器名>__<工具名>` 匹配，例如 `mcp__memory__.*` 匹配该服务器的全部工具 |
| 触发外部工具 | 处理器类型设为 `mcp_tool`，用 `server` 指定已连接的服务器，用 `tool` 指定工具名。可选的 `input` 传入工具参数，支持从事件中取值，例如 `${tool_input.file_path}` |

例如，代码写入后要调用已连接的检查工具，在 `PostToolUse` 中配置 `mcp_tool`，只传入检查所需的字段。工具名、输入参数和敏感数据范围都要先核对。[Codex Hook 配置](https://learn.chatgpt.com/docs/hooks)

Claude Code 启动时的 `SessionStart` 和 `Setup` 发生在 MCP 服务器可用之前，客户端会跳过这些事件上的 `mcp_tool` 处理器。[Claude Code Hooks 参考](https://code.claude.com/docs/en/hooks#mcp-tool-hook-fields)

## Claude Agent SDK 与 Notion MCP { #claude-agent-sdk-notion-mcp }

以研究完成后发布到 Notion 为例，先限定谁可以写入，再安排研究流程。

1. 在 TypeScript SDK 的 `mcpServers` 中登记 Notion 的 HTTP 地址 `https://mcp.notion.com/mcp`。SDK 不会弹出浏览器登录窗口，先在同一台机器的交互式 Claude Code 会话中为该服务器完成 OAuth 授权，或由应用完成授权并通过请求头传入访问令牌。运行时用 `mcpServerStatus()` 确认状态为 `connected`，再核对目标工作区。
2. 主智能体按研究 Skill 制订计划，子智能体分别查文档、分析仓库、收集外部资料。子智能体只获得完成各自任务所需的工具。
3. 主智能体汇总学习指南、示例和 `resources.md` 中的资料。用户确认发布内容及目标页面后，再调用 Notion 工具写入并返回页面链接。

`allowedTools` 会自动批准匹配的调用。若服务器名为 `notion`，`mcp__notion__*` 会覆盖其全部工具，包括写操作。需要人工审核时，仅自动批准必要的只读工具，并为写操作保留审批。

参见 [Claude Agent SDK 的 MCP 工具权限](https://code.claude.com/docs/en/agent-sdk/mcp)和 [Notion MCP 接入](https://developers.notion.com/guides/mcp/get-started-with-mcp)。
