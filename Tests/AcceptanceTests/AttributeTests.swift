import Testing
import TypedHTML

@Test func theGlobalAttributesOfStage4FollowDirInTheInitsOrder() {
  #expect(
    Div(
      autocapitalize: .words, autofocus: true, contenteditable: .plaintextOnly, draggable: false,
      enterkeyhint: .send, inert: true, inputmode: .numeric, nonce: "n0", popover: .manual,
      spellcheck: true, translate: false, children: []
    ).render()
      == #"<div autocapitalize="words" autofocus contenteditable="plaintext-only" draggable="false" enterkeyhint="send" inert inputmode="numeric" nonce="n0" popover="manual" spellcheck="true" translate="no"></div>"#
  )
}

@Test func aKeywordPairOfOnAndOffIsABoolWrittenAsItsKeyword() {
  #expect(
    Input(autocorrect: false, spellcheck: false).render()
      == #"<input autocorrect="off" spellcheck="false">"#)
  #expect(Div(autocorrect: true, children: []).render() == #"<div autocorrect="on"></div>"#)
  #expect(
    Form(autocomplete: false, children: []).render() == #"<form autocomplete="off"></form>"#)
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
        Attribute(name: "hx-ext", value: "sse"), Attribute(name: "x-cloak", value: nil),
      ],
      children: []
    ).render()
      == #"<div id="row" data-plan="pro &amp; co" hx-ext="sse" x-cloak></div>"#)
}

@Test func styleGoesThroughAttributesAsNoParameterTypesIt() {
  #expect(
    Span(attributes: [Attribute(name: "style", value: "--progress: 40%")], children: []).render()
      == #"<span style="--progress: 40%"></span>"#)
}

// Decision 38.
@Test func anAttributeNotEmittedGoesThroughAttributes() {
  #expect(
    Form(
      action: "/search", attributes: [Attribute(name: "novalidate", value: nil)], children: []
    ).render() == #"<form action="/search" novalidate></form>"#)
  #expect(
    Td(attributes: [Attribute(name: "headers", value: "month")], children: []).render()
      == #"<td headers="month"></td>"#)
}

// An exit test's trap names its `#expect` line: the macro moves the body into a function of its own (decision 32).
@Test func anAttributeTheElementTypesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = A(href: "/", attributes: [Attribute(name: "href", value: "/other")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("A's attributes give href, which TypedHTML decides for A: pass it as href:\n"),
    "stderr: \(stderr)")
}

@Test func aGlobalAttributeThroughAttributesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "title", value: "x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Div's attributes give title, which TypedHTML decides for Div: pass it as title:\n"),
    "stderr: \(stderr)")
}

@Test func anARIAAttributeThroughAttributesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "aria-label", value: "x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as role: or aria:"), "stderr: \(stderr)")
}

@Test func aTypedHtmxAttributeThroughAttributesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "hx-get", value: "/x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as hx:"), "stderr: \(stderr)")
}

@Test func anEventHandlerThroughAttributesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Button(attributes: [Attribute(name: "onclick", value: "go()")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("an event handler"), "stderr: \(stderr)")
}

@Test func aDataAttributeThroughAttributesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "data-plan", value: "pro")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as dataset:"), "stderr: \(stderr)")
}

@Test func anAttributeGivenTwiceTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(
      attributes: [Attribute(name: "x-data", value: "{}"), Attribute(name: "x-data", value: "{}")],
      children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("x-data twice"), "stderr: \(stderr)")
}

@Test func anAttributeNameWithACapitalTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Attribute(name: "xData", value: nil)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("write it as \"xdata\""), "stderr: \(stderr)")
}

@Test func aDataNameWithACapitalTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = DataAttribute(name: "userId", value: "7")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("give the part after data-"), "stderr: \(stderr)")
}

@Test func aDataNameHtmxReadsAsATypedAttributeTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(dataset: [DataAttribute(name: "hx-post", value: "/x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("which htmx reads as hx-post"), "stderr: \(stderr)")
}

@Test func anHtmxEventHandlerThroughAttributesTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Button(attributes: [Attribute(name: "hx-on:click", value: "go()")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  // Hx takes no hx-on*, so the fix is a Script file alone, with the listener it adds.
  #expect(
    stderr.contains(
      "Button's attributes give hx-on:click, an event handler, which runs inline script: use a Script file, which adds the listener: addEventListener(\"click\", …)\n"
    ),
    "stderr: \(stderr)")
}

@Test func anAttributeTheElementLeavesOutByADecisionTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Option(attributes: [Attribute(name: "label", value: "x")], text: "x")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Option's attributes give label, which TypedHTML decides for Option: the option's text is its label: give it as text:\n"
    ), "stderr: \(stderr)")
}

@Test func anAttributeWhoseParameterLabelDiffersTrapsNamingTheLabel() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Meta(content: "30", attributes: [Attribute(name: "http-equiv", value: "refresh")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Meta's attributes give http-equiv, which TypedHTML decides for Meta: pass it as httpEquiv:\n"
    ),
    "stderr: \(stderr)")
}

