# 踩坑记录

按「现象 → 原因 → 处理」记录真实遇到过的问题。

## 1. 开发者镜像被 Apple 拒绝（status 94）

**现象**

```
iphone: mounting the developer disk image
  image="Xcode's image 17A400" dir=/Library/Developer/DeveloperDiskImages/iOS_DDI/Restore
iphone: Apple's signing server refused the developer disk image
  status 94: "This device isn't eligible for the requested build."
```

**原因**

机器上残留了一个旧镜像（iOS 17.1 时代，`17A400`）。Apple 只给最近的镜像签名，旧镜像会被签名服务器拒绝；iOS 27 也无法用旧镜像的 cryptex。

**处理**

用当前版本镜像，任选一种：

- 「添加手机 › iPhone」里点 **Download**（32 MB，第三方镜像，SHA-256 校验）；
- 或 `sh scripts/local/install-ddi-mirror.sh`；
- 或有 Xcode 的机器上复制 `/Library/Developer/DeveloperDiskImages/iOS_DDI` 过来。

Pinky 会把被拒的镜像记进 `DeveloperDiskImages/refused.json`，换上新镜像后自动重试。

## 2. 挂载失败：iPhone 锁着

**现象**：`could not mount the developer disk image ... err="the iPhone is locked" retry_in=3s`

**原因**：挂载需要手机解锁；锁屏时 CoreDevice 也拒绝。

**处理**：解锁并保持亮屏。Pinky 每 3 秒重试，解锁后会自动继续。

## 3. `phone_launch` 返回「no change」，拿不到元素

**现象**：

```
settled · Quinn's iPhone · no change
```

**原因**：App 已经在前台，没有界面变化，所以不返回屏幕。

**处理**：先 `phone_observe {}` 取当前屏，再解析元素。

## 4. 点了元素没反应 / 点错行

**现象**：点闹钟列表某行，结果只是切换了开关，或直接「no change」。

**原因**：`ref` 指向的是整行的 switch 元素，点它等于拨开关；另外每次动作后 `ref` 会重新编号。

**处理**：

- 要进入详情，点行左侧文字区域（用 `x, y` 坐标，例如 `{"x": 300, "y": 1407}`）；
- 每次动作后都用返回的新屏幕重新找 `ref`，不要复用旧编号。

## 5. 数字被读成中文读法

**现象**：八达通余额显示为 `港幣, 三點一`，不是 `3.1`。

**原因**：iOS 的无障碍标签把数字读成中文词（「三點一」），元素树取的是标签文本。

**处理**：用 OCR 交叉验证（同一屏的 `ocr "HKD 3.1"`），或在提示里让 agent 留意这种写法。

## 6. 银行／安全类 App 拒绝运行

**现象**：打开 BOC IM、DBS digibank、招商银行后 App 自己退出或警告，提示检测到屏幕录制。

**原因**：iOS 在串流时通过 `UIScreen.isCaptured` 等途径告诉 App「屏幕正在被共享」。金融类 App 会主动拒绝。

**处理**：

- 受支持的方案是 WebDriverAgent 助手（「iPhone 上的 Pinky」），它不共享屏幕；需要在装了完整 Xcode 的 Mac 上用 `pinkyctl helper install` 编译安装，签名会过期，需要重装；
- 没有 Xcode 时，让 agent `phone_handoff` 把手机交给你手动完成，或干脆不用 agent 操作这类 App。

## 7. 相机、麦克风、扫码不可用

**现象**：任务里打开相机是黑的，扫码失败。

**原因**：串流期间 iOS 不允许 App 使用摄像头和麦克风。

**处理**：这类操作交给人工（`phone_handoff`），或改用助手连接。

## 8. 拔线后 Wi-Fi 连接迟迟不出现

**现象**：拔线后 `pinkyctl devices` 显示离线，日志 `usbmuxd lost the phone on Wi-Fi; it is on the network`。

**原因**：usbmuxd 还没把这台手机列到网络列表里。

**处理**：在 Pinky 的设备检查里点「重启设备服务」，通常十几秒内恢复：

```
iphone: restarting usbmuxd at the person's request
iphone: listed over Wi-Fi
device online  connection=wifi
```

## 9. Wi-Fi 上手机一锁屏就「不可用」

**现象**：`needs_setup`，提示解锁。

**原因**：锁屏的 iPhone 在 Wi-Fi 上会被睡眠/断开，Pinky 不会去唤醒它。

**处理**：解锁即可；长任务建议插线。

## 10. 用量统计默认开启

**现象**：`telemetry.json` 出现 `app.starts` 等计数。

**原因**：默认开启匿名统计（每天最多一次，后端为作者的 Cloudflare Worker，数据会留存）。

**处理**：`settings.json` 写 `{"UsageStats": false}`，或在「设置 › 隐私」关闭，或 `DO_NOT_TRACK=1`。关闭会清空未上报的计数。

## 11. 微信等 App 的反自动化

**现象**：能用，但不确定是否安全。

**原因**：微信、抖音、小红书会观察无障碍与自动化行为。

**处理**：偶尔点几下没问题，不要批量、高频操作；相关风险自行判断。

## 12. 磁盘不够时不要装 Xcode

**现象**：想用助手连接解决银行 App，发现需要 Xcode（约 30–40 GB）。

**处理**：先确认是否真的需要——iOS 27 的主路径（CoreDevice）不需要 Xcode，只要 32 MB 镜像。只有「银行类 App 自动操作」和「iOS 17.4–26 的完整能力」才需要助手。

## 13. 首次连接 agent 要批准

**现象**：`phone_connect` 返回 `approval_pending`。

**原因**：新 agent 第一次连接需要你在 Pinky 里允许，并选择范围。

**处理**：在 Pinky 里点允许；脚本可带 `approval_id` 重试（`scripts/local/pinky_mcp.py` 已处理）。只读任务建议 `read_only: true`，任何会触发审批的动作会被直接拒绝。

## 14. 源码构建没有自动更新

**现象**：`pinkyctl --version` 显示 `0.0.0-dev`。

**原因**：`make app` 的构建不写发布版本号，Pinky 因此不检查更新。

**处理**：这是预期的。要跟随上游更新，`git fetch upstream && git rebase upstream/main` 后重新 `make app`。
