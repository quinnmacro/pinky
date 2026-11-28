# macOS 接入指南

适用：macOS 13 及以上（Apple Silicon 或 Intel），iPhone iOS 16 及以上。iPhone 跑 iOS 27 时最省事：不需要安装手机端 App，只要挂上开发者镜像。

## 1. 安装

```sh
brew install --cask diygod/tap/pinky
```

或者从 Releases 下载 `pinky-<版本>-arm64.dmg`（Apple Silicon）／`amd64.dmg`（Intel），拖进「应用程序」。安装后命令行会多出 `pinkyctl`。

源码构建（本 fork 用）：

```sh
make app          # 生成 build/pinky/darwin-<arch>/Pinky.app
```

源码构建的版本号是 `0.0.0-dev`，不会检查更新；FFmpeg 只编本机架构，adb 只给 Android 用，可以跳过（把 cmake 从 `PATH` 里拿掉即可）。

## 2. 关掉用量统计（可选）

默认开启：匿名计数（任务数、工具调用次数、审批结果）每天最多上报一次，后端是作者自己的 Cloudflare Worker，数据会留存。

任选一种：

- 「设置 › 隐私」里关掉「分享匿名使用统计与崩溃报告」；
- 或改配置：

```sh
mkdir -p "$HOME/Library/Application Support/Pinky"
printf '{\n  "UsageStats": false\n}\n' > "$HOME/Library/Application Support/Pinky/settings.json"
```

- 或启动时带环境变量 `DO_NOT_TRACK=1`（只对当次进程生效）。

关掉后 `telemetry.json` 里尚未上报的计数会被清空。

## 3. 接入 iPhone（不需要 Xcode）

1. iPhone 用数据线连 Mac，解锁，屏幕弹出「要信任此电脑吗？」时点「信任」并输入锁屏密码；macOS 若问「允许配件连接」，选允许。
2. 打开 Pinky：「添加手机 › iPhone」。
3. **开发者模式**：Pinky 会让 iPhone 的「设置 › 隐私与安全性 › 开发者模式」出现。打开它，手机会重启，重启后点「打开」确认。这一步必须由你在手机上完成。
4. **开发者镜像**：Pinky 不含镜像。没有 Xcode 时，界面上会提供第三方镜像（Xcode 27.0 beta 4，`27A5228h`，约 32 MB，按 SHA-256 校验）的下载按钮；点它即可。也可以用脚本：

   ```sh
   sh scripts/local/install-ddi-mirror.sh
   ```

   脚本把镜像放到 `~/Library/Application Support/Pinky/DeveloperDiskImages/iOS_DDI-mirror`，Pinky 在 30 秒内自动发现，或重启 Pinky 让它立即扫描。

5. **挂载**：保持手机解锁。日志里会依次出现：

   ```
   iphone: mounting the developer disk image
   iphone: developer disk image ready  way=cryptex  took=2.4s
   device online  connection=usb
   ```

   镜像由 Apple 的签名服务器（gs.apple.com）针对这台手机现签，只有 Apple 签过的才能挂上。

## 4. 换成无线

- 前置：iOS 17.4 及以上；首次必须用线完成上面的步骤。
- 「设置 › 手机」里的「通过 Wi-Fi 使用 iPhone 和 iPad」保持开启（默认开）。
- 拔线后 Pinky 自动迁移到 Wi-Fi，日志出现 `listed over Wi-Fi` 与 `connection=wifi`；插回来自动切回 USB。
- 锁屏的手机在 Wi-Fi 上会被判为等待解锁，要用时先解锁。
- 十几秒仍不出现时，在 Pinky 的设备检查页点「重启设备服务」（usbmuxd）。

iPhone 的 Tailscale 远程尚未支持，离开同一网络只能带线。

## 5. 接入 Claude Code

```sh
claude mcp add --scope user pinky -- pinkyctl mcp
```

新开一个会话，`mcp__pinky__*` 工具就会加载。也可以用「设置 › 智能体」里的一键连接，它会同时把 `pinky` skill 复制到 `~/.claude/skills/pinky/SKILL.md`。

第一次连接时 Pinky 会询问是否允许这个 agent，并让你选择范围：

- **只读**：只能看，会触发审批的动作一律拒绝，输入只允许进搜索框；
- **全部/指定 App**：按你给的范围执行，支付、消息等仍按「设置 › 安全」的规则弹卡片。

## 6. 用的时候注意

- `phone_connect` 的任务名会显示在 Pinky 里，写人能看懂的一句话。
- App 已经在前台时，`phone_launch` 会返回「no change」，先 `phone_observe` 再操作。
- 每次动作后元素编号（`ref`）会变，按最新一屏解析后再点。
- 串流期间 iOS 会告知 App「屏幕正在被共享」：BOC IM、DBS、招商银行这类会拒绝运行，只能改用 WebDriverAgent 助手（需要完整 Xcode 编译安装），或让 agent 用 `phone_handoff` 交给你。
- 串流期间相机和麦克风对 App 不可用，扫码会失败。

## 7. 卸载

```sh
pinkyctl quit
claude mcp remove pinky            # 如果加过
rm -rf ~/.claude/skills/pinky
rm -rf "$HOME/Library/Application Support/Pinky"
brew uninstall --cask pinky
brew untap diygod/tap
```
