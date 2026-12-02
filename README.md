<h1 align="center"><img src="docs/assets/icon.png" width="96" height="96" alt="MenuReader"></h1>

<p align="center">在菜单栏里，慢慢读小说。</p>
<p align="center">中文 · <a href="README.en.md">English</a></p>
<p align="center"><img src="docs/assets/menu-bar-center@2x.png" width="720" alt="菜单栏正中显示一行虚构正文"></p>

MenuReader 把 TXT 小说放在菜单栏正中，一行一页地读。左键点正文隐藏，右键打开菜单，滚轮翻页。

## 安装

需要 macOS 13 或更高版本，支持 Apple 芯片和 Intel。

```sh
brew install --cask zhiyozhao/tap/menureader
```

也可以从 [Releases](https://github.com/zhiyozhao/menu-reader/releases/latest) 下载 DMG，
把 MenuReader 拖进「应用程序」。这是 DEV X 签名、未经 Apple 公证的版本；如果首次打开被拦住，
请在尝试打开后前往「系统设置 → 隐私与安全性」，选择「仍要打开」。

## 开始读

从菜单栏图标进入「书库 → 添加…」，选中 TXT 就能开始。中文和英文小说都可以。
自动翻页到末页会停下；手动翻页时，自动翻页会暂停。删除书籍不会删除文件。

## 快捷键

| 功能 | 默认快捷键 |
| --- | --- |
| 隐藏 / 显示 | `⌃⌥O` |
| 自动翻页 | `⌃⌥P` |
| 上一页 | `⌃⌥H` |
| 下一页 | `⌃⌥L` |
| 上一本 | `⌃⌥K` |
| 下一本 | `⌃⌥J` |

可以在「设置」中重新录制。

## 多屏

在「屏幕」里勾选要显示正文的屏幕，「所有屏幕」就是全部。

[开发](docs/DEVELOPMENT.md) · [第三方许可](docs/THIRD_PARTY.md) · MIT © zhiyozhao。演示图由代码绘制，文字均为虚构示例。
