# KeepAwake

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2012%2B%20Apple%20Silicon-blue)

一个极简的 macOS 状态栏屏幕常亮开关。点击菜单栏图标即可切换"保持屏幕常亮"，纯原生 AppKit 实现，零第三方依赖，安装包不到 1 MB。

## 功能

- ☀️ **状态栏一键开关**：太阳 = 常亮中，月亮 = 已关闭，无需展开菜单即可查看状态
- 🎯 **两种防休眠范围**：
  - 仅屏幕不熄灭（`caffeinate -d`）
  - 屏幕 + 系统都不休眠（`caffeinate -d -i -s`）
- 💾 **状态记忆**：重启 app 自动恢复上次的开关与模式
- 🚀 **开机自启**：菜单内勾选即生效（LaunchAgents 实现）
- 🧹 **干净退出**：退出时自动终止 caffeinate，不留孤儿进程，也不会误杀其他程序的防休眠

## 截图

状态栏展开菜单包含：主开关、防休眠范围子菜单、开机自启开关、实时状态提示。

## 原理

不重复造轮子——直接调用 macOS 系统自带的 `caffeinate` 创建电源管理断言（`PreventUserIdleDisplaySleep`），与 Amphetamine 等知名工具同机制。整个程序是约 200 行 Swift。

## 系统要求

- macOS 12.0 (Monterey) 或更高
- Apple Silicon (arm64)

## 安装

从 [Releases](../../releases) 下载 `KeepAwake.dmg`，打开后将 `KeepAwake.app` 拖入 Applications。

首次打开若被 Gatekeeper 拦截（ad-hoc 签名、无开发者账号），右键点击 app → 打开 → 打开。

## 从源码构建

```bash
git clone https://github.com/an0na/KeepAwake.git
cd KeepAwake
swiftc -O -target arm64-apple-macos12 main.swift -o KeepAwake.app/Contents/MacOS/KeepAwake
# 图标按需重绘: swiftc -O drawIcon.swift -o drawicon && ./drawicon icon.png 1024
```

无需 Xcode 工程文件，无需第三方包管理器，Command Line Tools 自带的 `swiftc` 即可。

## 项目结构

```
main.swift       # 全部程序逻辑 (状态栏、菜单、caffeinate 管理、自启动)
drawIcon.swift   # App 图标绘制脚本 (Core Graphics, 输出 PNG -> iconutil 打 icns)
```

## 许可证

MIT
