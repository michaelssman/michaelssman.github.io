# Java 与 Flutter 多 Agent 协作配置

Java 后端和 Flutter App 保留独立 Git 仓库。主 Agent 根据任务影响安排分工和审核。重新设计登录流程时，用户审核方案、原型和交付。修复重复发送验证码的问题时，团队直接修复、独立审测并报告结果。

## 1. 目录与角色

协作目录只保存团队配置和跨项目资料，不移动源码，也不合并两个 Git 仓库。启动后只与主 Agent 沟通，由它派工并汇总结果。

| 角色 | 实现方式 | 职责与产物 |
| --- | --- | --- |
| 项目负责人 | 主会话按 `AGENTS.md` 读取协作流程 | 选择审核节点、分工、记录批准范围、集成与交付 |
| 产品经理 | `product` | 问题依据、用户流程、范围与验收条件 |
| UI / 交互设计 | `designer` | 设计规范、可点击原型和页面状态 |
| Java 开发 | `backend` | `hhjava` 的接口、业务、鉴权与测试 |
| Flutter 开发 | `flutter` | 主 App、必要公共组件与交互验证 |
| 独立验收 | `reviewer` | 核对验收条件、实际变更和测试证据，涉及原型时核对相应版本 |

五种子角色按任务启动，最多同时运行三个。模型与推理等级继承主 Agent。

## 2. 准备与安装

### 2.1 创建协作目录

可下载本次配置的完整初始模板：[app-management.zip](Java与Flutter多Agent协作配置.assets/app-management.zip)。压缩包包含下列十一个文件：

```text
app-management/
├── AGENTS.md
├── AGENTS.workflow.md
├── README.md
├── .codex/
│   ├── config.toml
│   └── agents/
│       ├── product.toml
│       ├── designer.toml
│       ├── backend.toml
│       ├── flutter.toml
│       └── reviewer.toml
└── docs/
    ├── current-iteration.md
    └── acceptance-status.md
```

全新安装时，将压缩包解压到自己的 `Documents` 目录，与 `java_demo`、`flutter_workspace` 相邻。以下配置中的 `/Users/michael/Documents` 是本机示例，换电脑时替换为实际绝对路径；不要在 TOML 路径值中直接写 `$HOME`。

### 2.2 配置并发与项目范围

`app-management/.codex/config.toml`：

```toml
approval_policy = "on-request"
sandbox_mode = "workspace-write"

[sandbox_workspace_write]
writable_roots = [
  "/Users/michael/Documents/java_demo",
  "/Users/michael/Documents/flutter_workspace",
]

[agents]
enabled = true
max_concurrent_threads_per_session = 3
```

- 当前协作目录是主工作区；`writable_roots` 补充两个代码仓库的写入范围。
- 并发值 `3` 只计算子 Agent，不包括主 Agent。
- `workspace-write` 保留沙盒限制；需要超出权限的操作仍按当前客户端和管理策略处理。
- 自定义角色继承主会话权限。角色中的“只读代码”“只改后端”是协作约定，不是独立安全沙盒；不要在角色 TOML 中设置 `sandbox_mode` 来冒充权限隔离。

