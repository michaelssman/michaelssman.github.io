# Git Hooks 与 iOS 包名校验

把开发分支合进 `release` 时，Git 可能自动接受测试包名，整个合并过程没有冲突。可以让 AI 智能体在提交前检查合并结果，再用 Git 的 `pre-push` 钩子检查实际准备推送的提交。这样从终端手动推送也会经过检查。

## 1. 确认目标分支的规则

以下命令适用于已提供 `LemonDZ/scripts/install_git_hooks.sh` 的 iOS 仓库。请在**该项目的仓库根目录**执行。其他项目复用时，先调整检查脚本中的分支、主应用 Target、工程路径和包名。

| 推送目标 | 主应用包名 | 对应环境 |
| --- | --- | --- |
| `release` | 正式包名，例如 `com.example.App` | 固定正式环境 |
| `develop`、`refactor261103` | 测试包名，例如 `com.example.AppTest` | 可以切换测试与正式环境 |

表中的包名仅作示例，实际值以 `verify_bundle_identifier.rb` 为准。同一个目标分支下，`Debug`、`Release` 和 `SimulatorDebug` 三套配置都应使用对应的包名。构建配置 `Release` 和 Git 分支 `release` 是两个不同的概念。

## 2. 安装一次

在有安装脚本的工作树中，先确认 Ruby 能加载 [xcodeproj](https://rubygems.org/gems/xcodeproj)，再检查 Git 是否已指定其他钩子目录。

```bash
ruby -rxcodeproj -e 'puts Xcodeproj::VERSION'
git config --show-origin --get-all core.hooksPath
git rev-parse --git-path hooks
```

如果第一条命令提示缺少依赖，在当前 Ruby 环境中执行 `gem install xcodeproj` 后复查。第二条命令没有输出通常表示使用默认目录。若已有自定义目录或其他 `pre-push`，安装脚本会停止并保留原配置。先与原钩子的维护者确认如何接入。

```bash
bash LemonDZ/scripts/install_git_hooks.sh
HOOKS="$(git rev-parse --git-path hooks)"
ls -l "$HOOKS/pre-push" "$HOOKS/dz-verify-bundle"
```

安装脚本把两个可执行文件放入 Git 默认的共享钩子目录，保留现有 [`core.hooksPath` 配置](https://git-scm.com/docs/git-config)。同一仓库的多个 [Git Worktree](Git%20Worktree.md) 共用[默认钩子目录](https://git-scm.com/docs/gitrepository-layout)，即使某个分支没有安装脚本也能检查。重新克隆仓库或换电脑后需要重新安装。

## 3. 在本地验证拦截

假设本地已有 `origin/develop` 和 `origin/release` 两个远端跟踪分支。先验证正式包提交能通过，再模拟把开发包推向 `release`。以下命令只调用本地程序，不会推送。

```bash
HOOKS="$(git rev-parse --git-path hooks)"
CHECK="$HOOKS/dz-verify-bundle"
"$CHECK" release origin/release

dev=$(git rev-parse --verify 'origin/develop^{commit}') &&
rel=$(git rev-parse --verify 'origin/release^{commit}') &&
printf 'refs/heads/develop %s refs/heads/release %s\n' "$dev" "$rel" |
  "$HOOKS/pre-push" origin local-check
```

当开发包和正式包的标识不同，第二次检查应显示目标分支、配置名、预期值和实际值，并以非零状态退出。若提示缺少提交、脚本或依赖，先解决该错误，再验证包名拦截。

Git 通过标准输入逐行传入本地引用、本地对象 ID、远端引用、远端原对象 ID。钩子根据**本地对象 ID 和远端目标分支**校验，任一受检目标失败都会阻止整次推送。当前规则跳过其他分支、标签和删除操作。详见 [Git pre-push 文档](https://git-scm.com/docs/githooks#_pre_push)。

## 4. 日常合并与排错

安装后，照常执行 `git push` 即可自动检查。若要提前发现问题，可在目标工作树中手动验证。以合入 `release` 为例，先设置 `CHECK`，再按当前阶段选择一条命令。

```bash
CHECK="$(git rev-parse --git-path hooks)/dz-verify-bundle"
"$CHECK" release worktree  # 编辑工程后检查磁盘文件
"$CHECK" release index     # 解决冲突并暂存后，检查即将提交的内容
"$CHECK" release HEAD      # 创建合并提交或快进后，检查当前提交
```

尚未安装钩子时，可在带源码脚本的工作树中运行 `ruby LemonDZ/scripts/verify_bundle_identifier.rb release HEAD`。合入开发分支时把第一个参数换成实际目标分支名。

**遇到失败时**，在 Xcode 中打开主应用 Target 的 Build Settings，核对三套配置的 `PRODUCT_BUNDLE_IDENTIFIER`、条件覆盖和 `INFOPLIST_FILE`。确认主应用 `Info.plist` 的 `CFBundleIdentifier` 引用 `$(PRODUCT_BUNDLE_IDENTIFIER)`。修正后重新暂存并检查。若错误已在提交中，按团队流程提交修正，再检查准备推送的提交。只改工作区不会改变已提交的内容。

**交给 AI 时**，可在项目协作规则中写入以下要求，后续无需每次重复提示。

> 合并时按目标分支检查包名。创建合并提交前检查暂存区，快进后或推送前检查实际待推送提交。失败时保留现场，报告差异，禁止绕过钩子。

## 5. 更新和卸载

检查脚本、包名规则或 Ruby 安装路径变化后，从带最新脚本的工作树重新运行 `bash LemonDZ/scripts/install_git_hooks.sh`。

只有需要停用时才执行下列命令。卸载会影响共用该目录的所有工作树。

```bash
bash LemonDZ/scripts/install_git_hooks.sh --uninstall
```

本地检查只覆盖工程声明和主应用清单。发布前还要核对实际归档的包名与签名。由于 [Git 允许跳过本地钩子](https://git-scm.com/docs/git-push)，团队若要强制执行，可使用服务端 `pre-receive`，或限制直接推送并要求合并结果通过 CI。
