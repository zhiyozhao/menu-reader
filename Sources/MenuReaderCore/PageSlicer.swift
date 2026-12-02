import Foundation

public struct SlicedPage: Equatable, Sendable {
  public let text: String
  public let startOffset: Int
  public let endOffset: Int

  public init(text: String, startOffset: Int, endOffset: Int) {
    self.text = text
    self.startOffset = startOffset
    self.endOffset = endOffset
  }
}

public enum PageSlicer {
  public static let defaultPageSize = ReaderConstants.defaultPageSize

  private static let preferredBreakCharacters: Set<Character> = [
    "。", "！", "？", "；", "：", "，", "、", ".", ",", "!", "?", ";", ":", " ", "\n",
  ]

  private static let noStartCharacters: Set<Character> = [
    "。", "！", "？", "；", "：", "，", "、",
    ".", ",", "!", "?", ";", ":",
    "）", "」", "』", "》", "】", "〉",
    ")", "]", "}",
    "\u{201D}", "\u{2019}",
    "…",
  ]

  public static func slice(
    content: String,
    pageSize: Int = defaultPageSize
  ) -> [SlicedPage] {
    let effectivePageSize = max(pageSize, 1)
    let normalized = ReaderTextPipeline.normalize(content)
    let characters = Array(normalized)
    guard !characters.isEmpty else { return [] }

    var pages: [SlicedPage] = []
    var cursor = 0
    while cursor < characters.count {
      let hardEnd = min(cursor + effectivePageSize, characters.count)
      let sliceEnd = bestBreakIndex(in: characters, start: cursor, hardEnd: hardEnd)
      let rawPage = String(characters[cursor..<sliceEnd])
      let page = rawPage.trimmingCharacters(in: .whitespacesAndNewlines)
      if !page.isEmpty {
        pages.append(
          SlicedPage(text: page, startOffset: cursor, endOffset: sliceEnd)
        )
      }
      cursor = advanceCursor(after: sliceEnd, in: characters)
    }
    return pages
  }

  public static func pageIndex(
    forCharacterOffset offset: Int,
    in pages: [SlicedPage]
  ) -> Int {
    guard !pages.isEmpty else { return 0 }
    for (index, page) in pages.enumerated() {
      if offset <= page.startOffset || offset < page.endOffset {
        return index
      }
    }
    return pages.count - 1
  }

  private static func bestBreakIndex(
    in characters: [Character],
    start: Int,
    hardEnd: Int
  ) -> Int {
    guard hardEnd < characters.count else { return hardEnd }
    let searchStart = max(start + 1, hardEnd - ReaderConstants.breakSearchRange)
    let preferred = stride(from: hardEnd, through: searchStart, by: -1).first {
      preferredBreakCharacters.contains(characters[$0 - 1])
    }

    var end = preferred ?? hardEnd
    while end < characters.count, noStartCharacters.contains(characters[end]) {
      end += 1
    }
    return end
  }

  private static func advanceCursor(
    after index: Int,
    in characters: [Character]
  ) -> Int {
    var cursor = index
    while cursor < characters.count, characters[cursor].isWhitespace {
      cursor += 1
    }
    return cursor
  }
}
