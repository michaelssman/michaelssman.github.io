# Codex 插件（Plugins）

插件把相关能力放在一个可安装的包里。比如 [Ponytail](Ponytail.md) 带有审查技能和会话钩子，[Figma](../MCP.md#figma) 可以提供读取设计文件的工具。每个插件包含的内容都可能不同，先看插件详情。[OpenAI 插件架构](https://developers.openai.com/plugins/concepts/plugins)

## 安装与验证

1. **找到插件。** 在 Codex CLI 的对话框输入 `/plugins`，选择插件市场并打开详情。桌面端可从 **Plugins** 页面搜索。查看发布者、能力和所需权限。
2. **安装并授权。** 安装后，按需要连接服务，核对授权账号和工作区。若插件包含会自动运行的 [Hooks](../Claude-Code-and-Codex-Hooks.md)，在 `/hooks` 中检查脚本来源和操作范围，确认可信后再允许执行。
3. **新开会话。** 在实际使用的项目中启动新会话。按插件提供的能力检查下表对应项，再试一次只读任务。

| 检查目标 | 操作 | 如何判断 |
| --- | --- | --- |
| 插件已启用 | `/plugins` | 插件在已安装列表中且已启用 |
| 随附技能可用 | `/skills` 或输入 `$` | 能选到对应技能，核对名称及来源 |
| 外部连接可用 | `/mcp` | 能看到所需工具，调用时能读到获授权的目标内容 |
| 钩子已就绪 | `/hooks` | 相关事件已启用，所需脚本和依赖可用 |

## 调用与管理

一般可以直接描述目标，让智能体按需选择工具。要指定某个技能，在 Codex CLI 输入 `$` 后从列表选择。比如安装 Ponytail 后，可在对话框发送下面的请求。

```text
$ponytail:ponytail-review
只审查 Git 暂存区的改动，列出触发条件和代码位置，不修改文件。
```

在支持插件选择的 ChatGPT 输入框可以键入 `@` 指定插件。要暂时停用 Codex CLI 的插件，在 `/plugins` 中选中它，按空格切换。要卸载，打开详情选择卸载。若还要撤销外部账号的访问权限，另到服务方检查授权。[安装、调用和管理插件](https://learn.chatgpt.com/docs/plugins)

### 在终端管理插件

在 Shell 里用 `codex plugin marketplace list` 查看插件市场，用 `codex plugin list` 查看已安装的插件。市场里有某个插件，只说明它可供安装。安装和卸载时用 `插件名@市场名` 指定来源，完整示例见 [Ponytail](Ponytail.md)。[Codex 命令参考](https://learn.chatgpt.com/docs/developer-commands#codex-plugin)

## 何时自己打包 { #package }

只需要一套流程时，先[编写独立技能](../Skills/Agent%20Skills.md#review-staged-diff)。需要把多项技能或服务连接作为一个整体交给别人安装时，再创建插件。

- 可使用 `@plugin-creator` 生成初始结构。手动制作可移植的 Agent Plugins 包时，在根目录用 `plugin.json` 声明插件身份及组件。
- 把技能放在 `skills/<技能名>/SKILL.md`。按需声明 MCP 服务器、应用连接、钩子、图标和展示信息。账号凭据留在授权流程中。
- **插件市场**列出可安装的包及其来源。先通过本地或仓库市场测试，确认新会话能发现技能、缺少授权时能给出明确提示，再分发给团队。

具体清单和市场示例见 [OpenAI 插件打包指南](https://developers.openai.com/plugins/build/plugins)。比较技能、插件和外部连接时，见[扩展能力](../扩展能力.md)。
