/// Text, escaped where it is written.
public struct Text: Phrasing {
  let value: String

  public init(_ value: String) {
    self.value = value
  }

  public func render(into writer: inout HTMLWriter) {
    writer.text(value)
  }
}
