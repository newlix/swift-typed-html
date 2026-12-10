import Testing
@_spi(Raw) import TypedHTML

// Decision 35: a node writes the same bytes and the same refusals each time, as nothing a render or a check reads
// changes or comes from outside the node. In one process: a Set's or a Dictionary's order differs between processes
// (Swift seeds its hashing per process), which the exact outputs of the README test and the rendering tests hold.

/// A page breaking several rules, so its refusals are compared, not two empty lists.
private func refusedPage() -> Document {
  let missing: ID = "missing"
  return Document(
    lang: "en", head: Head(title: "Refused"),
    body: Body(children: [
      Main(children: [
        P(id: "twice", children: [Text("One")]),
        P(id: "twice", children: [Text("Two")]),
        Label(for: missing, children: [Text("Name")]),
        A(href: "/x", children: [Button(type: .button, children: [Text("Go")])]),
        Raw(reason: "a vendor's widget", html: "<div class=\"widget\"></div>"),
      ])
    ]))
}

@Test func everyPageRendersTheSameBytesTwice() {
  let pages: [any Node] = [
    largePage(), structuredPage(), interactivePage(), page, jobsPage(), refusedPage(),
  ]
  for node in pages {
    #expect(node.render() == node.render())
  }
}

@Test func everyPageIsCheckedTheSameTwice() {
  let pages: [any Node] = [
    largePage(), structuredPage(), interactivePage(), page, jobsPage(), refusedPage(),
  ]
  for node in pages {
    #expect(node.check() == node.check())
  }
  #expect(refusedPage().check().count >= 3)
}
