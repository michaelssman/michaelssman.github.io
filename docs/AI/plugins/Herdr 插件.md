# Herdr 插件 Auto Title

Auto Title 是 [Herdr 终端版](../Terminal/Herdr.md)的第三方插件，依据本地会话、Git 分支或进程信息命名标签和面板，无需额外调用大模型。想保留手工命名，只让有会话名的 Agent 自动命名，可以开启下方的会话模式。

## 1. 先保护已有名称

默认模式首次启动可能覆盖已有面板名。先按 [Herdr 的备份步骤](../Terminal/Herdr.md)保存现有配置，再创建目录。

```bash
mkdir -p "$HOME/.config/herdr-auto-title"
```

在 `~/.config/herdr-auto-title/config.env` 中添加或修改这一行，保留其他设置。

```dotenv
HERDR_AUTO_TITLE_SESSION_ONLY=true
```

这样会保留已有手工命名。没有可用会话名时维持原状，普通 Shell 也不会自动显示目录或进程名。Herdr 自身的 `prompt_new_tab_name = false` 只控制新建标签时是否弹出命名框。

## 2. 安装与验证

在 Shell 运行 `herdr plugin list` 检查是否已安装。未安装时，从插件作者的稳定版安装，确认来源后再允许构建和执行。

```bash
herdr plugin install kryptamine/herdr-auto-title --ref stable
herdr plugin action invoke herdr.auto-title.restart
herdr plugin list
```

确认列表中 `herdr.auto-title` 已启用。打开一个未手动命名的标签，启动有会话名的 Agent，检查标题是否跟随会话变化。修改配置后需重新执行上面的 `restart` 命令。

## 3. 下载受限时使用本地链接

本机采用过这种方式。可从 [Auto Title 发布页](https://github.com/kryptamine/herdr-auto-title/releases)下载同一稳定版的源码、适合当前平台的程序和 `SHA256SUMS`。解压源码，核对下载文件的 SHA-256 与清单和发布页摘要一致，再将可执行程序放在清单旁。以下以 Mac 为例，目录名中的 `<版本>` 替换为实际发布版本。

```text
~/.local/share/herdr-plugins/herdr-auto-title-<版本>/
├─ herdr-plugin.toml   插件清单
├─ herdr-auto-title    校验过且可执行的程序
└─ …                  同版本源码与许可证
```

`plugin link` 直接注册本地目录，不运行构建命令。

```bash
herdr plugin link "$HOME/.local/share/herdr-plugins/herdr-auto-title-<版本>"
herdr plugin action invoke herdr.auto-title.restart
herdr plugin list
```

## 4. 更新与停用

- **本地链接**不随 `plugin update` 更新。若要转为托管安装，先执行 `herdr plugin unlink herdr.auto-title`，再按第 2 节安装。保留原目录和配置，安装失败时可按第 3 节恢复链接。
- **托管安装**执行 `herdr plugin update herdr.auto-title`，然后执行 `herdr plugin action invoke herdr.auto-title.restart`。
- **停用**执行 `herdr plugin disable herdr.auto-title`，保留源码和配置。启用状态会影响当前用户的所有 Herdr 会话。

参考 [Auto Title 安装与配置](https://github.com/kryptamine/herdr-auto-title)和 [Herdr 插件命令](https://herdr.dev/tui/docs/cli-reference/#plugins)。
