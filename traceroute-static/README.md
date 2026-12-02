# Linux traceroute 2.1.6 纯静态版

使用 Alpine 3.22 + musl 构建 Linux x86_64 和 aarch64 的 `traceroute`。放到目标机即可运行，不需要安装共享库、解释器或其他命令。这是上游 Linux traceroute，不是 BusyBox 的同名 applet。

## 使用

```sh
./traceroute -n 192.0.2.1           # 默认 UDP；把示例地址换成待排查目标
./traceroute -6 -n 2001:db8::1      # IPv6
./traceroute -I -n 192.0.2.1        # ICMP Echo
./traceroute -T -p 443 -n 192.0.2.1 # TCP SYN，目标端口 443
```

- 默认 UDP 不要求 root。`-T` 使用原始套接字，需要 `CAP_NET_RAW`；不会给二进制设置 setuid 或文件能力。
- `-I` 可用原始套接字；非特权用户能否使用 ICMP datagram socket 取决于内核和 `net.ipv4.ping_group_range`。
- 离线环境用数字 IP 加 `-n`，不查询 DNS。目标或跳点需要按名称解析时，使用 musl 的 `/etc/hosts` 和 DNS 配置，不加载 glibc NSS 插件。`-A` 的 AS 查询需要能连接 WHOIS 服务，离线时不要启用。
- 需要 Linux 内核相应的网络协议栈和路由；IPv6 要在内核及网络命名空间中启用。探测包或 ICMP 回包被过滤时可能显示 `*`，并不表示程序缺少依赖，也不能靠退出码判断是否到达目标。
- 保留上游编译进主程序的探测模块，不额外分发 `tcptraceroute`、`tracepath` 等 shell 兼容包装脚本；TCP 探测直接用 `traceroute -T`。TCP 默认可读 `/proc/sys/net/ipv4/tcp_*` 以选用系统参数；没有 `/proc` 也能进行基本探测。

## 构建与产物

在 `traceroute-static/` 下运行。构建需要 Docker 默认 buildx 和 Alpine 基础镜像、软件仓库的访问权限；源码包已随构建目录保存，不需要每次访问 SourceForge。

```sh
./build.sh amd64 --progress plain
./build.sh aarch64 --progress plain
```

不指定架构时使用当前主机架构。ARM 优先在 `192.168.182.150` 原生构建；共享工作区不要并发构建同一架构。脚本不创建、修改或切换 builder，也不安装模拟器。

```text
dist/
├── x86_64/traceroute
├── aarch64/traceroute
├── traceroute-2.1.6-linux-x86_64-static.tar.gz
└── traceroute-2.1.6-linux-aarch64-static.tar.gz
```

运行只需对应架构的 `traceroute`。产物目录和压缩包另含 `traceroute.8`、`COPYING`、`COPYING.LIB` 和 `SHA256SUMS`。`pushfdoc.sh` 仅在明确要求发布时运行。

## 源码与验证

- 源码固定为上游 2.1.6，原始包在 `sources/traceroute-2.1.6.tar.gz`；下载后与 Alpine aports 的 SHA-512 核对一致，Docker 构建检查固定的 SHA-256。不修改上游源码，使用 `LDFLAGS='-static -s'` 链接并去掉符号表。
- musl、GCC、binutils 和 Linux 头文件等随 Alpine 3.22 仓库更新，不逐包固定。Python 只用于构建时测试。再分发时请同时提供对应源码及构建文件，许可证见随包文件。
- 构建时用 `readelf` 校验 ELF 架构、无 `INTERP`、无 `NEEDED`。随后在断开外部网络的构建容器中，把二进制放进不含 `/etc`、`/proc`、shell 或共享库的 chroot 验证版本和双栈回环：普通用户默认 UDP、原始 ICMP、TCP SYN 到临时监听端口。测试要求第一跳回包并显示 RTT，不只检查退出码。
- 本次 x86_64 在 `192.168.188.150`、aarch64 在 `192.168.182.150` 原生构建与测试，两种架构均通过；导出后的文件通过 SHA-256 校验，压缩包内文件与导出目录逐个比对一致。
- 回环测试不覆盖真实路由器、跨网段路径、丢包、特殊探测协议或老内核。

## Reference Documentation

- [上游 Linux traceroute 主页](https://traceroute.sourceforge.net/)
- [上游 2.1.6 发布与源码下载](https://sourceforge.net/projects/traceroute/files/traceroute/traceroute-2.1.6/)
- [traceroute(8) 手册](https://man7.org/linux/man-pages/man8/traceroute.8.html)
- [Alpine 3.22 traceroute APKBUILD（源码校验值与构建依赖）](https://raw.githubusercontent.com/alpinelinux/aports/3.22-stable/main/traceroute/APKBUILD)
