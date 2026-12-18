# Neovim 插件配置（LazyVim）

下面用 LazyVim 配置 [Neovim](../Terminal/Neovim.md) 的文件树、文件预览、语法高亮和主题。先安装 Neovim 与依赖，并备份已有的 `~/.config/nvim`。

## 1. 初始化 LazyVim

下面的命令仅用于还没有 `~/.config/nvim` 的情况。已有 LazyVim 配置时合并需要的设置，保留原文件的其他内容。

```bash
git clone https://github.com/LazyVim/starter "$HOME/.config/nvim"
```

首次启动会自动安装插件。迁移机器时保留 `lazy-lock.json`，它记录了插件版本。下文的 Lua 路径都相对于 `~/.config/nvim/`。

```text
~/.config/nvim/
├─ init.lua                 加载入口
├─ lua/config/lazy.lua      插件管理与 LazyVim extras
├─ lua/config/options.lua   阅读选项
├─ lua/config/keymaps.lua   快捷键
└─ lua/plugins/             文件树、语法与主题覆盖
```

## 2. 启用 Neo-tree 和搜索快捷键

在 `lua/config/lazy.lua` 的 `spec` 中，保留 LazyVim 和本地插件的导入，在两者之间添加 Neo-tree。

```lua
{ "LazyVim/LazyVim", import = "lazyvim.plugins" },
{ import = "lazyvim.plugins.extras.editor.neo-tree" },
{ import = "plugins" },
```

在 `lua/config/options.lua` 设置行号、鼠标和换行，并关闭保存时的自动格式化。

```lua
vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.mouse = "a"
vim.opt.confirm = true
vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.breakindent = true
vim.opt.showtabline = 2
-- 浏览代码时保存只保留手动修改，不自动格式化整份文件。
vim.g.autoformat = false
```

在 `lua/config/keymaps.lua` 设置普通模式下的 `Ctrl+P`，用于搜索文件名。

```lua
vim.keymap.set("n", "<C-p>", function()
  LazyVim.pick("files")()
end, { desc = "Find Files" })
```

## 3. 配置文件预览和代码高亮

在 `lua/plugins/viewer.lua` 配置文件树宽度和隐藏规则，单击目录展开或折叠，单击文件在现有窗口预览。若文件中已有 `return { ... }`，把相应条目合并进去。

```lua
return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    opts = {
      filesystem = {
        filtered_items = { hide_dotfiles = false, never_show = { ".git", ".DS_Store" } },
      },
      window = {
        width = 34,
        mappings = {
          ["<LeftRelease>"] = {
            function(state)
              local node = state.tree:get_node()
              if not node then
                return
              end
              if node.type == "directory" then
                state.commands.open(state)
              elseif node.type == "file" then
                state.commands.preview(state)
              end
            end,
            config = { use_float = false },
          },
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "java", "dart" } },
  },
  {
    "akinsho/bufferline.nvim",
    opts = { options = { always_show_bufferline = true } },
  },
}
```

[Neo-tree 的预览](https://github.com/nvim-neo-tree/neo-tree.nvim#preview-mode)随焦点切换结束，按 `Enter` 或双击可打开文件。这里通过 [Tree-sitter](https://www.lazyvim.org/plugins/treesitter) 安装 Java 和 Dart 的语法解析器。要实现 `Cmd/Ctrl+单击` 跳转定义，还需相应的语言服务器和按键映射。

## 4. 匹配终端背景

在 `lua/plugins/theme.lua` 配置 [TokyoNight](https://github.com/folke/tokyonight.nvim)。示例配色与 [Ghostty](../Terminal/Ghostty.md) 背景一致，可替换为自己的颜色。

```lua
return {
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      on_colors = function(colors)
        colors.bg = "#1D1E27"
        colors.bg_dark = "#1D1E27"
        colors.bg_sidebar = "#1D1E27"
      end,
    },
  },
}
```

## 5. 验证

进入项目目录执行 `nvim .`，等待首次安装完成。用 `:Lazy` 检查插件，`:Mason` 查看工具，`:checkhealth` 检查依赖。单独运行无界面的 `Lazy! sync` 只同步插件，立即退出可能中断其他工具的安装。

按 `Space → e` 打开文件树，单击文件检查预览，再用 `Ctrl+P` 搜索文件。其他操作见 [Neovim 日常使用与退出](../Terminal/Neovim.md)。

参考 [LazyVim 安装](https://www.lazyvim.org/installation)、[配置入口](https://www.lazyvim.org/configuration/lazy.nvim)和 [Neo-tree 扩展](https://www.lazyvim.org/extras/editor/neo-tree)。
