/// Decision 41.
extension String: Phrasing {
  public func render(into writer: inout HTMLWriter) {
    writer.text(self)
  }
}

/// A `String` child may be empty: only `Words` names something (decision 42).
func checkWords<Children: Sequence>(_ children: Children, at site: CallSite) {
  for child in children {
    if let words = child as? Words {
      words.check(at: site)
    }
  }
}

/// Phrasing, so the compiler reports it unavailable before trying a conversion (decision 41).
@available(*, unavailable, message: "a String is text: write \"x\" where Text(\"x\") stood")
public struct Text: Phrasing {
  public init(_ value: String) {}

  public func render(into writer: inout HTMLWriter) {}
}
