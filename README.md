# MenuReader

[简体中文](README.zh-CN.md)

MenuReader is a small macOS menu-bar TXT reader. Your current page appears as a single line centered in the menu bar, while the book icon on the right opens every command.

## Read a book

1. Click the book icon and choose **Library → Add…**.
2. Select one or more TXT files. Duplicate paths are ignored.
3. The first book opens at page one. A filled book icon means the reader is visible; an outlined icon means it is hidden or empty.

English and Chinese text are supported. Files are read as UTF-8 with a GB18030 fallback. The UI follows the system language; Traditional Chinese locales such as `zh-TW` and `zh-HK` also fall back to Simplified Chinese, while an explicit `zh-Hant` preference falls back to English.

## Reading controls

- **Left-click the page line** to hide it. There is no hover banner.
- **Right-click the page line** to open the main menu.
- **Scroll down/up** to turn to the next/previous page. One trackpad gesture, including momentum, turns at most one page; a traditional mouse wheel has a 250 ms cooldown.
- The reader does not take keyboard focus and cannot be dragged.

Pages do not wrap. Previous is disabled on page one, and Next is disabled on the last page. Manual paging pauses automatic paging, which also stops when it reaches the last page. Books still wrap when you choose Previous or Next in the Library submenu.

## Compact menu

- Hide / Show and Auto-Page (checked while running).
- Previous / Next page.
- Library: books, Previous / Next book, Add…, and Manage….
- Page Size and Page Interval; the selected value is checked in the submenu.
- Screens (only with multiple displays), with Main Display as the default and All Displays as an explicit option.
- Open at Login, Settings…, and Quit.

## Global shortcuts

Customize these in **Settings**. The menu displays your recorded combinations.

| Command | Default |
| --- | --- |
| Hide / Show | `⌃⌥O` |
| Auto-Page | `⌃⌥P` |
| Previous page | `⌃⌥H` |
| Next page | `⌃⌥L` |
| Previous book | `⌃⌥K` |
| Next book | `⌃⌥J` |

Settings uses `⌘,`, and Quit uses `⌘Q`.

## Settings and library

The settings window has only **Settings** and **Library**:

- **Settings**: Open at Login, Page Size, Page Interval, screen selection, and all six shortcut recorders.
- **Library**: current page/total pages, switching, adding, and deleting. Deleting removes only the library entry, never the TXT file.

If a file cannot be read, the page line explains the problem and the current book shows a warning in the menu. Open **Library → Manage…** to remove a missing book.

On displays without a notch, text is centered in the top menu-bar row. On notched displays, it sits immediately below the camera safe area so it is not obscured.

## Install and build

Requires macOS 13 or later. The release uses a native XcodeGen app target and builds Universal binaries (arm64 + x86_64):

```sh
./build.sh
Scripts/release.sh
```

Outputs are `.build/MenuReader.app` and `Artifacts/MenuReader-1.0.dmg`. The local DMG is signed with DEV X and is not notarized. If macOS blocks the first launch, choose **System Settings → Privacy & Security → Open Anyway**.

Run all non-GUI checks:

```sh
make check
```

See [中文说明](README.zh-CN.md) and [`docs/FEATURES.md`](docs/FEATURES.md).

## License

MIT License
