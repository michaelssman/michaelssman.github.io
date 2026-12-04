# 用 Tailscale 远程访问 Mac 桌面

Tailscale 让两台 Mac 在不同网络下也能互相访问。连接后，用 macOS 自带的「屏幕共享」查看和操作另一台 Mac 上已经打开的窗口。

## 1. 在留在原处的 Mac 上开启屏幕共享

1. 打开「系统设置 → 通用 → 共享」，开启「屏幕共享」。点旁边的信息按钮，将「允许访问」设为「仅这些用户」，添加平时使用这台 Mac 的本机账户。[Apple 设置说明](https://support.apple.com/zh-cn/guide/mac-help/mh11848/mac)
2. 接上电源并保持联网。MacBook 在「系统设置 → 电池 → 选项」开启接电时防止自动睡眠，外出时保持开盖。台式 Mac 在「系统设置 → 能源」开启「显示器关闭时，防止自动进入睡眠」。可以锁屏，让显示器熄灭，并保持账户已登录。[Apple 睡眠设置](https://support.apple.com/zh-cn/guide/mac-help/mchle41a6ccd/mac)

## 2. 在两台 Mac 上连接 Tailscale

1. 两台 Mac 都安装并打开 Tailscale，按提示允许添加 VPN 配置，登录同一个 Tailscale 账户。[Tailscale 安装指南](https://tailscale.com/docs/install/mac)
2. 打开 Tailscale 管理后台的 **Machines** 页面，确认两台 Mac 均在线。找到**留在原处的 Mac**，从 **Addresses** 复制它的 IPv4 地址，通常以 `100.` 开头。[打开设备列表](https://login.tailscale.com/admin/machines)

## 3. 在随身的 MacBook Air 上连接并验证

1. 按 `⌘ 空格` 搜索并打开「屏幕共享」，点「新建连接」，粘贴刚复制的 IP 地址。
2. 输入**远端 Mac 当前登录账户的用户名和密码**。如果提示选择共享类型，选「标准」。以后可从「所有连接」重新打开。[Apple 连接说明](https://support.apple.com/zh-cn/guide/mac-help/mh14066/mac)
3. **出门前用手机热点实测一次。** 锁定远端 Mac，让 Air 切换到手机热点并重新连接。能看到并操作远端原先打开的窗口，就验证了异地访问。

连接失败时，先检查远端 Mac 是否唤醒、两台设备是否都在 Tailscale 中在线，再核对屏幕共享允许的本机账户。远端 Mac 若已重启，常规 Tailscale 客户端需要有人先登录 macOS 才能恢复连接。[Tailscale 登录会话说明](https://tailscale.com/docs/how-to/run-unattended)
