import Testing
import TypedHTML

struct Greeting: PhrasingPart {
  let name: String

  var content: [any Phrasing] {
    [Text("Hello, "), Text(name)]
  }
}

@Test func textEscapesWhatWouldStartMarkup() {
  #expect(Text("a < b & c > d \"e\"").render() == "a &lt; b &amp; c &gt; d \"e\"")
}

@Test func textKeepsNonASCIIAsWritten() {
  #expect(Text("café — 日本").render() == "café — 日本")
}

@Test func anAbsentNodeWritesNothing() {
  let detail: String? = nil
  #expect(detail.map { Text($0) }.render() == "")
}

@Test func aPresentOptionalWritesItsNode() {
  let detail: String? = "x"
  #expect(detail.map { Text($0) }.render() == "x")
}

@Test func anArrayWritesItsNodesInOrder() {
  #expect(["a", "b", "c"].map { Text($0) }.render() == "abc")
}

@Test func aPartWritesItsContentEscaped() {
  #expect(Greeting(name: "<Ann>").render() == "Hello, &lt;Ann&gt;")
}
