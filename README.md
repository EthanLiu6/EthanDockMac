# EthanDockMac

EthanDock 的 macOS 原生桌宠版本。Swift + AppKit + SwiftUI，菜单栏常驻，不使用 Electron/Node。

## 功能

- 透明悬浮窗、可拖动、50%–100% 缩放
- 全局键盘 / 鼠标监听，打字同步按键和表情
- 鼠标移动时眼睛、头、身体和小老鼠跟随；停止约 0.5 秒后爪子收回
- 专注、开心、微笑、张嘴等打字表情
- 眨眼、打盹、摇尾、东张西望、身体轻晃、打哈欠、微笑、星光粒子
- 6 种猫咪、5 种键盘主题
- 空闲小动作 / 光效粒子 / 暂停监听 / 开机启动
- 设置保存到 `UserDefaults`
- 单进程，无后台辅助进程

## 构建

在 Mac 上安装 Xcode Command Line Tools：

```bash
xcode-select --install
```

然后：

```bash
cd EthanDockMac
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open build/EthanDock.app
```

构建脚本会生成 `build/EthanDock.app`，包含 Info.plist、AppIcon.icns，并做 ad-hoc 签名。

要求：macOS 13+，Apple Silicon 或 Intel，无第三方依赖。

## 首次运行：权限

macOS 的全局键盘/鼠标监听必须授权，否则只能看到小猫，不能同步输入：

1. 启动 `EthanDock.app`
2. 打开 **系统设置 → 隐私与安全性 → 辅助功能**，把 `EthanDock` 加进去并打开
3. 打开 **系统设置 → 隐私与安全性 → 输入监控**，同样加入并打开
4. 完全退出 EthanDock，再重新打开

建议先拖到 `/Applications` 再授权。每次重新构建后，ad-hoc 签名可能变化，权限可能需要重新授权。

菜单栏有猫爪图标；`Cmd + Option + S` 也可以打开设置（需要辅助功能权限）。

## 设置

- 猫咪形象：燕尾服、午夜黑、麻薯白、虎斑橘、雾灰、三花
- 键盘主题：抹茶、奶油、午夜、樱花、海盐
- 桌宠大小：50%–100%
- 空闲小动作 / 光效粒子 / 暂停输入监听
- 开机自动启动（`SMAppService`）
- 辅助功能 / 输入监控权限状态与跳转按钮

## 分发

当前构建是 **ad-hoc 签名**：

- 首次打开可能被 Gatekeeper 拦截
- 对方需要右键 App → 打开，或在终端执行：
  ```bash
  xattr -dr com.apple.quarantine /path/to/EthanDock.app
  ```
- 每次重新构建后，macOS 可能把 App 当成新程序，需要重新授权

如果要正式分发，需要 Apple Developer ID、Hardened Runtime 和 Notarization；这些必须在 Mac 上完成。建议同时做 Universal Binary（Apple Silicon + Intel）。

## 构建验证

仓库包含 `.github/workflows/build.yml`。Push 到 GitHub 后，Actions 会用 macOS runner 执行：

- `swift build -c release`
- `scripts/build-app.sh`
- `plutil -lint Resources/Info.plist`

当前 Windows 环境没有 Swift / Xcode，无法直接验证 macOS 编译。Swift 源码已做语法解析检查；类型检查、权限和窗口行为需要在 Mac 或 GitHub Actions 上验证。若 Actions 报错，把构建日志发回来即可继续修。

## 已知限制

- 部分安全输入场景（密码框、受保护视频、部分游戏）会屏蔽全局事件。
- 重新签名或 macOS 更新后，TCC 权限可能需要重新授权。
- 点击穿透、全屏 Space 和启动登录需要在目标 Mac 上实测。
- 未做 App Store 版本；App Store 沙盒会限制全局事件监听，因此更适合直接分发签名 App。

## 项目结构

```
EthanDockMac/
├── Package.swift
├── Sources/EthanDock/
│   ├── AppMain.swift          AppKit 生命周期入口
│   ├── AppDelegate.swift    悬浮窗、设置窗口、菜单栏
│   ├── PetController.swift  输入监听、状态、计时器
│   ├── PetView.swift        猫咪、键盘、植物、时钟、粒子
│   ├── SettingsView.swift   SwiftUI 设置
│   ├── Models.swift         皮肤、主题、键位、粒子模型
│   └── Permissions.swift    辅助功能 / 输入监控
├── Resources/Info.plist
├── Resources/AppIcon.png
├── scripts/build-app.sh
└── .github/workflows/build.yml
```
