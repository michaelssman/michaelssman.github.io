# Neovim：阅读代码与搜索文件

Neovim 是独立的终端编辑器。本页将它配置为方便查看代码的工具：左侧文件树、语法高亮、文件搜索和项目内容搜索。

## 1. 安装与备份

```bash
brew install neovim ripgrep fd tree-sitter-cli
nvim --version
```

`fd` 用于查找文件，`ripgrep` 搜索文件内容，`tree-sitter-cli` 用于安装语法解析器。编译解析器需要 macOS Command Line Tools；缺少时运行 `xcode-select --install`，完成系统安装后再继续。[LazyVim 官方要求](https://www.lazyvim.org/)

已有 `~/.config/nvim` 时，先备份整个目录：

```bash
nvim_backup="$HOME/.local/state/nvim-setup/$(date +%Y%m%d-%H%M%S)"
if [ -d "$HOME/.config/nvim" ]; then
  mkdir -p "$nvim_backup"
  chmod 700 "$nvim_backup"
  cp -Rp "$HOME/.config/nvim" "$nvim_backup/nvim"
fi
```

## 2. 配置文件树与搜索

要使用下表中的文件树、预览和自定义快捷键，先按 [Neovim 插件配置（LazyVim）](../plugins/Neovim%20插件.md) 完成安装和验证。仅需了解如何退出，可直接看第 4 节。

## 3. 日常使用

在要查看的项目目录中启动 Neovim。

```bash
nvim .
```

| 操作 | 本机用法 |
| --- | --- |
| 显示文件树 | `Space → e` |
| 预览文件 | 单击文件树中的文件 |
| 打开文件 | 双击或按 `Enter` |
| 搜索文件名 | `Ctrl+P` |
| 搜索项目内容 | `Space → /` |
| 当前文件内搜索 | `/` 后输入内容，Enter；`n` 下一个 |
| 回到普通模式 | `Esc` |
| 保存文件 | `:w`，Enter |
| 关闭当前窗口 | `:q`，Enter |
| 退出全部窗口 | `:qa`，Enter；有未保存修改会提示 |
| 查看可用快捷键 | `Space` 后等待提示 |

关闭自动格式化后仍能编辑文件。只想查看某个文件时可用 `nvim -R "文件路径"`。

## 4. 退出 Neovim

在 Neovim 内依次操作：

1. 按 **`Esc`**，回到普通模式。
2. 输入 **`:qa`**。
3. 按 **回车**，退出全部窗口。

如果提示有未保存修改，可以按需要选择，输入命令后按回车：

- `:wqa`：保存全部修改并退出。
- `:qa!`：丢弃全部未保存修改，强制退出。

`:q` 只关闭当前窗口；存在文件树或分屏时，用 `:qa` 才能一次退出整个 Neovim。