@Test func aGlobalAttributeTheTypeLeavesOutTrapsNamingWhereItGoes() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Head(attributes: [Attribute(name: "title", value: "x")], title: "Home", children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Head's attributes give title, which TypedHTML decides for Head: it would read as the page's title: give that as Head(title:)\n"
    ), "stderr: \(stderr)")
}

@Test func anUntypedHtmxAttributeGoesThroughAttributes() {
  #expect(
    Div(attributes: [Attribute(name: "hx-ext", value: "sse")], children: []).render()
      == #"<div hx-ext="sse"></div>"#)
}

@Test func aClassReadsAsItsName() {
  // A kit reads it to refuse a page's class in its own namespace.
  let page: [Class] = ["card", "cui-btn"]
  #expect(page.map(\.name).filter { $0.hasPrefix("cui-") } == ["cui-btn"])
}

@Test func aLanguageTagIsWrittenAsGivenFromALiteralOrAnInterpolation() {
  let region = "TW"
  #expect(
    Span(lang: "zh-Hant-\(region)", children: ["你好"]).render()
      == #"<span lang="zh-Hant-TW">你好</span>"#)
  #expect(
    Document(lang: "en", head: Head(title: "x"), body: Body()).render()
      == #"<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>x</title></head><body></body></html>"#
  )
}

@Test func everyWellFormedShapeOfALanguageTagIsTaken() {
  let tags: [LanguageTag] = ["de", "es-419", "sgn-BE-FR", "x-private", "i-klingon", "en-GB-oed"]
  #expect(
    tags.map { Span(lang: $0, children: []).render() } == [
      #"<span lang="de"></span>"#, #"<span lang="es-419"></span>"#,
      #"<span lang="sgn-BE-FR"></span>"#, #"<span lang="x-private"></span>"#,
      #"<span lang="i-klingon"></span>"#, #"<span lang="en-GB-oed"></span>"#,
    ])
}

@Test func anEmptyLanguageTagTrapsAtTheDocument() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Document(lang: "", head: Head(title: "x"), body: Body())
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      #"LanguageTag "": a language tag is BCP 47's: subtags of 1 to 8 ASCII letters or digits joined by "-", the first of letters, such as "en" or "zh-Hant-TW""#
    ), "stderr: \(stderr)")
}

@Test func aMalformedLanguageTagTrapsAtTheElement() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = P(lang: "en_US", children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains(#"LanguageTag "en_US": a language tag is BCP 47's"#), "stderr: \(stderr)")
}

@Test func aKitExtendsThePagesIDWithoutReadingIt() {
  let email: ID = "email"
  let error = email.extended(by: "-error")
  let field = Div(children: [
    Input(name: "email", id: email, aria: ARIA(describedby: [error])),
    P(id: error, children: ["Required"]),
  ])
  #expect(
    field.render()
      == #"<div><input name="email" id="email" aria-describedby="email-error"><p id="email-error">Required</p></div>"#
  )
  #expect(field.check().isEmpty)
  #expect(email.extended(by: "-option-\(2)") == "email-option-2")
}

@Test func anIDExtendedFromAnEmptyIDTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let page: ID = ""
    _ = page.extended(by: "-help")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("ID \"\": an id is one token"), "stderr: \(stderr)")
}

@Test func anIDExtendedByASuffixWithASpaceTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let page: ID = "email"
    _ = page.extended(by: " help")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("ID \" help\": an id is one token"), "stderr: \(stderr)")
}

@Test func aDataNameStartingWithDataTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = DataAttribute(name: "data-id", value: "7")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("give the part after data-"), "stderr: \(stderr)")
}

@Test func aDataNameHtmxReadsAsAnEventHandlerTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(dataset: [DataAttribute(name: "hx-on-click", value: "x")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  // Hx takes no hx-on*, so the fix is a Script file, not hx:.
  #expect(
    stderr.contains(
      "Div's dataset gives data-hx-on-click, which htmx reads as hx-on-click, an event handler, which runs inline script: use a Script file, which adds the listener: addEventListener(\"click\", …)\n"
    ),
    "stderr: \(stderr)")
}

@Test func aLanguageSubtagOfEightCharactersIsTaken() {
  #expect(
    Span(lang: "en-x-private1", children: []).render() == #"<span lang="en-x-private1"></span>"#,
    "a subtag holds 1 to 8 characters")
}

/// An element ARIA in HTML allows no aria-* takes no `hx:` either, so an htmx name's trap does not send the caller
/// to it.
@Test func anHtmxNameOnAnElementWithoutHxTrapsWithoutNamingHx() async {
  let expectLine = #line + 1
  let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = Col(attributes: [Attribute(name: "hx-get", value: "/x")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("AcceptanceTests/AttributeTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("Col's attributes give hx-get, but Col takes no htmx attributes\n"),
    "stderr: \(stderr)")
}
