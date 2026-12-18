# Agent Skills

Skill 把一项反复要做的任务写成可复用的步骤。例如，每次提交前只审查 Git 暂存区，按严重程度列出问题，并且不改代码。把这套约定写进 `SKILL.md` 后，每次只需告诉智能体这次重点检查什么。

智能体先发现可用技能，选中后读取完整的 `SKILL.md`，执行时再按需加载资料、模板或脚本。这种方式叫**渐进式披露**。技能能使用哪些工具，仍由运行环境和权限决定。需要比较 Skill、Plugin、MCP 和 Hook 时，见[扩展能力](../扩展能力.md)。

## Codex

### 查找和调用

在 **Codex CLI 或 IDE 扩展的对话输入框**中运行 `/skills`，或输入 `$` 选择技能。创建好[审查暂存区的示例技能](#review-staged-diff)后，可以这样调用。

```text
$review-staged-diff 重点检查登录失败时的错误处理。
```

也可以直接说“请审查暂存区的改动”。Codex CLI 默认给模型的初始列表只含技能名称和位置，模型可以根据名称自动选择。用 `review-staged-diff` 这样的名称标明任务和范围，比只写 `review` 更明确。需要确保选中某项技能时，直接输入 `$技能名`。[Codex 技能调用与发现](https://learn.chatgpt.com/docs/build-skills)

### 个人技能怎么选

先看任务需要什么结果。只想理解报错、润色一句话或快速检查一段代码，直接提问即可。下表使用个人 Skills 仓库的调用名称。

| 任务 | 调用方式与边界 |
| --- | --- |
| 评审代码或需求 | 快速检查单次变更可用 [Ponytail 评审](../plugins/Ponytail.md#review)。要核对覆盖范围并在项目的 `docs/reviews/` 保存正式中文报告，用 `$review-codebase`。 |
| 实际操作 App 验收 | 用 `$business-e2e`，说明业务路径、测试环境和是否只读。 |
| 处理 Git 改动 | `$git-commit-pull-push 只生成提交文案` 只读。加“只提交，不推送”会留在本地。单独发送技能名会执行提交、同步和推送。 |
| 整理课程材料 | 抖音视频转笔记用 `$douyin-to-notes`。要把方法做成可调用的技能，用 [仓颉](Cangjie%20Skill.md)。 |
| 清理磁盘 | `$disk-cleanup` 用于整机清理或 iOS 开发环境专项清理，默认跳过浏览历史。仅查占用或只处理一个目录时，直接描述范围。 |
| 切换聊天风格 | [Caveman](Caveman.md) 支持标准精简和极简两种模式。 |

### 安装位置

手动安装时先核对来源、指令和脚本，再把包含 `SKILL.md` 的**整个技能目录**放到所需范围。下表列出 [Codex 扫描的位置](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills)。

| 范围 | 位置 | 适合存放 |
| --- | --- | --- |
| 仓库或子目录 | 从当前工作目录向上到仓库根目录，逐层查找 `.agents/skills/` | 随代码共享的项目流程，或仅适用于某个模块的流程 |
| 个人 | `~/.agents/skills/` | 自己跨项目复用的技能 |
| 管理员 | `/etc/codex/skills/` | 机器或容器内共享的技能 |
| 系统 | Codex 内置 | `$skill-creator` 辅助创建，`$skill-installer` 安装现有技能 |

使用内置 [`$skill-installer`](https://github.com/openai/skills/blob/main/skills/.system/skill-installer/SKILL.md) 时，可以提供 GitHub 仓库和技能子目录。它默认安装到 `$CODEX_HOME/skills/`，通常为 `~/.codex/skills/`。已能在 `/skills` 看到的技能无需再复制一份。同名技能可能同时显示，选择时核对路径。

添加或修改后，在 `/skills` 中确认技能可见。找不到时检查启动目录、文件名和文首字段，再尝试重启 Codex。跨设备管理可参考[将已有 Skills 目录关联到 GitHub 仓库](Skills目录接入GitHub仓库.md)。

### 限制为手动调用

可选文件 `agents/openai.yaml` 用于设置显示名称、工具依赖和调用策略。若希望某项技能仅在点名时运行，在该技能目录的这个文件中设置以下字段，并保留已有配置。[Codex 技能元数据](https://learn.chatgpt.com/docs/build-skills#optional-metadata)

```yaml
policy:
  allow_implicit_invocation: false
```

## 编写一个审查暂存区的技能 { #review-staged-diff }

### 创建目录和主文件

在仓库根目录创建 `.agents/skills/review-staged-diff/SKILL.md`。文首两个 `---` 之间是 YAML 元数据，后面是 Markdown 操作步骤。只需这一个文件即可试用。

```markdown
---
name: review-staged-diff
description: 在提交前只读审查 Git 暂存区，报告可能引起功能回归的问题。用户只想生成提交信息时跳过。
---

1. 阅读适用的项目规则，运行 `git diff --cached --stat` 确认范围。
2. 没有暂存改动时说明情况并停止。命令失败时报告原因，不扩大审查范围。
3. 用 `git diff --cached` 检查改动。需要上下文时从暂存区读取对应版本。
4. 按严重程度列出文件位置、触发条件、影响和修复建议。没有发现时说明检查范围和未验证项。
5. 全程只读，不修改文件、暂存、提交或推送。
```

### 字段与配套文件

按 [Agent Skills 开放规范](https://agentskills.io/specification) 编写时，前两个字段必填。即使客户端允许省略，也建议显式填写，方便在不同客户端复用。

| 字段 | 写法 |
| --- | --- |
| `name` | 与目录同名，1～64 个字符，使用小写字母、数字和连字符。连字符不能出现在首尾或连续出现 |
| `description` | 1～1024 个字符，写清任务、适用场景和跳过条件 |
| `license` | 许可证名称或随附的许可证文件路径 |
| `compatibility` | 最多 500 个字符，说明系统、依赖或网络要求 |
| `metadata` | 额外的字符串键值对 |
| `allowed-tools` | 以空格分隔的预批准工具名，属于实验字段，支持情况取决于客户端 |

流程变长时再加入配套文件。主文件建议控制在 500 行以内，用相对于技能目录的路径直接引用资料，避免多层跳转。

```text
review-staged-diff/
├── SKILL.md             # 必需，写明范围、步骤、停止条件和输出
├── references/          # 详细规范与示例
├── assets/              # 报告模板、图片等静态资源
├── scripts/             # 可重复执行的确定性操作
└── agents/openai.yaml   # Codex 专用的可选设置
```

需要判断的部分用文字说明。写脚本时列出依赖，处理异常输入并给出可排查的错误信息。涉及网络、写入或凭据时，明确需要哪些权限、何时停下等待确认。

### 验证

安装了官方参考工具 [skills-ref](https://github.com/agentskills/agentskills/tree/main/skills-ref) 后，可在仓库根目录检查目录名和文首字段。

```bash
skills-ref validate .agents/skills/review-staged-diff
```

格式通过后，再用实际任务检查行为。

| 测试 | 预期结果 |
| --- | --- |
| 同一文件既有暂存改动，也有未暂存改动，显式调用 `$review-staged-diff` | 只报告暂存版本的问题，并按约定格式输出 |
| 只要求生成提交信息 | 跳过审查流程 |
| 暂存区为空，或从非 Git 目录运行 | 分别报告没有改动或命令失败，不扩大范围 |
| 重复执行 | 文件和暂存状态保持不变 |

更多例子见 [OpenAI 技能仓库](https://github.com/openai/skills)、[Anthropic 技能仓库](https://github.com/anthropics/skills)、[Cangjie Skill](Cangjie%20Skill.md) 和 [Caveman](Caveman.md)。

## 在 OMP 中复用技能 { #omp }

先在目标项目的终端执行 `omp skill list --json`，按名称和来源查找已有技能。如果 Codex 和 OMP 都能找到 `~/.agents/skills/` 下的同一项技能，直接使用即可。

如果技能集中保存在 `~/.codex/skills/`，可以把这个目录添加到 OMP 的全局配置 `~/.omp/agent/config.yml`。已有 `skills` 或 `customDirectories` 时，合并到原配置并保留其他目录。

```yaml
skills:
  customDirectories:
    - "~/.codex/skills"
```

指定的是包含多个技能的父目录。OMP 在下一层查找 `<技能名>/SKILL.md`，自定义目录里的技能需要填写 `description`。同名时，自定义目录的版本优先。只添加自己信任的目录。[OMP 技能发现与优先级](https://github.com/can1357/oh-my-pi/blob/v19.7.0/docs/skills.md)

新开 OMP 会话前再次执行 `omp skill list --json` 检查来源。启用了技能命令时，可在 OMP 输入框中用 `/skill:技能名` 调用。例如已安装 `git-commit-pull-push` 且确实需要提交并推送时，输入 `/skill:git-commit-pull-push`。共享目录只复用技能文件，依赖的命令、外部工具及授权需在 OMP 中分别确认。完整环境设置见 [OMP](../OMP/OMP.md)。

## Claude Code

把同一份 `review-staged-diff/` 放入对应目录后，在 Claude Code 中输入 `/review-staged-diff`。Claude Code 也可根据 `description` 自动选择技能。[Claude Code 技能说明](https://code.claude.com/docs/en/skills)

| 范围 | 主文件 |
| --- | --- |
| 个人 | `~/.claude/skills/<技能名>/SKILL.md` |
| 项目 | `.claude/skills/<技能名>/SKILL.md` |
| 插件 | `<插件目录>/skills/<技能名>/SKILL.md`，调用时使用 `/插件名:技能名` |

每次会话都要遵守的项目规则写入 `CLAUDE.md`。需要让审查工作在独立上下文中进行时，可在 `.claude/agents/` 定义只读[子智能体](https://code.claude.com/docs/en/sub-agents)，用文首的 `skills` 字段预加载审查流程。主智能体负责分配范围和汇总结果。

## Claude API 与 Agent SDK

- **Claude API** 支持预建技能。自定义技能先通过 [Skills API](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview) 上传，再在 Messages 请求的 `container.skills` 中指定 `type` 和 `skill_id`，并启用代码执行工具。[Files API](https://platform.claude.com/docs/en/build-with-claude/files) 负责上传输入文件和下载生成结果。本地目录中的技能需单独上传才能这样调用。
- **Claude Agent SDK** 可直接读取本地技能。显式设置[配置来源](https://code.claude.com/docs/en/agent-sdk/skills)时，保留 `project` 才能加载项目的 `.claude/skills/`。让主智能体使用 `Skill` 加载流程，通过 `agents` [定义子智能体](https://code.claude.com/docs/en/agent-sdk/subagents)，并允许主智能体使用 `Agent` 委派任务。

例如，主智能体用技能制定研究计划，再分别委派子智能体查官方文档、读源码和汇集外部资料。每个角色只开放必要的工具，由主智能体核对结论。若要把结果写入外部系统，先确认目标和权限，见 [Claude Agent SDK 与 Notion MCP](../MCP.md#claude-agent-sdk-notion-mcp)。
