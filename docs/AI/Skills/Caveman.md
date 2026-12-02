# Caveman：精简 Agent 回复

Caveman 用技能约束聊天表达：先给答案、减少套话，同时保留技术事实、否定条件和必要步骤。[官方项目](https://github.com/JuliusBrussee/caveman)

以下使用 **Codex 技能版**，按需启用。完整版另外提供本地代理、工具输出压缩和模型路由，属于不同的安装范围。

## 1. 安装

在已安装 Node.js 和 npm 的终端中执行：

```bash
npx skills add JuliusBrussee/caveman -a codex -g \
  --skill caveman ultracave megacave
```

- `-a codex`：安装给 Codex。
- `-g`：用户级安装，供不同项目使用。
- `--skill`：只选择这三个回复风格技能。

上面的命令安装默认分支上的版本。需要固定版本时，也可以在 Codex 中让内置安装技能完成：

```text
$skill-installer 安装 JuliusBrussee/caveman 的 v4.1.0 版本，
选择 skills/caveman、skills/ultracave、skills/megacave，使用默认技能目录。
```

## 2. 使用

下面的指令输入在 **Codex 对话框**中，不是在 Shell 中执行：

| 指令 | 作用 |
| --- | --- |
| `$caveman` | 标准模式，精简表达，适合日常使用 |
| `$ultracave` | 更强压缩，更多短句和片段 |
| `$megacave` | 使用文言文，技术标识保留原文 |
| `$caveman status` | 查看当前会话模式，不切换模式 |
| `stop caveman` | 关闭 Caveman，恢复正常表达 |

可以与任务一起发送，例如：

```text
$caveman
用简体中文解释这段错误。给出原因、修复步骤和验证方法。
```

模式持续到当前会话中明确关闭。纯技能版没有安装自动启动钩子，新会话按需再次调用；状态显示 `not tracked by this host` 时，表示宿主没有通过钩子跟踪状态。[标准模式规则](https://github.com/JuliusBrussee/caveman/blob/v4.1.0/skills/caveman/SKILL.md)

## 3. 使用边界

- Caveman 管理回复措辞，Ponytail 管理实现范围、复用和工程取舍；需要时可分别启用。
