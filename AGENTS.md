# AGENTS.md - MenuReader

## 项目概述

MenuReader 是 macOS 菜单栏 TXT 阅读器。正文以菜单栏高度显示在屏幕上方居中；刘海屏显示在安全区下沿。App 使用 SwiftUI + AppKit，发布包由 XcodeGen 生成原生 Xcode App target，SwiftPM 负责 Core 与测试。

## 目录

- `Sources/MenuReaderCore/`：Foundation/CoreGraphics 纯逻辑、数据模型、分页、存储和交互算法。
- `Sources/MenuReader/App/`：应用生命周期和 `ReaderStore`。
- `Sources/MenuReader/Presentation/`：AppKit/SwiftUI 菜单、正文窗口和设置窗口。
- `Sources/MenuReader/Services/`：六个全局快捷键。
- `Sources/MenuReader/Support/`：L10n 等 App 支撑代码。
- `Sources/MenuReader/Resources/Localizable.xcstrings`：English / 简体中文，其他语言回退 English。
- `Tests/MenuReaderCoreTests/`：Core 纯逻辑测试。
- `Tests/MenuReaderTests/`：AppKit、兼容、激活和离屏测试。
- `Fixtures/Books/`：由 `Scripts/generate-fixtures.py` 生成的合成书籍。
- `Probes/SettingsActivationProbe/`：只在用户明确授权后手动运行的桌面激活验证，不属于 App。

## 常用命令

```bash
make format       # 格式化并更新派生 fixture
make check        # lint、资源检查、SwiftPM 测试、Universal unsigned Xcode build
make test         # 全部非 GUI 测试
make release      # 中性路径 Universal build、DEV X 签名、DMG
```

`make check` 和 `make release` 需要完整 Xcode 与 XcodeGen 2.48+。所有新产物只写入 `.build/` 或 `Artifacts/`；不得删除或覆盖用户旧的 `build/`。

离屏截图（不启动 App）：

```bash
MENUREADER_SCREENSHOT_DIR=/absolute/output/path swift test --filter ScreenshotTests
```

`Probes/SettingsActivationProbe/build.sh` 只负责编译；运行 probe 会在桌面打开窗口，必须先取得用户授权，不能加入自动测试或 CI。

## 数据兼容硬约束

- bundle id 保持 `com.zhiyozhao.menureader`。
- 不修改 `reader.library`、`reader.launchAtLogin`、`reader.pageSize`、`reader.pageInterval`、`reader.selectedScreenIDs` 和六个 `KeyboardShortcuts_*` 的 key 或数据格式。
- `reader.displayMode=right` 只读取为居中，不写迁移代码，不回写旧值。
- 测试使用随机独立 defaults suite 和合成 fixture，禁止读取用户真实 domain。
- `Book` / `ReaderLibrary` 的 Codable 字段和字符偏移语义必须保持兼容。

## 交互约束

- 菜单栏图标左键和右键打开同一完整菜单；不直接切换显隐。
- 正文整行左键隐藏，右键打开主菜单，滚轮/触控板一次手势最多翻一页。
- 手动翻页暂停自动翻页；页面不循环，自动翻页到末页停止；书籍仍循环。
- 多屏默认主显示器，至少保留一块；「所有屏幕」显式持久化。
- 设置窗口只有「设置」「书库」两部分，整个生命周期保持 `.accessory`；用户主动打开时集中激活，不永久 floating。
- 不启动 GUI 做自动化测试。菜单和 SwiftUI 预览只能离屏渲染。

## 代码规范

- Core 不 import AppKit，不读取全局 defaults，不创建窗口或注册快捷键。
- App 代码使用英文语义标识，UI 文案必须经过 L10n；不得重新硬编码中文。
- 使用 `swift format`，两空格缩进，100 列。提交前运行 `make check`。
- 保留首末页、滚动防连翻、菜单禁用规则和数据兼容的变异测试。
