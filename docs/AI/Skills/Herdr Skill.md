# Herdr Skill

[Herdr](../Terminal/Herdr.md) 的 `herdr` 技能教 Agent 使用 CLI 创建面板、启动其他 Agent、传递任务并读取结果。常见分工是一个 Agent 开发，另一个独立评审。也可以在普通面板中运行测试或开发服务器。

Herdr 的集成负责关联会话，[Auto Title 插件](../plugins/Herdr%20插件.md)负责命名。只想看状态或改标题时，无需安装这个技能。

## 1. 安装与检查

先安装 Herdr，再选一种方式。只需给主动操作 Herdr 的 Agent 配置技能。

- 通用安装可在终端运行 `npx skills add herdrdev/herdr --skill herdr -g`，省略 `-g` 则安装到当前项目。
- 要使用与本机 Herdr 版本一致的说明，可用 `herdr --skill` 导出。下面以本机 Codex 的技能目录为例。

```bash
mkdir -p "$HOME/.codex/skills/herdr"
skill_file="$HOME/.codex/skills/herdr/SKILL.md"
if [ -e "$skill_file" ]; then
  herdr --skill | diff -u "$skill_file" -
else
  herdr --skill > "$skill_file"
fi
```

已有文件时只比较差异。Herdr 升级后也可重新检查，有本地修改先备份再合并。需要让 OMP 读取同一份说明时，见[在 OMP 中复用技能](Agent%20Skills.md#omp)。

在 Herdr 面板中打开 Codex 新会话，输入 `/skills` 确认能找到 `herdr`。用以下请求验证分派流程。

## 2. 让另一个 Agent 审核改动

```text
使用 Herdr skill，在当前项目旁边创建一个面板，启动名为 reviewer 的 Codex。
让它只审核当前 Git diff，重点检查正确性、兼容性和测试遗漏，不修改文件。
保留我的焦点，等待它完成，读取结果后由你核查，最后向我报告有效问题。
遇到需要授权的操作先汇报。不要关闭现有面板或停止 Herdr Server。
```

在 [Herdr 指南视频](https://www.youtube.com/watch?v=Shqtk_2Jd3c) 演示的协作中，协调者需要明确安排消息传递和等待。分派任务时写清文件范围、修改权限和验收标准，收到结果后由主 Agent 核查、用户验收。

## 3. 理解底层命令

以下命令演示同一流程。已由 Agent 分派任务时，无需再执行一遍。在 Herdr 面板里的 Shell 中先检查环境，保留原面板焦点并在右边新建面板。

```bash
if [ "${HERDR_ENV:-}" = 1 ]; then
  herdr agent list
  herdr pane split --current --direction right --cwd "$PWD" --no-focus
else
  printf "%s\n" "请先在 Herdr 面板内启动 Agent，不在外部接管当前会话。"
fi
```

只有创建成功后才继续。从返回的 JSON 读取 `result.pane.pane_id`，用它替换下面的“实际面板ID”。先确认 `reviewer` 未被使用，再逐条执行。若启动失败，先检查面板，避免把消息发给已有 Agent。

```bash
herdr agent start reviewer --kind codex --pane "实际面板ID"
herdr agent prompt reviewer "只审核当前 Git diff，不修改文件。" --wait --timeout 120000
herdr agent read reviewer --source recent-unwrapped --lines 120
```

`--wait` 最多等待这里设置的 120 秒。返回 `idle` 或 `done` 时读取输出并核对评审结果。若是 `blocked`，先查看授权或提问内容。超时也要先查看输出，避免重复派发。

参考 [Herdr 官方技能](https://herdr.dev/tui/docs/agent-skill/)和 [CLI 命令](https://herdr.dev/tui/docs/cli-reference/)。
