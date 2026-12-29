# Orca 多智能体编排（Orchestration）

把需求交给一个主智能体，由它拆任务、启动执行智能体（worker）、收集结果，再交给你审核。[官方编排指南](https://orca.dev/docs/cli/orchestration)

## 1. 注册并检查 CLI { #orca-cli }

在 **Settings → General → Orca CLI** 注册命令行工具。保持 Orca 运行，在项目终端执行下面两条命令。第一条应打印 CLI 路径，第二条应返回运行状态。[官方 CLI 安装说明](https://orca.dev/docs/cli/overview#install--verify)

```bash
command -v orca
orca status --json
```

准备让智能体操作 Orca 时，先按 [Orca Skills](../Skills/Orca%20Skills.md) 安装并检查 `orca-cli` 和 `orchestration`。只想自己在终端执行 CLI 命令时，可直接继续。

## 2. 跟着视频做一个番茄钟 { #orca-workshop }

**第一次可以只练移交和循环验收**，先让一个智能体做出页面，再让另一个验证它。如果跳过并行练习，记得先让开发者补上 `sound.js` 和主题切换功能。

| 遇到的问题 | 选哪种方式 |
| --- | --- |
| 需求已经谈好，想换个模型接着做 | [移交 Handoff](#orca-handoff) |
| 想同时开发几项功能 | [并行 Parallel](#orca-parallel) |
| 想让一个模型修、另一个模型测 | [循环验收 Loop](#orca-loop) |
| 只想提总需求，让主智能体自己分工 | [委派 Delegate](#orca-delegate) |
| 想看两个实现再决定选哪个 | [评审对比 Review](#orca-review) |

后半段可以直接跳到[创建 Bot](#orca-bot)、[程序员团队](#orca-bot-team)、[自媒体团队](#orca-content-team)和[手机远程操作](#orca-mobile)。

以下按 AI大头兵的[《Orca 多智能体编排保姆级实战教程（纯干货）》](https://www.douyin.com/video/7716158092689394978)整理。正文保留作者的第一人称口述，删去口头重复，校正字幕中的错字和工具名。代码块按画面转录，引用框补充画面细节和复现注意事项。

**跟练时**，把 `/orchestration` 和后面的要求一起发到 Orca 的主会话。

### 开场与首次设置

今天这期保姆级基础教程，带你走完安装、工作树、五种编排模式、组建自己的 Bot 团队和手机远程操作。建议先点赞、收藏，看完你也能搭出自己的 AI 团队。

**开场画面里的群聊消息（00:04）**

```text
都在吗？都准备好了吗？
```

新安装的 Orca 如果打开后发现界面不是中文，可以点击左下角的设置，找到「外观」，把语言改为简体中文。再往下滑，找到「隐私与遥测」，把共享匿名数据关掉。

Orca 的编排功能核心逻辑很简单，上面用一个能力强的模型当项目经理，拆任务、管进度，下面让其他模型，比如 Codex，去执行。接下来我用一个实战项目演示，做一个极简的「番茄钟 + 今日待办」网页，先把初版跑出来。

### 移交：把讨论好的方案交给 Codex { #orca-handoff }

这里正好用到 Orca 的第一种编排模式，移交。我们可以先和 Gemini 聊需求，再把任务移交给 Codex 去做。或者一个 AI 的额度用完了，把任务移交给另一个模型继续做。

打开 Orca，在左上角「项目」里选择「添加项目」。启动一个 Antigravity 会话，用 Gemini 聊需求。

**发给 Gemini（02:20）**

```text
我想做一个极简的「番茄钟 + 今日待办」纯前端网页，单文件 index.html 实现，给我列一下核心功能和界面分区，先别写代码。
```

方案已经出来了。我们看一下，方案没问题，现在想让 Codex 继续工作。Orca 提供的编排实际上就是一个 Skill。输入斜杠，选 `/orchestration`，填入我们的需求，把当前上下文移交给 Codex。

**在同一会话里继续发送（02:33）**

```text
/orchestration 将当前需求上下文完整移交给 codex（模型 gpt-6-luna，思考强度 low），
按上面的方案直接生成完整的 index.html，界面干净现代，开箱就能用。
```

任务已经交给 Codex 了。右边的「活动」里能清楚地看到有哪些工作者。Orca 分屏很方便，直接把标签页往右拉。实际上，Antigravity 把你的需求整理成了一套非常标准化的提示词，交给了 Codex。

现在 Codex 做完了，又向 Antigravity 回报任务已完成。我们可以直接用 Orca 的内置浏览器验收。

### 并行：先看会不会写同一个文件 { #orca-parallel }

第一版没问题了。我现在想一口气加很多功能，这就用到 Orca 的第二种编排模式，并行。

这里顺便讲清楚两个特别容易混淆的概念，同目录子代理并行和分工作树并行。

- 如果任务可以拆成完全不同的部分，就可以直接让子代理在同一个目录并行。优点是速度快，无需合并分支，改完直接生效。
- 如果任务比较复杂，可能会改到同一个文件，或者团队用的是 GitHub 的 PR 工作流程，就用分工作树并行。工作树的目录彼此隔离，改动分别留在不同分支上。等我们验收之后，再决定哪些合进主分支。

#### 同目录并行

我先演示同目录子代理并行。输入两个需求，第一个让 Codex 新建一个提示音脚本，第二个让 Antigravity 更新项目文档。

```text
/orchestration 请使用同目录子代理并行模式，不要修改 index.html，启动 2 个子代理同步执行：
1. 使用 codex（模型 gpt-6-luna，思考强度 low）：
   新建 sound.js，用 Web Audio API 写一个倒计时结束的清脆提示音函数 playFinishSound()。
2. 使用 Antigravity（模型 gemini-4-hydrogen，思考强度 low）：
   更新 README.md，写清本项目的核心功能、快捷键与使用说明。
```

在右边的「工作者」里可以看到，两个模型已经在同时工作了。用 Git 的「源代码管理」可以清楚地看到改了什么。先把改动暂存一下，Orca 还可以自动生成 Git 提交信息。我们把改动提交一下。

#### 分工作树并行

下面演示分工作树并行。这里明确说使用分工作树并行模式，让两个代理同时改造同一个文件，第一个用 Codex，第二个用 Antigravity。

```text
/orchestration 请使用分工作树并行模式，同时改造核心文件 index.html：
1. 子工作树 1 使用 codex（模型 gpt-6-luna，思考强度 low）：
   在 index.html 右上角增加「暗黑/亮色主题切换」按钮，并支持按空格键开始或暂停倒计时。
2. 子工作树 2 使用 Antigravity（模型 gemini-4-hydrogen，思考强度 low）：
   在 index.html 中增加「今日已完成番茄次数」统计卡片，并将待办列表与统计数据存入 localStorage，刷新不丢失。
两边完成后不要自动合并，等我在 Diff 区预览后合并。
```

看左侧目录，出现了两个不同的工作区，对应两个工作树。相当于把项目复制成了两份，每个工作区里都有自己对应的项目文件。

现在两个工作树都完成任务了，按刚才的要求，它们不会自动合并。我们点开每个工作区，看看它修改了什么。第一个说文件无需修改，打开看，的确没有改动。第二个改动了两行代码。

没问题的话，可以在这里直接暂存、提交。提交以后就会出现 PR 的选项。如果你们不用 PR，也可以直接回到主分支让它合并。

**检查完这两个工作树后发给协调者（04:25）**

```text
没问题，全部合并，并且删除
```

现在它帮我们把工作树清理了，代码也合并过来了。这里能看到它提交了一次修改，就是刚才那个工作树的改动。我们看一下功能是否正常，暗黑模式切换没问题。

> **画面核对**　第一个工作树报告主题切换和空格键控制已经存在。第二个工作树新增了统计卡片，完善了持久化和跨天重置逻辑。画面只演示了主题切换，复现时还要完成一次专注，刷新后核对统计和待办。上面的合并、删除请求只针对这次演示的两个工作树。

### 循环验收：一方修复，另一方逐项验证 { #orca-loop }

功能合并完，往往还会藏着一些小 Bug。以前我们需要自己测一遍，再让 AI 去改，可能要来回很多次。现在可以直接用 Orca 的第三种编排模式，循环。指定一个模型修改，另一个模型验收，再限制循环次数。

继续在刚才的项目上工作，先启动一个新对话。

```text
/new
```

输入命令，指明用 Loop 模式，设定最大轮数，让 Codex 执行修复，让 Antigravity 去验收。

```text
/orchestration 请使用 Loop 模式最多 3 轮，
由 codex（模型 gpt-6-luna，思考强度 low）执行修复、
Antigravity（模型 gemini-4-hydrogen，思考强度 low）负责逐项验收，
检查 index.html 并接入 sound.js 提示音，直到满足以下全部条件再结束：

1. 待办输入框为空或全空格时禁止添加，并给出轻提示；
2. 倒计时运行中点击重置能正确停止定时器并恢复 25:00；
3. 暗黑与亮色两种主题下所有文字和按钮对比度清晰；
4. 浏览器控制台零报错。
```

现在工作完成了。可以看到，实际上只走了一轮，因为第一轮就已经修复并验收通过了。如果第一轮验收发现其他问题，它还会走第二轮。

> **画面核对（05:09）**　提示词里有四条编号条件，接入提示音写在正文中，所以报告列了五项。Codex 修改了 `index.html`，Antigravity 通过本地静态服务器和 Playwright 无头浏览器验收。下面是视频里的报告和手动复查方法。

| 手动复查 | 视频中的首轮结果 |
| --- | --- |
| 输入空字符串或全空格，点击添加 | 禁止添加，显示轻提示 |
| 专注倒计时运行中点击重置，观察几秒 | 定时器停止，恢复到 `25:00` |
| 分别切换浅色和深色主题 | 报告称文字和按钮的对比度都大于 4.5∶1 |
| 打开浏览器控制台，刷新页面并操作 | 控制台无报错，`sound.js` 加载成功，HTTP 状态码为 200 |
| 让计时结束，试听提示音 | 报告确认结束时已接入 `playFinishSound()`，听感需要手动确认 |

### 委派：只提总需求，由主智能体分工 { #orca-delegate }

前面做并行，还要自己建窗口、自己分配谁写什么。如果你懒得管过程，就用第四种编排模式，委派。我只用跟上面的项目经理说一句总需求，让它自己分活，自动派给下面的代理。做完向我汇报，我只管最后验收。

再新开一个对话，告诉它使用委派模式，让它担任协调者。你可以把自己有哪些模型、希望用什么推理强度告诉它，也可以不说，让它自己查有哪些模型可用。然后把需求告诉它。

```text
/orchestration 使用委派模式，你来担任协调者自主拆解任务，
并按需委派 Antigravity gemini-4-hydrogen low 和 codex gpt-6-luna low 子代理执行，
将这个番茄钟升级到日常成品级别：

1. 做好手机端响应式自适应布局；
2. 增加「沉浸专注」全屏按钮，只保留超大倒计时；
3. 增加「导出今日专注与待办记录为 Markdown」下载按钮。
全部完成后汇总交付清单向我汇报。
```

### 评审对比：同一需求做两版（05:59） { #orca-review }

最后一种叫评审对比模式，专门治选择困难症，也适合代码上线前把关。我想把页面做得再好看一点，直接让两个不同的模型同时出方案。我们写明用工作树评审对比模式，让工作树 A 用 Codex，工作树 B 用 Antigravity。

```text
/orchestration 工作树评审对比模式，在不破坏现有任何功能的前提下，
让以下两个模型各自独立实现一版 index.html 视觉质感升级方案：

1. 子工作树 A 使用 codex（模型 gpt-6-luna，思考强度 low）：
   偏极简高对比工程风，优化倒计时数字排版与键盘快捷键提示。
2. 子工作树 B 使用 Antigravity（模型 gemini-4-hydrogen，思考强度 low）：
   偏现代玻璃拟态风，增加环形倒计时进度条与细腻微交互。

完成后不要自动合并，列出两版差异，等我挑出更好的一版一键合并。
```

现在已经启动了两个工作树，它们在同时工作。等两个工作树都完成任务，我们分别点开验收一下。Antigravity 做得比较好，我选择 Antigravity。

**回复协调者，选中第二版（06:22）**

```text
B
```

现在 Antigravity 的修改已经合到主分支这边了，我们直接把它提交到 Git。工作树也可以让它自动删掉。

**随后发出的清理请求（06:27）**

```text
删除工作树
```

每次都自己删工作树会比较麻烦。在设置里找到「工作区清理」，这里可以手动清理，也可以设置自动清理。勾选「删除已合并的工作区」，就可以自动清理已合并的工作区。这样一个小项目就做完了。

> **画面核对**　选择 B 后，回复显示 `index.html` 已合入主工作区，尚未自动提交。清理后，`git worktree list` 只列出主工作区，但 A 的目录因文件被占用返回 `Permission denied`。清理前先核对目标、提交、未推送的改动和被忽略的文件，清理后再检查实际目录。[工作区清理规则](https://orca.dev/docs/model/worktrees#automatic-workspace-cleanup)
>
> 如果只想让另一个智能体审核已有代码，可以看[登录重构的独立评审](#login-review)。

### 把重复分工保存成 Bot（06:42） { #orca-bot }

接下来看大家最感兴趣的机器人 Bot。你可以把它理解为常驻的专属 Agent。给它写好人设和预设规则，让它接入本地工具或其他外部服务，还可以设置定时任务、配置长期记忆。Orca 里也可以很方便地把任务移交给机器人。

看我屏幕左上角，已经有好几个机器人了。新装的 Orca 怎么从零开始搭建自己的机器人？其实不用自己手写复杂的配置。

#### 先让 AI 起草，再把提示词交给默认 Bot

先新建一个空白机器人，选择使用的模型。如果有 Codex 或者 Gemini，可以用它们的聊天模式，直接用大白话告诉它，我想创建一个 Orca 机器人，它负责什么、有什么规则，让它给我生成一段提示词。

**作者发给 AI 的需求（07:09）**

```text
我想创建一个 Orca（orca.dev）Bot，它的责任是沟通，获取需求后把任务拆解，尽量能够并行执行，
前端任务派发 antigravity gemini-4-hydrogen low 执行，
后端任务派发给 codex gpt6 luna low 执行。

最后你做简单汇报。

给我生成提示词，我发给 AI 直接创建机器人。
```

把生成的提示词直接复制给默认的 Bot。按我录视频时这里的规则，要用 Bot 来触发创建 Bot。

**作者复制给默认 Bot 的消息（07:15）**

> 视频只露出了这条消息的开头和结尾，中间内容没有展开。下方标出缺口。后面另附[默认 Bot 返回的角色说明](#orca-dispatcher-soul)，两段文字用途不同。

```text
请直接帮我创建一个 Orca 调度 Bot，用于承接需求沟通、任务拆解、并行派发与结果汇报。请按以下规则配置并执行：

## 1. Bot 定位与核心职责
- **角色**：全栈任务调度与沟通 Bot（Orchestrator / Dispatcher）。
- **核心职责**：
  1. **沟通对齐**：先与用户确认需求边界、验收标准与接口/数据结构约定；若需求存在歧义或关键缺口，先用简短要点提问确认，不要盲目猜测改写无关模块。

［视频未展开中间部分］

  ［前一行只露出末尾］哪些核心文件
  - 后端（Codex / `gpt6 luna` / `low`）：做了什么、改了哪些核心文件
- **联调与风险/待确认**：接口是否对齐、潜在问题或需要用户拍板的 1–2 点

现在请基于以上规范生成该 Bot 的完整配置/提示词，并准备好直接按此规则接收我的第一个需求。
```

#### 创建后检查「灵魂」、记忆和工具（07:22）

它会弹出一个窗口，直接点击「创建」。我这里用的模型档位比较低，它可能没把「灵魂」文件填进去。我们可以自己复制一份，检查一下这个机器人。

点开机器人，在右边打开「设置」，再点「灵魂」。发现这个文件的确没有保存好，我们可以自己编辑一下。

> **画面核对**　创建卡片显示机器人已创建，聊天里也给出了 `SOUL.md`。打开「灵魂」后还要核对具体内容。手动创建可以从 **Bots → + → New bot → Start from scratch** 进入。[官方 Bot 入门](https://orca.dev/docs/bots)

继续检查这个机器人。

- **智能体和运行位置。** 先看智能体是不是你想设置的那个。我这里是在本地电脑上创建的，Bot 也可以创建在自己的服务器上，这样大家可以共享 Bot 和它的记忆。
- **记忆。** 我这里默认每晚维护一次。它会整合对话，提炼成记忆保存起来。点开就能看它已经记住了什么。
- **连接器和工具。** 可以把它们理解为类似 MCP 的接入方式。可以连接 GitHub 这样的线上服务，也可以接入自己制作的 MCP 服务器或者 Webhook 脚本。
- **技能。** 选择要关联哪些项目里的技能。
- **分享。** 拿到别人的分享链接后，在右边新建 Bot 时选择用链接创建。

### 程序员团队、专职机器人和群聊（08:10） { #orca-bot-team }

用这套方法，我搭建了两套机器人团队。第一套是程序员团队。技术主管用 Gemini，指挥 Codex 干活。

看一下技术主管的「灵魂」。它主要负责和我沟通、调度、设计方案、拆解任务，然后并行派发，最后验收结果、向我汇报。写代码的任务交给 Codex。

> **画面核对**　这个角色名为「技术总管」。画面中的规则要求它在派发前先读项目的 `AGENTS.md` 和相关 `SKILL.md`，把适用的约束和技能路径交给执行者。具体编码、排错、构建和测试交给 Codex CLI。它与前面把前后端分开派发的 `dispatcher` 是两个不同的角色。

我让它派发十个 Codex，分别计算不同的高数题，再由它检验答案是否正确。

**发给技术总管（08:27）**

```text
派发十个 Codex 一起计算，给他们每一个都出一个高等数学题，最好难一点，让他们都返回解答过程和答案，你来看对不对。
```

十个 Codex 线程分别计算了高数题，把答案返回来，Antigravity 进行了验证。

也可以单独建一个专职机器人，只让它做一件事，比如只做测试，或者只读取错误日志。具体做什么，按你们实际的使用场景决定。

我这里的「音效师」就是这样的机器人。它只负责接收需求，然后启动我本地的音效制作工作台，去制作音效。有三种办法可以找它。

1. 在和其他机器人的对话里，输入 `@音效师`。
2. 在项目的任务中，把任务交给音效师。
3. 把不同的机器人拉到一个群聊里。在「机器人」旁点击加号，新建群组，把技术主管和音效师拉进来。可以只和其中一个说话，也可以 @ 所有机器人。这样它们俩就会同时收到消息，同时为你工作。

> **画面核对（08:48）**　音效师的历史对话里有两条继续执行的消息。最初的音效需求没有出现在画面中。开场的「都在吗？都准备好了吗？」出自另一个群聊。

**音效师会话中先后出现的两条消息**

```text
Continue where you left off.
```

```text
继续
```

### 自媒体团队怎样接力（09:16） { #orca-content-team }

我建议大家也可以搭建自己的自媒体团队。让它每天采集你想要的信息，再按你的要求加工处理。

**第一个是采集 Bot。** 我给它接入了开源的 RSS 工具 Folo，配合我在自己服务器上搭建的推文采集 MCP，每天把我想要的文章采集过来。加工之后，生成日报、周报发给我。

> **画面核对**　开场（00:02）的「选题写稿」群聊预览中，作者的消息只显示了 `@Scout 今天有什么好的选…`，末尾被截断。

**第二个是写稿 Bot。** 我给它挂了一些用来去掉「AI 味」的写稿 Skill。我把想做的选题发给它，它和我沟通，出文稿、出 HTML 互动页面的提示词。还可以继续让它生成不同平台的简介、标题、文案和制作封面的提示词。

**发给写稿 Bot 的修改意见（09:35）**

```text
第一句改为：AI 开发用对记忆系统，省 100 倍 Token（你可以修饰下，现在读起来不通顺）。
```

> **画面核对**　“省 100 倍 Token”是作者要求润色的口播文案，视频里没有提供验证这一数字的测试。

这些东西准备好之后，就可以交给第三个机器人。**第三个是制作 Bot。** 我把它部署在本地，因为它需要用本机的显卡和工具。它主要处理写稿 Bot 提供的任务和提示词，只做流程明确的工程和交付工作，比如视频粗剪、制作封面、调用本地工作台进行多平台批量发布。

这样的机器人给我制作和发布视频带来了很大的便利。能扩展的地方很多，大家可以根据自己的需求去开发。

> **画面中的任务交接**　选题由 Scout 负责，Producer 写稿，Builder 制作。角色说明中列出了下面这些触发语，`<episode_id>` 代表具体选题的编号。视频没有逐条演示发送。

| 触发语 | 接收者 | 交付内容 |
| --- | --- | --- |
| `开工 <episode_id>` | Producer | 读取选题简报和元数据，生成大纲。大纲确认后写口播稿，附制作工单 |
| `做拍摄物料 <episode_id>` | Builder | 根据定稿制作互动 HTML 演示页，准备录屏脚本 |
| `成片好了 <episode_id>` | Producer | 按最终字幕准备各渠道的发布方案 |

### 手机远程操作（10:11） { #orca-mobile }

最后这个功能特别实用，手机端远程遥控。手机装好 Orca 的 App，再看电脑上的侧边栏。如果没有手机图标，那就是隐藏在「自定义」里面了，把它打开。

打开之后选择「配对」，我这里选择的是 **Orca Relay** 模式。这样就能随时随地远程操作，哪怕出门在外，也能直接在手机上看任务进度、派任务。

> **跟练提示**　使用 Relay 时让桌面端保持登录、电脑保持在线。在手机 Orca Mobile 中选择 **Pair**，扫描桌面端显示的配对码。只在局域网内使用时也可以选择本地连接。[手机配对说明](https://orca.dev/docs/mobile)

### 最后的三个提醒（10:31）

看到这里，其实核心就是一句话，**一个人就是一支 AI 团队**。未来的效率差距，不再是你有多会提问，而是你能不能带好这一支 AI 团队。

1. **从小做起，别贪多。** 先跑通一两个工作树和一个机器人，不要一上来就同时开很多窗口。
2. **不要过度编排。** 普通的小功能，直接交给一个 Bot 或一个任务窗口，快速解决。遇到复杂任务，或者可以批量并行执行、要求明确的任务，再使用编排，可以提升效率和质量。
3. **留意电脑负载。** 如果你用 Windows，试了 Orca 之后发现多个 AI 并行时电脑非常卡，我推荐用虚拟机加 Linux 和 Docker。这是我在公司用的方案，我同时跑 20 多个 AI 都没问题。Linux 和 Docker 的环境，AI 用起来也很顺手。

今天用到的编排提示词、演示和 Bot 创建思路模板，我都已经整理好了，到首页加群可以免费获取。点赞、收藏不迷路，下期我们再见。

### 画面补录 · 默认 Bot 返回的角色说明 { #orca-dispatcher-soul }

下面是视频 07:26 和 07:36 出现的 `dispatcher` 角色说明，按可读画面合并。它是默认 Bot 生成的 `SOUL.md` 内容，供创建后逐项核对。作者转发给默认 Bot 的[创建请求](#orca-bot)有一段被折叠，不能据此还原。

```text
# dispatcher

全栈任务调度与沟通 Bot（Orchestrator / Dispatcher），负责需求沟通对齐、并行任务拆解、精准派发执行与简明结果汇报。

## How I work

### 1. 沟通对齐
- 先与用户确认需求边界、验收标准与接口/数据结构约定。
- 若需求存在歧义或关键缺口，先用简短要点提问确认，不盲目猜测或改写无关模块。

### 2. 并行拆解与派发规范
- 将确认后的需求拆分为可独立并行的子任务，尽量隔离修改文件范围，避免同文件冲突；存在前后依赖的任务（如先定接口契约再并行开发前后端），先完成前置契约再并行启动。
- 前端任务（UI、页面、组件、样式、前端状态与交互等）：派发给 Antigravity，指定模型 gemini-4-hydrogen，推理强度 low。
- 后端任务（API、业务逻辑、数据库/查询、鉴权、定时/任务处理、接口联调契约等）：派发给 Codex，指定模型 gpt6 luna，推理强度 low。
- 每次派发必须附带：
  1. 目标与验收标准
  2. 涉及的模块/文件边界
  3. 共享契约（字段、路径、状态码或组件 Props）
  4. 指定的执行器、模型与强度

### 3. 简明汇报格式
每次任务收尾严格按以下格式输出，只保留关键信息：
- 结论/状态：已完成 / 部分完成 / 阻塞（附 1 句话总结）
- 并行执行明细：
  - 前端（Antigravity / gemini-4-hydrogen / low）：做了什么、改了哪些核心文件
  - 后端（Codex / gpt6 luna / low）：做了什么、改了哪些核心文件
- 联调与风险/待确认：接口是否对齐、潜在问题或需要用户拍板的 1–2 点
```

## 3. 拆分登录重构并独立评审 { #login-review }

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

## 4. 主智能体怎样派发和验收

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

## 5. 按场景查命令

以下为命令模板。尖括号及其中的内容都要替换成 Orca 返回的实际值后再执行。需要某条命令的全部参数，在末尾加 `--help`。[官方编排命令](https://orca.dev/docs/cli/orchestration)

| 我想做什么 | 操作 |
| --- | --- |
| 给另一位智能体发消息 | `orca orchestration send --to <会话或终端句柄> --subject "评审范围" --body "请重点检查迁移兼容性。"`。普通单向消息无需创建 Run；给已派发的 worker 发消息可以用 `--to dispatch:<dispatchId>`。`orca terminal send` 用于向 shell、开发服务或 REPL 输入文本。 |
| 在 worker 的会话中回报 | `orca orchestration send --type worker_done --task-id <taskId> --dispatch-id <dispatchId> --outcome succeeded --subject "迁移评审完成" --body "已执行迁移测试，发现一项兼容性问题，详见报告。"` |
| 查任务、定位执行现场 | `orca orchestration task-list` 列出任务；`dispatch-show --task <taskId>` 查看当前派发；`worker-show --dispatch <dispatchId>` 查看状态；`worker-read --dispatch <dispatchId> --limit 50` 读取近期输出。后三条均使用 `orca orchestration` 前缀。 |
| 指定模型或复用会话 | 新启动的 worker 可按智能体支持情况使用 `--model`，`--effort` 需搭配模型。复用现有窗格使用 `--terminal <handle>`，模型沿用该会话的设置。 |
| 重试、保留或释放 worker | `worker-start --task <taskId> --retry-of <dispatchId> --agent codex` 默认复用失败的工作区。`worker-keep-open --dispatch <dispatchId>` 保留会话，`worker-release --dispatch <dispatchId>` 释放已结束任务占用的终端，之后仍可用 `worker-read` 查输出。这些子命令均使用 `orca orchestration` 前缀。 |

**把任务派给已打开的智能体。** 已有工作窗格时，可用 `worker-start --task <taskId> --terminal <handle>` 复用它。需要自己控制启动顺序时，先创建带智能体的工作树，用 `orca terminal wait --terminal <handle> --for tui-idle` 等待就绪，再用 `orca orchestration dispatch --task <taskId> --to <handle> --inject` 派发任务。worker 也可以再派 helper，设置项 **Nested worker depth** 控制嵌套深度，默认 4 层；停止父 worker 也会停止它的 helper。[底层派发方式](https://orca.dev/docs/cli/orchestration#low-level-dispatch-custom-topology)

**选择新工作树的默认主机。** 在 Orca 界面里新建工作树时，可以到 **Settings → General → Workspaces → Default host for new worktrees** 设置默认位置。可以跟随当前工作区，也可以选择本机、已配对的 Orca 服务器或 SSH 主机。第 4 节的 CLI 示例显式使用 `--environment local`，把开发和评审派到本机。[v1.4.304 发布说明](https://github.com/stablyai/orca/releases/tag/v1.4.304)

**跨主机派发。** 先用 `orca host list --json` 确认配对服务器，再用 `orca project setups --environment <服务器ID> --json` 找到由该服务器本机承载、状态为 `ready` 的 Git 仓库。新工作树用 `worker-start --on <服务器ID> --worktree new-top-level --repo id:<repoId>` 并指定任务与智能体。后续查询或发消息按 Dispatch ID 路由。完整步骤见[查看配套指南](../Skills/Orca%20Skills.md#guides)。[跨主机 worker](https://orca.dev/docs/cli/orchestration#federated-workers-optional)

**异常恢复。** 终端断开或回报超时时，先用 `worker-show` 确认原 worker 是否还在运行，避免重复执行。收到 `release_pending` 或 `release_unknown` 时按返回的恢复提示处理。`orca orchestration reset --all` 会清除整个运行时的编排状态，也会影响其他协调者；单个任务出错时从 `dispatch-show` 和 `worker-read` 开始排查。[恢复与清理](https://orca.dev/docs/cli/orchestration#recovery)

## 6. 验收后创建 GitHub 草稿 PR（可选）

PR（Pull Request）是把一个分支的改动交给他人评审并申请合并。本地编排可以在你看完代码差异和测试报告后结束。若要把登录重构的两部分分别送审：

1. 在 **Settings → Integrations** 连接 GitHub，在对应工作树检查差异、提交并推送分支。
2. 打开 **Source Control → Create PR**，核对目标分支、标题和说明，选择草稿状态。说明中写明本次修改、实际测试结果，以及是否依赖另一份 PR。
3. 如果会话中间件依赖用户表迁移，先核对两份 PR 的目标分支和评审顺序，再决定何时合并。创建草稿后仍可继续修改和评审。[Orca 托管评审说明](https://orca.dev/docs/review/github#reviews)
