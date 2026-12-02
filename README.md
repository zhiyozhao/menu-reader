<p align="center"><img src="docs/assets/icon.png" width="96" height="96" alt="MenuReader icon"></p>
<h1 align="center">MenuReader</h1>
<p align="center">A quiet place to read in the macOS menu bar.</p>
<p align="center">English · <a href="README.zh-CN.md">简体中文</a></p>
<p align="center"><img src="docs/assets/menu-bar-center@2x.png" width="720" alt="A page of synthetic text centered in the macOS menu bar"></p>

MenuReader shows one page at a time in the menu bar. Read a TXT novel without opening another window; use the book icon when you need a command.

## Install

MenuReader requires macOS 13 or later and supports Apple silicon and Intel Macs.

### Homebrew

```sh
brew install --cask zhiyozhao/tap/menureader
```

Open MenuReader from Applications. Its book icon appears in the menu bar.

### Download the DMG

1. Download [MenuReader-1.0.dmg](https://github.com/zhiyozhao/menu-reader/releases/download/v1.0/MenuReader-1.0.dmg).
2. Open the DMG and drag MenuReader into Applications.
3. Open it from Applications. This build is signed with DEV X and is not notarized. If macOS blocks the first launch, try opening it once, then choose **System Settings → Privacy & Security → Open Anyway**. You can also Control-click the app and choose **Open**.

## Start reading

1. Click the book icon and choose **Library → Add…**.
2. Select one or more TXT files. Duplicate paths are ignored.
3. The first book opens at page one. A filled book icon means the reader is visible; an outlined icon means it is hidden or empty.

English and Chinese text are supported. Files are read as UTF-8 with a GB18030 fallback. The UI follows the system language; Traditional Chinese locales such as `zh-TW` and `zh-HK` also fall back to Simplified Chinese, while an explicit `zh-Hant` preference falls back to English.

## Everyday controls

- **Left-click the page line** to hide it.
- **Right-click the page line** for the menu.
- **Scroll down/up** for the next/previous page. One trackpad gesture, including momentum, turns at most one page; a traditional mouse wheel has a 250 ms cooldown.
- Pages do not wrap. Manual paging pauses automatic paging, and automatic paging stops at the last page. Previous and next books still wrap.

The menu includes hide/show, automatic paging, library, page size, page interval, screen selection, Open at Login, Settings, and Quit. On multiple displays, the menu and settings show a checkmark for every screen where the page is visible. Selecting every screen returns to All Displays.

## Global shortcuts

| Command | Default |
| --- | --- |
| Hide / Show | `⌃⌥O` |
| Auto-Page | `⌃⌥P` |
| Previous page | `⌃⌥H` |
| Next page | `⌃⌥L` |
| Previous book | `⌃⌥K` |
| Next book | `⌃⌥J` |

Change them in **Settings**. Settings uses `⌘,`, and Quit uses `⌘Q`.

## Library and settings

The settings window has **Settings** and **Library**:

- **Settings**: Open at Login, Page Size, Page Interval, screens, and all six shortcut recorders.
- **Library**: current page/total pages, switching, adding, and deleting. Deleting removes only the library entry, never the TXT file.

If a file cannot be read, the page line explains the problem and the current book shows a warning. Open **Library → Manage…** to remove a missing book.

On displays without a notch, text is centered in the top menu-bar row. On notched displays, it sits immediately below the camera safe area so it is not obscured.

## License

MIT License. Documentation icon and preview are code-rendered; the sample text is synthetic.
