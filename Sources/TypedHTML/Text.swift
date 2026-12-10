/// A `String` is text, escaped where it is written: `P(children: ["Read ", A(…), "."])` (decision 41).
extension String: Phrasing {
  public func render(into writer: inout HTMLWriter) {
    writer.text(self)
  }
}

/// Traps, naming the line of the element that takes them, on `Words` among its children that are empty (decision
/// 42); a `String` child may be empty, as text that is no name.
func checkWords<Children: Sequence>(_ children: Children, at site: CallSite) {
  for child in children {
    if let words = child as? Words {
      words.check(at: site)
    }
  }
}

/// Gone at stage 10 (decision 41): a `String` is text itself, so `Text("x")` was a second way to write `"x"`. Kept
/// unavailable, and phrasing so the compiler reports it unavailable before any conversion, so a call written from
/// habit names its fix.
@available(*, unavailable, message: "a String is text: write \"x\" where Text(\"x\") stood")
public struct Text: Phrasing {
  public init(_ value: String) {}

  public func render(into writer: inout HTMLWriter) {}
}