配置依据：[官方 Subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents#custom-agents)、[沙盒与可写目录](https://learn.chatgpt.com/docs/sandboxing#configure-defaults)。

### 2.3 定义专业角色

每个角色使用一个 TOML 文件，必须有 `name`、`description`、`developer_instructions`。例如 `.codex/agents/product.toml`：

```toml
name = "product"
description = "小木记账产品经理：梳理现有产品逻辑，提出核心流程、迭代范围和验收条件。"
developer_instructions = """
你是产品经理，向主 Agent 汇报，不代替用户批准方案。
先阅读协作目录 AGENTS.md、docs/current-iteration.md，以及目标项目的适用规范和相关业务实现。
结合小木记账现有普通、礼金/借贷、基金账本及账号/备份能力分析任务；不要自动把所有模块纳入本轮。
区分源码已确认事实、用户反馈和待验证假设，不编造访谈、指标或市场结论。
每轮围绕一个核心流程，说明目标用户、问题依据、建议流程、范围、暂不包含的事项和验收条件。
按用户实际操作描述成功与失败路径；涉及真实账本数据时明确数据影响。
返回一份主 Agent 可以直接提交用户审核的简洁方案，附必要源码或文档依据。
只读业务仓库；不修改代码、共享迭代记录或 Git 状态，不启动子 Agent。
"""
```

修改角色时优先明确允许的工作范围、输入、产物与验证要求，避免只写一个职位名称。

在 `.codex/agents/designer.toml` 中指定本地原型目录为 `design/current/<功能名称>/`。例如登录页始终使用 `design/current/auth/`。同一功能只维护一份最新稿，具体更新步骤见[准备设计稿与原型](#26)。

### 2.4 设置总控规则和状态记录

主 Agent 从 `AGENTS.md` 开始。迭代派工、开发、审核或交接时，再读 `AGENTS.workflow.md` 和 `docs/current-iteration.md`。一般问答和配置检查只读相关资料。

1. **派工**　核对现有行为和已批准范围，按实际影响选择审核节点。明确目标、工作目录、允许修改的范围、验收条件和必要依赖。客户端无法按名称选择角色时，把职责、权限边界和必要上下文交给执行者。
2. **并行开发**　跨仓先读目标项目适用的 `AGENTS.md`。提前约定接口字段、鉴权和错误示例。同一文件或 Figma 节点只分配给一个写入者，需要隔离时单独分配工作树。
3. **独立验收**　指定 DeepSeek 审测时，按[审查与测试流程](智能体开发新需求.md)提供脱敏的固定版本和验收条件。版本、范围和条件一致且证据充分时，直接采用已经完成的独立审测。缺项补验，代码变化后复验受影响部分。开发者自查不能替代独立验收。
4. **交付**　主 Agent 按授权统一处理 Git 操作。子 Agent 汇报可复用的技术要点，主 Agent 查重后统一整理有长期价值的知识。各项目的接口和业务规则留在对应项目文档。

`docs/current-iteration.md` 保存当前目标、阶段、批准范围、产物版本、任务表和交接信息，只有主 Agent 更新；实际验收范围及未验证项统一维护于 `docs/acceptance-status.md`。切换迭代前先合并仍有效的规则、批准范围和未完成项，再更新当前记录，不保留旧迭代或另建提案、规范生成与归档工作流。

规则加载依据：[官方 AGENTS.md 文档](https://learn.chatgpt.com/docs/agent-configuration/agents-md)。

### 2.5 信任项目并启动

Codex 只加载受信任项目的 `.codex/` 配置。在本机终端执行：

```sh
codex -C "/Users/michael/Documents/app-management"
```

首次启动若提示目录信任，阅读配置后选择信任。已安装的本机配置只为这个协作目录增加了信任项；复现时也可以在 `~/.codex/config.toml` 中添加以下独立表，若已存在则修改现有项，不能重复添加：

```toml
[projects."/Users/michael/Documents/app-management"]
trust_level = "trusted"
```

进入会话后用 `/status` 检查工作目录与权限，用 `/subagents` 查看实际启动的子任务。

官方依据：[配置加载与信任](https://learn.chatgpt.com/docs/config-file/config-basic)、[CLI 命令](https://learn.chatgpt.com/docs/developer-commands)。

### 2.6 准备设计稿与原型

需要重新决定视觉或交互时才制作原型。若业务流程也要改变，先确认产品方案。仅按明确要求调整局部颜色、间距等样式时，直接实现并验证效果。

1. `designer` 优先使用 Figma，按 [Figma 接入与只读检查](../MCP.md#figma)确认目标画布的编辑权限，复用已有组件和布局。无法编辑时说明原因，用虚构数据制作无需构建的 HTML/CSS/JS 本地原型，不自行购买套餐。
2. 制作本地稿前先查 `design/current/README.md`。已有功能在原目录更新，新功能才建目录。首次使用时由主 Agent 建立索引，记录功能、入口和审核状态。
3. 更新时同步原型代码、截图、说明和索引。核实引用后，彻底删除已被替代的旧稿、旧逻辑和不再使用的资源，保留其他功能仍在使用的文件。
4. 主 Agent 记录原型入口、版本和批准范围。用户批准相应版本后，`flutter` 按现有组件和架构实现，同步回归测试并清理被替代的代码和说明。仅切换设计工具时沿用已有批准。

## 3. 日常使用与审核

### 按任务选择审核节点

| 任务 | 开发前由用户审核 | 独立审测 | 完成后 |
| --- | --- | --- | --- |
| 新增带界面的业务功能、重做登录注册流程 | 产品方案 → 交互原型 | 必须 | 用户验收 |
| 重做视觉或交互，业务流程和规则不变 | 交互原型 | 必须 | 用户验收 |
| 新增或调整后端业务规则，无界面变化 | 产品方案 | 必须 | 用户验收 |
| 按指定值调整按钮颜色或间距，不改变交互 | 无需新增审核 | 必须 | 报告结果 |
| 修复 Bug、重构或优化性能，保持既定业务规则和交互 | 无需新增审核 | 必须 | 报告结果 |
| 普通文档整理 | 无需新增审核 | 按需核对内容和链接 | 报告结果 |

已有批准覆盖本次范围和版本时直接沿用。若需超出授权范围，或实质改变已批准的业务规则、视觉或交互，只回到受影响的节点。常规开发、测试、返修和文档同步由团队自行推进。持续失败且需要取舍时，主 Agent 汇总证据和待决问题。

用户验收时查看可运行成果、测试证据和剩余限制。**发布需要单独授权**，明确目标环境和范围。线上数据库变更、真实短信及付费操作也需明确授权。

### 给主 Agent 的提示词

**探索新流程**

```text
重新设计普通账本的新增记账流程。请 product 检查现有实现，提出问题依据、建议流程、范围和验收条件。
先停在产品审核节点。方案通过后给我可点击原型，原型通过后再开发、联调和独立验收。
```

**修复已知问题**

```text
修复登录页连续点击发送验证码导致重复请求的问题，保持现有验证规则和交互。
用模拟服务验证连续点击只发一次请求、失败后可以重试。安排独立审测，修复并复验后报告结果。
```

### 中断后继续

重新从协作目录启动，发送：

```text
读取 AGENTS.workflow.md 和 docs/current-iteration.md，并核对本轮涉及代码仓库的实际状态。
核对适用的审核节点、已批准的范围和版本、未验证项，从上次完成处继续。
只在需要新决策或授权时暂停，不根据聊天标题推断审核结果。
```

配置文件定义角色，迭代文件保存工作状态；它们不让 Agent 在会话关闭后持续工作。

## 4. 检查与排障

启动后可先发送这条轻量检查：

```text
只做团队配置检查，不修改两个业务仓库。
确认当前工作目录、两个项目路径和可用的五个自定义角色。
调用 product，只让它汇报当前职责与产品审核节点，不开展产品调研。
等待结果后汇总，停止在检查完成处。
```

| 现象 | 检查方法 |
| --- | --- |
| 没有五个角色 | 确认从 app-management 启动；检查项目是否受信任、角色 TOML 三个必填字段，修改后新开会话 |
| Java / Flutter 无法写入 | 用 `/status` 检查权限，核对 `writable_roots` 和实际路径；管理策略可能继续限制权限 |
| Agent 忽略项目规范 | 主 Agent 在派工时明确提供目标仓库规范路径，并要求先读取 |
| 多个 Agent 同时改同一文件 | 主 Agent 重新分配写入范围，保留已有变更；共享迭代文件保持主 Agent 单写 |
| 每次恢复都丢失阶段 | 检查主 Agent 是否更新了 current-iteration 的审核依据、产物版本和下一步 |

## 5. 模板与验证范围

模板中，`current-iteration.md` 的审核节点初始为“待判定”，发布初始为“未授权”。无须审核的节点记为“不适用”，复用已有批准时记为“沿用”并注明依据和版本。日常任务交回结果后记为“已报告”。只有用户明确同意才能记录批准，不能据此推断发布授权。

`acceptance-status.md` 记录实际验证范围。缺少独立审查或运行证据时，列明未验证项，不能判为通过。

相关基础概念参见 [Subagents 子智能体](Subagents.md)。
