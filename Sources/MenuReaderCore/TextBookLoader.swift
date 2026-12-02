import Foundation

public enum TextBookLoader {
  public static func loadText(from path: String) throws -> String {
    let url = URL(fileURLWithPath: path)
    if let text = try? String(contentsOf: url, encoding: .utf8) {
      return text
    }

    let encoding = String.Encoding(
      rawValue: CFStringConvertEncodingToNSStringEncoding(
        CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
      )
    )
    if let text = try? String(contentsOf: url, encoding: encoding) {
      return text
    }
    return try String(contentsOf: url, encoding: .utf8)
  }
}

public enum ReaderTextPipeline {
  public static func normalize(_ content: String) -> String {
    let unifiedLines =
      content
      .replacingOccurrences(of: "\r\n", with: "\n")
      .replacingOccurrences(of: "\r", with: "\n")
      .replacingOccurrences(of: "\t", with: " ")

    let paragraphs =
      unifiedLines
      .components(separatedBy: CharacterSet.newlines)
      .map { paragraph in
        paragraph
          .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
          .trimmingCharacters(in: .whitespaces)
      }
      .filter { !$0.isEmpty }

    return paragraphs.joined(separator: "\n")
  }

  public static func displayLine(_ content: String) -> String {
    content
      .replacingOccurrences(of: "\n", with: " ")
      .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
