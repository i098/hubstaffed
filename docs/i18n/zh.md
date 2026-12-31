# Hubstaffed 快速入门

[English](../../README.md) · [العربية](ar.md) · [简体中文](zh.md) · [Français](fr.md) · [Русский](ru.md) · [Español](es.md)

Hubstaffed 是用 Swift 编写的原生 macOS 菜单栏工具，可在周一至周五自动启动或停止 Hubstaff 计时器，也可以只提醒你开始计时。
这是非官方项目，未获 Hubstaff 认可，也不包含 Hubstaff 桌面客户端。

## 直接安装，无需编译

在运行 macOS 13 或更高版本的 Apple 芯片 Mac 上，先安装 [Hubstaff](https://hubstaff.com/download) 并登录。
[下载 DMG](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg)，打开后将 Hubstaffed 拖入“应用程序”，然后推出磁盘映像。
此应用仅在本地签名，未经 Apple 公证。
请参阅[下载验证与首次启动](../../setup.md#install-the-dmg)。
要隐藏灰色计时器，请开启 **Settings… → Hide Hubstaff’s menu bar timer**。
Hubstaff 图标会保留在程序坞中。

## 从源码安装

### 1. 检查 Mac 和系统版本

打开“终端”，依次运行：

```sh
uname -m
sw_vers -productVersion
```

需要搭载 Apple 芯片的 Mac（第一行输出为 `arm64`），系统版本为 macOS 13 或更高版本。
无需 `sudo`、Homebrew、完整版 Xcode 或 API 密钥。

### 2. 安装 Apple 命令行工具

```sh
xcode-select --install
```

按弹窗提示完成安装；如果系统提示已安装，直接运行以下命令检查工具路径、Git 和 Swift 编译器版本：

```sh
xcode-select -p
git --version
xcrun swiftc --version
```

### 3. 设置 Hubstaff

[下载 Mac 版 Hubstaff](https://hubstaff.com/download)，将应用拖到“应用程序”文件夹，确保路径为 `/Applications/Hubstaff.app`。
打开应用并登录，选择你有权记录工时的项目和任务。
退出旧的第三方计时辅助工具，保持官方客户端运行。

```sh
'/Applications/Hubstaff.app/Contents/MacOS/HubstaffCLI' status
```

请在本机查看状态，不要公开命令输出。

### 4. 安装并启动 Hubstaffed

```sh
git clone https://github.com/i098/hubstaffed.git
cd hubstaffed
bash scripts/install.sh
```

脚本会编译应用，将它安装到 `~/Applications/Hubstaffed.app` 并立即启动。
如需登录时启动，请开启 **Start at login**。
可在 **Saved configurations** 中保存设置。
**Restore Defaults…** 仅开启隐藏菜单栏计时器的选项，不会删除已保存的配置。

开启 **Keep Hubstaff in the background on start**，即可在后台启动计时器，不弹出 Hubstaff 窗口。
重复启动不会重置正在运行的计时器。
**Tracked this week** 显示本周已记录的工时和 **Weekly target** 设定的目标。
如果 Hubstaff 本地没有当前组织或项目的每周限额数据，会显示 **Unavailable**。

## 设置计时计划

点击菜单栏中的秒表图标，选择 **Settings…**（界面为英文）。
计划默认关闭，可跨午夜。开启 **Weekdays only** 可跳过周末。

- **Start time**：选择 **Off**（关闭）、**Start timer**（开始计时）或 **Remind me**（仅提醒）。
- **End time**：选择 **Off**（关闭）或 **Stop timer**（停止计时）。
- 开始和结束时间的随机偏移范围可分别设置，默认为零，最大为 ±60 分钟，精确到秒。
  如需准时执行，请将对应的偏移量设为 `0`。

### 可选的 Display Utility

此功能默认关闭。后台启动也可能需要辅助功能权限。
点击 **Open System Settings**，仅在信任该应用时授予权限，然后返回 Hubstaffed 或点击 **Check Again**。
[查看权限设置截图和说明](../../setup.md#accessibility)
计时期间，该工具会根据近期键盘活动移动指针，不会点击鼠标，也不保存按键内容。
还可单独开启自动确认 **Keep Idle Time**，将空闲时间计入工时。
请先征得相关方同意，确认所在组织允许使用这些功能，并核对实际记录的工时。

## 常见问题

- **找不到 HubstaffCLI**：检查官方应用的名称和安装路径，确认已登录后再运行 `status`。
- **计时器没有按时启动**：检查当天是否为周一至周五、是否选择了 **Start timer**，以及开始时间是否设有偏移。
- **编译失败**：确认命令行工具已安装完毕，再逐条运行第 2 步的检查命令。

## 更新或卸载

在 `hubstaffed` 目录中运行以下命令更新：

```sh
git pull --ff-only
bash scripts/install.sh
```

如需卸载，请运行：

```sh
bash scripts/uninstall.sh
```

卸载会移除应用和登录代理，保留偏好设置，不会停止 Hubstaff 官方客户端中正在运行的计时器。

## 项目结构与英文文档

- [Sources](../../Sources/)：菜单栏应用和 Display Utility 的 Swift 源码。
- [scripts](../../scripts/)：构建、测试、安装和卸载脚本。
- [Tests](../../Tests/)：运行 `bash scripts/test.sh` 执行离线检查。
- [docs](../)：[使用指南](../usage.md)和[架构说明](../architecture.md)。

只想编译而不安装时，在仓库根目录运行 `bash scripts/build.sh`，生成的应用位于 `.build/Hubstaffed.app`。

[详细安装说明](../../setup.md) · [贡献指南](../../CONTRIBUTING.md) · [安全问题报告流程](../../SECURITY.md) · [MIT 许可证](../../LICENSE)
