import Testing
@_spi(Raw) import TypedHTML

@Test func rawWritesItsHTMLUnescaped() {
  #expect(
    P(children: [
      "a < b ", Raw(reason: "a vendor's badge", html: "<x-badge>&nbsp;</x-badge>"),
    ])
    .render() == "<p>a &lt; b <x-badge>&nbsp;</x-badge></p>")
}

@Test func anInlineScriptWritesItsSourceUnescaped() {
  #expect(
    InlineScript(
      type: "application/ld+json", reason: "structured data for search engines",
      source: #"{"name": "A & B"}"#
    ).render() == #"<script type="application/ld+json">{"name": "A & B"}</script>"#)
}

@Test func aScriptFetchesItsSource() {
  #expect(
    Script(
      src: "/app.js", type: "module", async: true, crossorigin: .anonymous, integrity: "sha384-x"
    )
    .render()
      == #"<script src="/app.js" type="module" async crossorigin="anonymous" integrity="sha384-x"></script>"#
  )
}

@Test func aStyleWritesItsSourceUnescaped() {
  #expect(
    Style(attributes: [Attribute(name: "media", value: "print")], source: "a > b { color: #000 }")
      .render()
      == #"<style media="print">a > b { color: #000 }</style>"#)
}

@Test func aTemplateHoldsAnyNode() {
  #expect(
    Template(id: "row", children: [Tr(cells: [Td(children: ["x"])])]).render()
      == #"<template id="row"><tr><td>x</td></tr></template>"#)
}

@Test func aNoscriptHoldsFlowFallback() {
  #expect(
    Body(children: [Noscript(children: [P(children: ["Turn on JavaScript"])])]).render()
      == "<body><noscript><p>Turn on JavaScript</p></noscript></body>")
}

@Test func aRawWithAnEmptyReasonTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Raw(reason: " ", html: "<x-badge></x-badge>")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/RawTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("Words \" \" are empty or whitespace"), "stderr: \(stderr)")
}

@Test func anInlineScriptWithAnEmptyReasonTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = InlineScript(reason: "", source: "let s = 1")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/RawTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("Words \"\" are empty or whitespace"), "stderr: \(stderr)")
}

@Test func anInlineScriptGivenScriptsOwnAttributeTrapsNamingScript() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = InlineScript(
      attributes: [Attribute(name: "src", value: "/app.js")], reason: "test", source: "")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/RawTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "InlineScript's attributes give src, which TypedHTML decides for InlineScript: only Script takes it, as Script(src:)\n"
    ), "stderr: \(stderr)")
}

@Test func anInlineScriptHoldingAnEndTagInAnyCaseTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = InlineScript(reason: "test", source: "let s = '</SCRIPT>'")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/RawTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("holds \"</script\""), "stderr: \(stderr)")
}

@Test func anInlineScriptHoldingACommentOpenerTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = InlineScript(reason: "test", source: "let s = '<!--'")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/RawTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("holds \"<!--\""), "stderr: \(stderr)")
}

@Test func aStyleHoldingItsEndTagTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Style(source: "a::after { content: '</Style>' }")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/RawTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("holds \"</style\""), "stderr: \(stderr)")
}
