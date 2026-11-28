# Windows 接入指南

适用：Windows 10/11 64 位，iPhone iOS 16 及以上。Windows 上的 iPhone 通道与 macOS 相同（CoreDevice/USB + 开发者镜像），差别主要在驱动与镜像来源。

## 1. 前置：让 Windows 认识 iPhone

Windows 没有内置 usbmuxd，Pinky 通过 Apple 的驱动访问 iPhone。先装其中一个：

- **Apple Devices**（Microsoft Store，推荐）：装完即带 iPhone 驱动；
- 或 **iTunes**（Apple 官网）。

装好后插上 iPhone，能在「此电脑」里看到设备即算就绪。

## 2. 安装 Pinky

从 Releases 取：

- `pinky-setup-<版本>-amd64.exe`（安装到当前用户，不需要管理员权限），或
- `pinky-<版本>-windows-amd64.zip`（解压即用）。

安装包目前**没有代码签名**，SmartScreen 会拦一次：点「更多信息」→「仍要运行」。这不是 Pinky 独有的情况，作者在 README 里写明了。

## 3. 接入 iPhone

1. iPhone 用数据线连电脑，解锁，点「信任」并输入锁屏密码。
   Windows 上不一定有系统弹窗，Pinky 会自己向手机发起配对（每 4 秒最多一次，直到配对成功）。
2. 打开 Pinky：「添加手机 › iPhone」。
3. **开发者模式**：Pinky 会让手机「设置 › 隐私与安全性 › 开发者模式」出现；打开后手机重启，重启后点「打开」确认。
4. **开发者镜像**：Windows 上没有 Xcode 的镜像可借，只有两条路：
   - 在「添加手机」里点 **Download**，取第三方镜像（Xcode 27.0 beta 4，`27A5228h`，约 32 MB，按 SHA-256 校验）；
   - 或从一台装过 Xcode 的 Mac 复制 `/Library/Developer/DeveloperDiskImages/iOS_DDI` 过来。
5. 保持手机解锁等待挂载。成功后设备状态变为在线，画面出现在 Pinky 窗口。

> 截至上游 2026-11-08 的文档，Windows 上「下载的镜像」「开发者模式开关」「iPhone 配对」三条路径是**已实现但未在真机上验证**的；有贡献者在 Windows 11 + iOS 27.2 上跑通了有线与 Wi-Fi（镜像已在手机上）。遇到问题先看 `%LOCALAPPDATA%\Pinky\pinky.log`。

## 4. 无线

- iOS 17.4 及以上，首次仍需用线完成配对与镜像挂载。
- 手机与电脑在同一网络；Pinky 默认通过 Wi-Fi 使用 iPhone。
- 锁屏的手机在 Wi-Fi 上会等待解锁。
- 网络里互不可见（访客网络、客户端隔离）时回到有线。

## 5. 接入 AI agent

路径按安装方式不同：

```powershell
# 安装版
claude mcp add pinky -- "$env:LOCALAPPDATA\Programs\Pinky\Pinky.exe" mcp

# 解压版：换成解压目录里的 Pinky.exe
claude mcp add pinky -- "D:\Tools\Pinky\Pinky.exe" mcp
```

Codex 同理：

```powershell
codex mcp add pinky -- "$env:LOCALAPPDATA\Programs\Pinky\Pinky.exe" mcp
```

也可以在 Pinky 的「设置 › 智能体」里点 Connect，它会自己写入对应配置并安装 skill。

## 6. 排错

| 现象 | 处理 |
| --- | --- |
| 「添加手机」里看不到 iPhone | 确认装了 Apple Devices 或 iTunes；换一根能传数据的线；在设备管理器里看是否有未知设备 |
| 一直卡在配对 | 手机上重新点「信任」；拔插一次；确认没有别的软件占用设备 |
| 用 Wi-Fi 连不上 | 确认同一网络、没有客户端隔离；先用线连一次，让 Pinky 打开 Wi-Fi 连接 |
| 提示镜像被拒（status 94） | 说明手上的镜像是旧版本，Apple 只签最新镜像；换用界面里的 Download 或从 Mac 拷贝 |
| 实时画面黑屏 | 确认包内带有 FFmpeg 的 DLL（安装包自带）；Linux 无编码器，Windows 正常 |
| Android 手机连不上 | 这条与 iPhone 无关；Windows 防火墙需允许「专用网络」，且安装时勾选的 Apple 设备驱动不参与 |

## 7. Linux 简述

官方包有 AppImage / deb / rpm。需要 `usbmuxd` 包；**没有 H.264 编码器，所以没有实时画面与录屏**，读屏、点击、输入、截图保存都正常。开发者镜像同样来自界面下载或从 Mac 拷贝。
