# 本地接入笔记（中文）

这是 `quinnmacro/pinky` 这个 fork 追加的本地文档与脚本，记录在真实的 macOS + iPhone（iOS 27）环境里从零接通的完整过程、踩到的坑，以及 Windows 的安装路径。上游的构建、发布与代码规则不变，见仓库根目录的 `CLAUDE.md` 与 `docs/WORKING.md`。

## 这里有什么

| 文件 | 内容 |
| --- | --- |
| [macos.zh-CN.md](macos.zh-CN.md) | macOS 从安装到能用 iPhone 的完整步骤（无需 Xcode） |
| [windows.zh-CN.md](windows.zh-CN.md) | Windows 10/11 安装与 iPhone 接入 |
| [pitfalls.zh-CN.md](pitfalls.zh-CN.md) | 实际踩到的坑与处理办法 |
| `scripts/local/install-ddi-mirror.sh` | 按固定版本与 SHA-256 下载并组装 iOS 开发者镜像 |
| `scripts/local/pinky_mcp.py` | 从终端直接驱动 Pinky 的 MCP 服务（含审批重试） |

## 最短路径

```sh
# 1. 安装（macOS）
brew install --cask diygod/tap/pinky

# 2. 关掉用量统计（也可在「设置 › 隐私」里关）
mkdir -p "$HOME/Library/Application Support/Pinky"
printf '{\n  "UsageStats": false\n}\n' > "$HOME/Library/Application Support/Pinky/settings.json"

# 3. 没有 Xcode 时，先准备好开发者镜像
sh scripts/local/install-ddi-mirror.sh

# 4. 启动并接手机
open -a Pinky
#    iPhone 插线、解锁、点「信任」；「添加手机 › iPhone」按提示打开开发者模式
#    镜像挂载完成后手机变为在线

# 5. 接入 Claude Code
claude mcp add --scope user pinky -- pinkyctl mcp

# 6. 验证
pinkyctl devices
```

## 说明

- 文档里的菜单名用应用自己的叫法（「设置 › 手机」这种），与 `cmd/pinky/locales/zh-Hans.json` 保持一致。
- 这里的脚本是「人工操作的可复用版」：Pinky 界面里点一下就能完成同样的步骤，脚本用于无界面、批量或写文档时复现。
- 开发者镜像是 Apple 的软件、由第三方镜像站转载；Pinky 本身不托管也不分发它，界面里只在你点击下载时才取。脚本沿用同样的固定提交与校验和。
