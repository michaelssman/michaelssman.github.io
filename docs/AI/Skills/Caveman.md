# Caveman：精简 Agent 回复

Caveman 让智能体先给答案，保留必要条件、步骤和风险。只想让某次回答短一点，直接说“这次只给结论和命令”即可。希望接下来的对话都保持同一种风格时，再切换模式。

这里使用基于 [Caveman](https://github.com/JuliusBrussee/caveman) 定制的个人版。两种模式共用一个 `caveman/SKILL.md`，按需开启，只在当前会话中生效。

## 1. 在 Codex 中使用

在 **Codex 对话框**输入 `/skills`，找到 `caveman`。下表中的指令也在对话框里发送。

| 指令 | 作用 |
| --- | --- |
| `$caveman` | 标准模式，先给结论，再补必要的原因、步骤和验证结果 |
| `$caveman ultra` | 极简模式，只问常规命令时可直接给命令 |
| `$caveman status` | 查看当前会话模式，不切换模式 |
| `stop caveman` | 关闭 Caveman，恢复正常表达 |

也可以把模式和任务一起发送。

```text
$caveman ultra 用简体中文解释这段报错，给出修复步骤和验证方法。
```

极简模式下，临时说“这次详细解释”就能展开当前回答，下一次仍沿用极简模式。想持续切回标准模式，发送 `$caveman`。

精简只影响聊天措辞。关键条件、风险和未验证项仍需说明，代码、文档和提交信息遵循各自的写作要求。

## 2. 在另一台电脑复用

1. 从自己的 [Skills 仓库](Skills目录接入GitHub仓库.md) 取出完整的 `caveman/` 目录，确认 `SKILL.md` 中有 `$caveman` 和 `$caveman ultra` 两种模式。
2. 将它放到 [Codex 个人技能目录](Agent%20Skills.md#codex)。如果已同步到 `~/.codex/skills/caveman/`，直接使用即可。已有同名技能时先比较内容，避免上游安装包覆盖定制规则。
3. 新开会话，发送 `$caveman ultra`，再发送 `$caveman status`。应显示 `ultra`。发送 `stop caveman` 后再查询，应显示未启用。

代码精简由另一个个人技能 `simplify-code` 负责。切换 Caveman 的回复风格不影响它。
