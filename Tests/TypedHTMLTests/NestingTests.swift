import Testing
import TypedHTML

/// Render and the page check recurse once per element: a debug build on a 512 KB test thread (decision 31) takes
/// 200 levels of both.
@Test func twoHundredNestedElementsRenderAndCheckInDebug() {
  var node: any Flow = Text("leaf")
  for _ in 0..<200 {
    node = Div(children: [node])
  }
  let html = node.render()
  #expect(html.hasPrefix(String(repeating: "<div>", count: 200) + "leaf"))
  #expect(html.hasSuffix("leaf" + String(repeating: "</div>", count: 200)))
  #expect(node.check().isEmpty)
}
