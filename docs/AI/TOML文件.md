# TOML 文件

## TOML 是什么文件

TOML 是一种用于保存配置的文本格式，和 JSON、YAML 的用途类似。你可以用文本编辑器打开它，里面通常是“设置项 = 设置值”，也可以用 `[分组名]` 把相关设置放在一起。[[1]](https://toml.io/en/v1.0.0)

例如：

```toml
app_name = "我的应用"
debug = true

[server]
port = 8080
```

这段配置表达的是：应用名称叫“我的应用”、开启调试、服务器端口为 8080。

## Codex 中的 Agent 配置

按照当前官方文档，放在 `.codex/agents/` 或 `~/.codex/agents/` 下、符合格式要求的独立 TOML 文件，每个文件定义一个自定义 Agent。例如，一个 `reviewer.toml` 可以写成下面这样：[[2]](https://learn.chatgpt.com/docs/agent-configuration/subagents)

```toml
name = "reviewer"
description = "负责检查代码中的问题"
developer_instructions = "检查代码的正确性，指出潜在问题，并给出修改建议。"
```

这里需要区分三个概念：

| 概念 | 含义 |
| --- | --- |
| `.toml` 文件 | 保存配置信息的文本文件 |
| Agent 定义 | 规定这个 Agent 叫什么、负责什么、遵循哪些指令 |
| 运行中的子 Agent | 系统实际启动、接到任务并执行工作的 Agent |

Codex 在分派任务时启动子 Agent。因此，**写好一个 Agent 配置文件，并不表示已经有一个子 Agent 在工作。**[[2]](https://learn.chatgpt.com/docs/agent-configuration/subagents)

可以把 Agent 配置文件理解为一份“岗位说明书”，把运行中的子 Agent 理解为“按这份说明书被安排去执行任务的工作人员”。

## 参考来源

1. [TOML 官方规范](https://toml.io/en/v1.0.0)
2. [OpenAI 官方文档 Subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents)
