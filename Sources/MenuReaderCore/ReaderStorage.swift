import Foundation

public enum ReaderStorage {
  private static let libraryKey = UserDefaultsKey.library

  public static func loadLibrary(defaults: UserDefaults = .standard) -> ReaderLibrary {
    guard
      let data = defaults.data(forKey: libraryKey),
      let library = try? JSONDecoder().decode(ReaderLibrary.self, from: data)
    else {
      return ReaderLibrary(books: [], currentBookIndex: 0)
    }

    let existingBooks = library.books.filter {
      FileManager.default.fileExists(atPath: $0.path)
    }
    let boundedIndex = min(
      max(library.currentBookIndex, 0),
      max(existingBooks.count - 1, 0)
    )
    return ReaderLibrary(books: existingBooks, currentBookIndex: boundedIndex)
  }

  public static func saveLibrary(
    _ library: ReaderLibrary,
    defaults: UserDefaults = .standard
  ) {
    do {
      let data = try JSONEncoder().encode(library)
      defaults.set(data, forKey: libraryKey)
    } catch {
      print("[MenuReader] Failed to save library: \(error.localizedDescription)")
    }
  }
}
