<h1 align="center"><img src="docs/assets/icon.png" width="96" height="96" alt="MenuReader"></h1>

<p align="center">Read a novel in the menu bar.</p>
<p align="center">English · <a href="README.md">中文</a></p>
<p align="center"><img src="docs/assets/menu-bar-center@2x.png" width="720" alt="A synthetic page centered in the macOS menu bar"></p>

MenuReader puts a TXT novel in the middle of the macOS menu bar, one line at a time. Left-click the page to hide it, right-click for the menu, and scroll to turn pages.

## Install

Requires macOS 13 or later, on Apple silicon or Intel.

```sh
brew install --cask zhiyozhao/tap/menureader
```

Or download the DMG from [Releases](https://github.com/zhiyozhao/menu-reader/releases/latest)
and drag MenuReader into Applications. The app is DEV X signed and is not notarized
by Apple. If macOS blocks the first launch, attempt to open it, then choose
Open Anyway in System Settings → Privacy & Security.

## Start reading

Choose **Library → Add…** from the book icon and select a TXT file. English and Chinese novels are both welcome. Automatic paging stops at the last page; manual paging pauses it. Deleting a book never deletes its file.

## Shortcuts

| Command | Default |
| --- | --- |
| Hide / Show | `⌃⌥O` |
| Auto-Page | `⌃⌥P` |
| Previous page | `⌃⌥H` |
| Next page | `⌃⌥L` |
| Previous book | `⌃⌥K` |
| Next book | `⌃⌥J` |

Record your own combinations in Settings.

## Multiple displays

Use **Screens** to choose where the page appears, or select **All Displays**.

[Development](docs/DEVELOPMENT.md) · [Third-party licenses](docs/THIRD_PARTY.md) · MIT © zhiyozhao. Demo images are drawn with code using invented content.
