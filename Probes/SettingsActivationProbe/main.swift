import AppKit

private enum ProbeMode: String {
  case reproduce
  case verify
}

@MainActor
private final class ProbeDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private let mode: ProbeMode
  private var statusItem: NSStatusItem?
  private var window: NSWindow?

  init(mode: ProbeMode) {
    self.mode = mode
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItem.button?.title = "MR Probe"
    let menu = NSMenu()
    menu.addItem(withTitle: "Open Settings", action: #selector(showWindow), keyEquivalent: "")
    menu.addItem(withTitle: "Close Settings", action: #selector(closeWindow), keyEquivalent: "")
    menu.addItem(.separator())
    menu.addItem(withTitle: "Quit", action: #selector(quit), keyEquivalent: "q")
    statusItem.menu = menu
    self.statusItem = statusItem
    showWindow()
  }

  @objc private func showWindow() {
    if window == nil {
      let label = NSTextField(
        labelWithString:
          "Settings activation probe\n\nClose me, activate another app, then choose Open Settings.")
      label.alignment = .center
      label.font = .systemFont(ofSize: 15)
      let newWindow = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 480, height: 240),
        styleMask: [.titled, .closable],
        backing: .buffered,
        defer: false
      )
      newWindow.title = "MR Probe · \(mode.rawValue)"
      newWindow.contentView = label
      newWindow.center()
      newWindow.level = .normal
      newWindow.collectionBehavior = [.moveToActiveSpace]
      newWindow.isReleasedWhenClosed = false
      newWindow.delegate = self
      window = newWindow
    }

    _ = NSApp.setActivationPolicy(.accessory)
    window?.makeKeyAndOrderFront(nil)
    if mode == .reproduce, #available(macOS 14.0, *) {
      NSApp.activate()
    } else {
      NSApp.activate(ignoringOtherApps: true)
    }
  }

  @objc private func closeWindow() {
    window?.close()
  }

  @objc private func quit() {
    NSApp.terminate(nil)
  }

  nonisolated func windowWillClose(_ notification: Notification) {
    guard mode == .reproduce else { return }
    Task { @MainActor in
      _ = NSApp.setActivationPolicy(.prohibited)
    }
  }
}

guard let mode = ProbeMode(rawValue: CommandLine.arguments.dropFirst().first ?? "") else {
  fatalError("Usage: SettingsActivationProbe --reproduce | --verify")
}
let app = NSApplication.shared
let delegate = ProbeDelegate(mode: mode)
app.delegate = delegate
app.run()
