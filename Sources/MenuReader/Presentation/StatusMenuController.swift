import AppKit

@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
  let menu: NSMenu

  private let builder: MainMenuBuilder
  private let snapshot: () -> MainMenuSnapshot

  init(snapshot: @escaping () -> MainMenuSnapshot) {
    self.builder = MainMenuBuilder()
    self.snapshot = snapshot
    menu = builder.buildMenu(snapshot: snapshot())
    super.init()
    menu.delegate = self
  }

  init(
    builder: MainMenuBuilder,
    snapshot: @escaping () -> MainMenuSnapshot
  ) {
    self.builder = builder
    self.snapshot = snapshot
    menu = builder.buildMenu(snapshot: snapshot())
    super.init()
    menu.delegate = self
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    let items = builder.buildMenu(snapshot: snapshot()).items
    menu.removeAllItems()
    for item in items {
      menu.addItem(item)
    }
  }
}
