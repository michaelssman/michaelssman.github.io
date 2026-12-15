# Orca 多智能体编排（Orchestration）

把需求交给一个主智能体，由它拆任务、启动执行智能体（worker）、收集结果，再交给你审核。只想把工作交给另一个智能体时，用 `orca-cli` 创建工作树并启动会话就够了。需要它回来报告结果，或需要按依赖安排开发、评审和测试时，用 `orchestration`。[官方编排指南](https://orca.dev/docs/cli/orchestration)

## 1. 准备 CLI 和技能

在 **Settings → General → Orca CLI** 注册命令行工具。保持 Orca 运行，在项目终端执行下面两条命令。第一条应打印 CLI 路径，第二条应返回运行状态。[官方 CLI 安装说明](https://orca.dev/docs/cli/overview#install--verify)

```bash
command -v orca
orca status --json
```

首次使用时安装两个技能。`orca-cli` 操作工作树和终端，`orchestration` 管理任务、派发和回报。最后一条命令可随时查看与本机 Orca 版本配套的完整指南。[官方技能安装说明](https://orca.dev/docs/cli/skills)

```bash
orca skills install --skill orca-cli --skill orchestration
orca skills get orchestration --full
```

## 2. 实例：拆分登录重构，再交给另一位智能体评审

![Orca 将登录重构拆到 auth-pr-1 和 auth-pr-2 两个工作树](./assets/企业微信20261111-102106.png)

截图中的 `auth-pr-1` 负责用户表迁移，`auth-pr-2` 负责 `withSession` 会话中间件。Git 工作树让两位开发者分别修改各自目录里的文件。如果中间件依赖新增字段，第二个工作树需要从包含迁移的提交开始，或在测试前整合该改动。**任务依赖决定什么时候可以开工，分支起点决定 worker 能看到哪一版代码。** [Orca 工作树说明](https://orca.dev/docs/model/worktrees)

在项目的主智能体会话里，可以直接这样说：

```text
请使用 Orca 的 orchestration 技能协调这次登录重构，我负责最终审核。

1. 先检查仓库现状，将用户表迁移和会话中间件拆成两个任务。说明它们能否并行，以及各自从哪个分支或提交开始。
2. 让 Codex 在各自的工作树里开发，分别报告分支、修改范围、测试命令和实际结果。
3. 两部分完成后，让另一位已配置的智能体检查整合后的代码并运行登录回归测试。交接时写明工作树、比较基准、待测版本和验收条件，确保它能看到完整改动。
4. 若评审发现缺陷或测试失败，把问题发回对应开发者，修复后复测。最后给我分支、测试结果和仍需我决定的问题。本轮只做本地开发与验证。
```

只想开一个工作树，让 Codex 查完 README 后由你自己查看结果，可以直接在 Orca 管理的 Git 工作树终端运行这一条。[CLI 工作树命令](https://orca.dev/docs/cli/reference)

```bash
orca worktree create --name readme-review --agent codex --prompt "检查 README 与当前代码是否一致，列出需要修改的地方。"
```

## 3. 主智能体怎样派发和验收

| 对象 | 在登录案例中的作用 |
| --- | --- |
| Run | 整次登录重构共用的任务空间和协调者收件箱。主智能体负责决定下一步派谁。 |
| Task | 一项可验收的工作，例如“完成用户表迁移”。记录要求、依赖和状态。 |
| Dispatch | 某个 worker 执行该任务的一次尝试。重试会产生新的 Dispatch ID。 |
| Message | worker 回报、提问以及协调者答复的载体。 |
| Decision gate | 需要记录决定后才能继续的关卡，例如“是否采用有兼容性影响的迁移方案”。 |

### 创建任务并派发

在同一个 Orca 协调者会话中创建 Run 和开发任务，从第二条命令的输出复制 Task ID。[官方编排流程（v1.4.304）](https://github.com/stablyai/orca/blob/v1.4.304/docs/site/content/docs/cli/orchestration.mdx#preferred-supervised-loop)

```bash
orca orchestration run-create --environment local --objective "重构登录流程并完成独立评审"
orca orchestration task-create --environment local --task-title "用户表迁移" --spec "实现登录所需的用户表迁移，验证兼容性，回报分支和测试结果。"
```

将下面的 `task_...` 替换为上一步返回的 ID。第一条为开发任务启动 Codex，第二条创建依赖开发结果的评审任务。`new-child` 创建独立的 Git 工作树；若要直接检查同一工作区的未提交改动，可选择对应的已有工作树。[官方 CLI 命令参考](https://orca.dev/docs/cli/reference)

```bash
dev_task='task_...'
orca orchestration worker-start --environment local --task "$dev_task" --worktree new-child --name auth-pr-1 --agent codex
orca orchestration task-create --environment local --task-title "迁移评审" --deps "[\"$dev_task\"]" --spec "在 auth-pr-1 的工作树中检查本次迁移改动并运行相关测试，报告实际结果。"
```

开发 worker 回报后，协调者先读结果，再用 `orca orchestration task-list --environment local --ready --brief` 找到就绪的评审任务。将下面的 `task_...` 换成**评审任务 ID**。示例用已配置的 Claude 直接检查开发工作树，适用于代码仍在该目录、开发 worker 已停止修改的情况。

```bash
review_task='task_...'
orca orchestration worker-start --environment local --task "$review_task" --worktree name:auth-pr-1 --agent claude
```

### 回报、提问与验收

- **协调者接收结果。** 派发后结束当前回合并保留会话。worker 回报、提问或停止时，Orca 会唤醒协调者。聊天里收到完整消息就直接处理。若通知提示运行 `check`，按提示读取整批消息。默认读取会将该批标为已处理，只想预览时加 `--peek`。[消息投递说明](https://orca.dev/docs/cli/orchestration#messaging-notes)
- **worker 报告结果。** 每次派发只发一次 `worker_done`，带上派发时收到的 `taskId`、`dispatchId` 和执行结果。测试跑完但发现缺陷，仍可回报 `succeeded`，正文要写失败用例和错误；环境故障导致无法完成测试时，回报 `failed`。**如果后一步要求测试全绿，协调者必须读测试报告再放行。** [worker 回报约定](https://orca.dev/docs/cli/orchestration#worker-contract)
- **worker 需要决定。** `orca orchestration ask` 默认登记问题后立即返回，由 Orca 唤醒 worker 接收答复；协调者用 `reply` 回复。如果某项任务必须等决定落定，用 `gate-create` 阻塞该任务，再用 `gate-resolve` 记录决定。[决策关卡](https://orca.dev/docs/cli/orchestration#decision-gates)

## 4. 按场景查命令

以下为命令模板。尖括号及其中的内容都要替换成 Orca 返回的实际值后再执行。需要某条命令的全部参数，在末尾加 `--help`。[官方编排命令](https://orca.dev/docs/cli/orchestration)

| 我想做什么 | 操作 |
| --- | --- |
| 给另一位智能体发消息 | `orca orchestration send --to <会话或终端句柄> --subject "评审范围" --body "请重点检查迁移兼容性。"`。普通单向消息无需创建 Run；给已派发的 worker 发消息可以用 `--to dispatch:<dispatchId>`。`orca terminal send` 用于向 shell、开发服务或 REPL 输入文本。 |
| 在 worker 的会话中回报 | `orca orchestration send --type worker_done --task-id <taskId> --dispatch-id <dispatchId> --outcome succeeded --subject "迁移评审完成" --body "已执行迁移测试，发现一项兼容性问题，详见报告。"` |
| 查任务、定位执行现场 | `orca orchestration task-list` 列出任务；`dispatch-show --task <taskId>` 查看当前派发；`worker-show --dispatch <dispatchId>` 查看状态；`worker-read --dispatch <dispatchId> --limit 50` 读取近期输出。后三条均使用 `orca orchestration` 前缀。 |
| 指定模型或复用会话 | 新启动的 worker 可按智能体支持情况使用 `--model`，`--effort` 需搭配模型。复用现有窗格使用 `--terminal <handle>`，模型沿用该会话的设置。 |
| 重试、保留或释放 worker | `worker-start --task <taskId> --retry-of <dispatchId> --agent codex` 默认复用失败的工作区。`worker-keep-open --dispatch <dispatchId>` 保留会话，`worker-release --dispatch <dispatchId>` 释放已结束任务占用的终端，之后仍可用 `worker-read` 查输出。这些子命令均使用 `orca orchestration` 前缀。 |

**把任务派给已打开的智能体。** 已有工作窗格时，可用 `worker-start --task <taskId> --terminal <handle>` 复用它。需要自己控制启动顺序时，先创建带智能体的工作树，用 `orca terminal wait --terminal <handle> --for tui-idle` 等待就绪，再用 `orca orchestration dispatch --task <taskId> --to <handle> --inject` 派发任务。worker 也可以再派 helper，设置项 **Nested worker depth** 控制嵌套深度，默认 4 层；停止父 worker 也会停止它的 helper。[底层派发方式](https://orca.dev/docs/cli/orchestration#low-level-dispatch-custom-topology)

**选择新工作树的默认主机。** 在 Orca 界面里新建工作树时，可以到 **Settings → General → Workspaces → Default host for new worktrees** 设置默认位置。可以跟随当前工作区，也可以选择本机、已配对的 Orca 服务器或 SSH 主机。第 3 节的 CLI 示例显式使用 `--environment local`，把开发和评审派到本机。[v1.4.304 发布说明](https://github.com/stablyai/orca/releases/tag/v1.4.304)

**跨主机派发。** 先用 `orca host list --json` 确认配对服务器，再用 `orca project setups --environment <服务器ID> --json` 找到由该服务器本机承载、状态为 `ready` 的 Git 仓库。新工作树用 `worker-start --on <服务器ID> --worktree new-top-level --repo id:<repoId>` 并指定任务与智能体。后续查询或发消息按 Dispatch ID 路由。完整步骤可运行 `orca skills get orchestration --reference placement-and-remote`。[跨主机 worker](https://orca.dev/docs/cli/orchestration#federated-workers-optional)

**异常恢复。** 终端断开或回报超时时，先用 `worker-show` 确认原 worker 是否还在运行，避免重复执行。收到 `release_pending` 或 `release_unknown` 时按返回的恢复提示处理。`orca orchestration reset --all` 会清除整个运行时的编排状态，也会影响其他协调者；单个任务出错时从 `dispatch-show` 和 `worker-read` 开始排查。[恢复与清理](https://orca.dev/docs/cli/orchestration#recovery)

## 5. 验收后创建 GitHub 草稿 PR（可选）

PR（Pull Request）是把一个分支的改动交给他人评审并申请合并。本地编排可以在你看完代码差异和测试报告后结束。若要把登录重构的两部分分别送审：

1. 在 **Settings → Integrations** 连接 GitHub，在对应工作树检查差异、提交并推送分支。
2. 打开 **Source Control → Create PR**，核对目标分支、标题和说明，选择草稿状态。说明中写明本次修改、实际测试结果，以及是否依赖另一份 PR。
3. 如果会话中间件依赖用户表迁移，先核对两份 PR 的目标分支和评审顺序，再决定何时合并。创建草稿后仍可继续修改和评审。[Orca 托管评审说明](https://orca.dev/docs/review/github#reviews)
