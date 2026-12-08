# 用阿里云 ECS 搭建 EasyTier 私有中转节点

用 EasyTier 把两台 Mac 接入同一个虚拟网络，再用 macOS 自带的「屏幕共享」连接。两台 Mac 能直连时，画面直接在它们之间传输；直连失败时，由自己的 ECS 转发。无论走哪条路径，屏幕共享始终连接 **Mac mini 的虚拟 IP**。[EasyTier 组网原理](https://www.easytier.cn/guide/network/quick-networking.html)

广东河源的 ECS 运行 Docker 中转容器，两台 Mac 由 `launchd` 开机启动 EasyTier 命令行程序。日常连接只需在 MacBook Air 上执行 `open "vnc://10.144.144.3"`。

## 1. 准备 ECS 和两台 Mac

- **ECS**：准备一台两端都能访问其公网 IPv4 的 Linux 实例。通过 SSH 登录，运行 `sudo docker version`，确认能看到服务端（Server）版本。
- **Mac mini（受控端）**：在「系统设置 → 通用 → 共享」开启「屏幕共享」，允许自己的本机账户访问，并保持设备唤醒、联网。[Apple 屏幕共享设置](https://support.apple.com/zh-cn/guide/mac-help/mh11848/mac)
- **虚拟地址**：下文使用 `10.144.144.0/24`。如果家里、公司或现有 VPN 已使用这个网段，换一个空闲的私有网段，同时替换两台 Mac 的地址和最后的连接命令。

## 2. 在阿里云安全组放行 UDP 11010

在阿里云控制台打开 **ECS → 实例 → 对应实例 → 安全组 → 入方向 → 增加规则**。

| 设置项 | 填写内容 |
| --- | --- |
| 授权策略 | 允许 |
| 协议和目的端口 | 自定义 UDP，端口 `11010` |
| 访问来源 | 两端都有固定公网 IP 时，分别添加一条来源为各自 `公网IP/32` 的规则。MacBook 经常换网时，可对 UDP `11010` 使用 `0.0.0.0/0` |
| 描述 | EasyTier 私有中转 |

如果 ECS 的系统防火墙也过滤入站流量，在其中放行同一 UDP 端口。阿里云安全组会自动放行已允许会话的回包。屏幕共享在虚拟网络内访问，公网无需开放 VNC 端口 `5900`。

## 3. 在 ECS 上启动私有中转节点

在 **ECS 的 SSH 终端**里创建配置目录，并打开密钥文件：

```bash
sudo install -d -m 700 /etc/easytier-private
sudo touch /etc/easytier-private/network.env
sudo chmod 600 /etc/easytier-private/network.env
sudoedit /etc/easytier-private/network.env
```

首次建网时生成并在密码管理器中保存一个随机密钥，建议使用 64 个随机十六进制字符，便于原样填入各配置文件。文件只写下面一行。给已有网络添加设备时，使用原密钥；更换密钥需要同步更新全部节点。

```dotenv
ET_NETWORK_SECRET=替换为随机长密码
```

首次部署时执行以下命令。本次使用 EasyTier 官方 GitHub 容器仓库（GHCR），用镜像摘要固定到已部署的版本。[官方容器镜像](https://github.com/EasyTier/EasyTier/pkgs/container/easytier)

```bash
sudo docker run -d \
  --name easytier-relay \
  --hostname ecs-relay \
  --restart unless-stopped \
  --log-driver none \
  --cap-drop ALL \
  --security-opt no-new-privileges:true \
  --env-file /etc/easytier-private/network.env \
  -p 11010:11010/udp \
  ghcr.io/easytier/easytier@sha256:91d6732ea5ff71542fdb99333d2ee7b168e973443114db84db061e452427d91e \
  --network-name home-macs \
  --private-mode true \
  --no-tun \
  --listeners udp://0.0.0.0:11010 \
  --rpc-portal 127.0.0.1:15888
```

`--private-mode true` 只允许网络名与密钥均匹配的节点接入。只设置网络名和密钥时，EasyTier 默认仍可为其他虚拟网络转发。`--no-tun` 让 ECS 无需创建虚拟网卡即可承担中转，此容器只发布一个 UDP 端口。[EasyTier 私有模式](https://www.easytier.cn/guide/network/host-public-server.html) · [配置参数](https://www.easytier.cn/guide/network/configurations.html) · [官方 Docker 镜像](https://www.easytier.cn/guide/installation.html)

```bash
sudo docker ps --filter name=easytier-relay
sudo docker exec easytier-relay easytier-cli peer
```

确认 `STATUS` 为 `Up`，`PORTS` 包含 `11010->11010/udp`，节点列表中 `ecs-relay` 显示为 `Local`。管理接口只监听容器内的回环地址，日常用上面的 `docker exec` 命令查看节点。以后若手动停止了容器，用 `sudo docker start easytier-relay` 启动。

## 4. 在两台 Mac 上安装命令行程序并设置开机启动

以下步骤在 MacBook Air 和 Mac mini 上各执行一次。安装和加载系统服务需要**当前这台 Mac 的管理员密码**。

### 安装程序

从官方发行页下载 `easytier-macos-aarch64-v2.6.4.zip` 到「下载」文件夹。在终端校验压缩包并安装核心程序和管理工具。以下 SHA-256 仅适用于这个版本的 Apple 芯片压缩包。[EasyTier v2.6.4 发行页](https://github.com/EasyTier/EasyTier/releases/tag/v2.6.4)

```bash
(
  set -e
  cd "$HOME/Downloads"
  archive=easytier-macos-aarch64-v2.6.4.zip
  printf '%s  %s\n' '4be1882d1aa36d31c1d6ba0596f2cf8a097e371f8da124212324b2e0f8df7e4b' "$archive" | shasum -a 256 -c -
  unpack_dir=$(mktemp -d)
  unzip -q "$archive" 'easytier-macos-aarch64/easytier-core' 'easytier-macos-aarch64/easytier-cli' -d "$unpack_dir"
  sudo install -d -o root -g wheel -m 755 /Library/EasyTier
  sudo install -o root -g wheel -m 755 "$unpack_dir"/easytier-macos-aarch64/easytier-{core,cli} /Library/EasyTier/
  /Library/EasyTier/easytier-core --version
)
```

### 填写这台 Mac 的配置

```bash
sudo touch /Library/EasyTier/home-macs.toml
sudo chmod 600 /Library/EasyTier/home-macs.toml
sudo -e /Library/EasyTier/home-macs.toml
```

下面是 **Mac mini** 的完整配置。把密钥换成第 3 节保存的值，把 `ECS公网IP` 换成实例的公网 IPv4。在 **MacBook Air** 上只改两项：`hostname` 填 `macbook-air`，`ipv4` 填 `10.144.144.2/24`。

```toml
hostname = "mac-mini"
ipv4 = "10.144.144.3/24"
listeners = ["udp://0.0.0.0:11010"]
rpc_portal = "127.0.0.1:15888"

[network_identity]
network_name = "home-macs"
network_secret = "替换为第3节的密钥"

[[peer]]
uri = "udp://ECS公网IP:11010"

[flags]
private_mode = true
```

### 注册为系统服务

执行 `sudo -e /Library/LaunchDaemons/org.easytier.home-macs.plist`，写入下面的内容。两台 Mac 使用同一份服务定义，`launchd` 从各自的 `home-macs.toml` 读取网络配置。

```xml
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>Label</key><string>org.easytier.home-macs</string>
  <key>ProgramArguments</key>
  <array>
    <string>/Library/EasyTier/easytier-core</string>
    <string>-c</string>
    <string>/Library/EasyTier/home-macs.toml</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>15</integer>
  <key>WorkingDirectory</key><string>/Library/EasyTier</string>
  <key>StandardOutPath</key><string>/dev/null</string>
  <key>StandardErrorPath</key><string>/dev/null</string>
</dict>
</plist>
```

首次加载后，`launchctl print` 应显示 `state = running`。以后仅修改 `home-macs.toml` 时，用 `sudo launchctl kickstart -k system/org.easytier.home-macs` 重启服务即可。

```bash
plist=/Library/LaunchDaemons/org.easytier.home-macs.plist
sudo chown root:wheel "$plist"
sudo chmod 644 "$plist"
plutil -lint "$plist" && sudo launchctl bootstrap system "$plist"
launchctl print system/org.easytier.home-macs | grep 'state ='
```

## 5. 连接屏幕共享并判断是否经过 ECS

在 **MacBook Air 的终端**运行下面的命令。

```bash
ping -c 10 10.144.144.3
open "vnc://10.144.144.3"
```

用 **Mac mini 上获准屏幕共享的 macOS 账户和密码**登录。要看画面走哪条路径，在 Air 上另开终端，查看 **`mac-mini` 那一行**。[Apple 屏幕共享连接说明](https://support.apple.com/zh-cn/guide/mac-help/mh14066/mac)

```bash
/Library/EasyTier/easytier-cli peer
/Library/EasyTier/easytier-cli route
```

| 在 Air 上看到的结果 | 含义 |
| --- | --- |
| `mac-mini` 的 `cost` 为 `p2p`，路由下一跳为 `DIRECT` | 两台 Mac 直连。`tunnel` 列显示 TCP 或 UDP |
| `mac-mini` 的 `cost` 为 `relay(2)`，下一跳为 `ecs-relay` | 屏幕共享流量经过河源 ECS |
| 只有 `ecs-relay` 显示 `p2p`，看不到 `mac-mini` | 只能确认 Air 已连到 ECS。检查 mini 的服务是否运行、网络名和密钥是否一致 |

**直连也可以跨公网。** 需要区分局域网地址和公网地址时，运行 `/Library/EasyTier/easytier-cli -v -o json peer`，查看 `mac-mini` 对应的远端连接地址。此次部署时，屏幕共享服务先通过 ECS 返回了握手，随后两台 Mac 建立了到公网地址的 TCP 直连。线路会随网络变化，判断时以当前输出为准。

**与 Tailscale 共存时**，连接 `10.144.144.3` 可测试 EasyTier，连接 mini 的 Tailscale 地址可测试 Tailscale。Tailscale 的直连依赖 UDP，EasyTier 也支持 TCP 打洞，因此同一对设备可能在 EasyTier 上直连、在 Tailscale 上仍走 DERP。这一现象本身无法定位到某台路由器或某条代理规则。[EasyTier P2P 说明](https://easytier.cn/guide/network/p2p-optimize.html) · [Tailscale 连接类型](https://tailscale.com/docs/reference/connection-types)

如果连 `ecs-relay` 都看不到，在 Air 上运行 `/Library/EasyTier/easytier-cli connector`，核对连接目标、公网地址和 UDP 11010 的安全组规则。如果能看到 mini 但屏幕共享连不上，检查 mini 是否唤醒、共享是否开启、所用账户是否获准访问。出现卡顿时，查看 Air 到 mini 虚拟 IP 的往返延迟和丢包率；经 ECS 中转时，还要看实例的公网出带宽。
