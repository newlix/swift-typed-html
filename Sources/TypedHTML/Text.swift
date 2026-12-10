/// A `String` is text, escaped where it is written: `P(children: ["Read ", A(…), "."])` (decision 41).
extension String: Phrasing {
  public func render(into writer: inout HTMLWriter) {
    writer.text(self)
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
