import Foundation

public struct Book: Codable, Equatable, Identifiable, Sendable {
  public let id: UUID
  public let name: String
  public let path: String
  public var currentPage: Int
  public var totalPages: Int
  public var characterOffset: Int

  public init(
    id: UUID = UUID(),
    name: String,
    path: String,
    currentPage: Int = 0,
    totalPages: Int = 0,
    characterOffset: Int = 0
  ) {
    self.id = id
    self.name = name
    self.path = path
    self.currentPage = currentPage
    self.totalPages = totalPages
    self.characterOffset = characterOffset
  }
}

public struct ReaderLibrary: Codable, Equatable, Sendable {
  public var books: [Book]
  public var currentBookIndex: Int

  public init(books: [Book], currentBookIndex: Int) {
    self.books = books
    self.currentBookIndex = currentBookIndex
  }
}

public enum ReaderOptions {
  public static let pageSizes = [10, 20, 30, 40, 50, 60]
  public static let intervals = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
}
