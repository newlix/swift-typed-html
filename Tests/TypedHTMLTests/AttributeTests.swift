import Testing
import TypedHTML

@Test func theGlobalAttributesOfStage4FollowDirInTheInitsOrder() {
  #expect(
    Div(
      autocapitalize: .words, autofocus: true, contenteditable: .plaintextOnly, draggable: false,
      enterkeyhint: .send, inert: true, inputmode: .numeric, nonce: "n0", popover: .manual,
      spellcheck: true, translate: .no, children: []
    ).render()
      == #"<div autocapitalize="words" autofocus contenteditable="plaintext-only" draggable="false" enterkeyhint="send" inert inputmode="numeric" nonce="n0" popover="manual" spellcheck="true" translate="no"></div>"#
  )
}

@Test func aKeywordNoneIsWrittenFromItsNamedCase() {
  #expect(
    Video(preload: .noPreload, resource: .src("/a.mp4")).render()
      == #"<video preload="none" src="/a.mp4"></video>"#)
  #expect(Input(inputmode: .noInputmode).render() == #"<input inputmode="none">"#)
}

@Test func dataAttributesAndUntypedAttributesFollowTheTypedOnes() {
  #expect(
    Div(
      id: "row", dataset: [DataAttribute(name: "plan", value: "pro & co")],
      attributes: [
        Attribute(name: "hx-swap-oob", value: "true"), Attribute(name: "x-cloak", value: nil),
      ],
      children: []
    ).render()
      == #"<div id="row" data-plan="pro &amp; co" hx-swap-oob="true" x-cloak></div>"#)
}

@Test func styleGoesThroughAttributesAsNoParameterTypesIt() {
  #expect(
    Span(attributes: [Attribute(name: "style", value: "--progress: 40%")], children: []).render()
      == #"<span style="--progress: 40%"></span>"#)
}

// Decision 38: an attribute of the index TypedHTML does not emit is no parameter, so attributes: takes it.
@Test func anAttributeNotEmittedGoesThroughAttributes() {
  #expect(
    Form(
      action: "/search", attributes: [Attribute(name: "novalidate", value: nil)], children: []
    ).render() == #"<form action="/search" novalidate></form>"#)
  #expect(
    Td(attributes: [Attribute(name: "headers", value: "month")], children: []).render()
      == #"<td headers="month"></td>"#)
}

// An exit test's body is moved into a function of the macro's, so `#line` inside it is the `#expect` line: a trap's
// line in these tests is that one (decision 32).
@Test func anAttributeTheElementTypesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = A(href: "/", attributes: [Attribute(name: "href", value: "/other")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:54: "), "stderr: \(stderr)")
  #expect(stderr.contains("which TypedHTML decides for A"), "stderr: \(stderr)")
}

@Test func aGlobalAttributeThroughAttributesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "title", value: "x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:65: "), "stderr: \(stderr)")
  #expect(stderr.contains("which TypedHTML decides for Div"), "stderr: \(stderr)")
}

@Test func anARIAAttributeThroughAttributesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "aria-label", value: "x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:76: "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as role: or aria:"), "stderr: \(stderr)")
}

@Test func aTypedHtmxAttributeThroughAttributesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "hx-get", value: "/x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:87: "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as hx:"), "stderr: \(stderr)")
}

@Test func anEventHandlerThroughAttributesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Button(attributes: [Attribute(name: "onclick", value: "go()")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:98: "), "stderr: \(stderr)")
  #expect(stderr.contains("an event handler"), "stderr: \(stderr)")
}

@Test func aDataAttributeThroughAttributesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "data-plan", value: "pro")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:109: "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as dataset:"), "stderr: \(stderr)")
}

@Test func anAttributeGivenTwiceTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(
      attributes: [Attribute(name: "x-data", value: "{}"), Attribute(name: "x-data", value: "{}")],
      children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:120: "), "stderr: \(stderr)")
  #expect(stderr.contains("x-data twice"), "stderr: \(stderr)")
}

@Test func anAttributeNameWithACapitalTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Attribute(name: "xData", value: nil)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:133: "), "stderr: \(stderr)")
  #expect(stderr.contains("a name is lowercase"), "stderr: \(stderr)")
}

@Test func aDataNameWithACapitalTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = DataAttribute(name: "userId", value: "7")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:144: "), "stderr: \(stderr)")
  #expect(stderr.contains("give the part after data-"), "stderr: \(stderr)")
}

@Test func aDataNameHtmxReadsAsATypedAttributeTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(dataset: [DataAttribute(name: "hx-post", value: "/x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:155: "), "stderr: \(stderr)")
  #expect(stderr.contains("which htmx reads as hx-post"), "stderr: \(stderr)")
}

@Test func anHtmxEventHandlerThroughAttributesTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Button(attributes: [Attribute(name: "hx-on:click", value: "go()")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:166: "), "stderr: \(stderr)")
  #expect(stderr.contains("an event handler"), "stderr: \(stderr)")
}

@Test func anAttributeTheElementLeavesOutByADecisionTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Option(attributes: [Attribute(name: "label", value: "x")], text: "x")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/AttributeTests.swift:177: "), "stderr: \(stderr)")
  #expect(stderr.contains("which TypedHTML decides for Option"), "stderr: \(stderr)")
}

@Test func anUntypedHtmxAttributeGoesThroughAttributes() {
  #expect(
    Div(attributes: [Attribute(name: "hx-ext", value: "sse")], children: []).render()
      == #"<div hx-ext="sse"></div>"#)
}
