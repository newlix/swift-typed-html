import Testing
import TypedHTML

@Test func aRequestWritesItsVerbAndURL() {
  #expect(
    Button(hx: Hx(request: .delete("/items/7")), children: []).render()
      == #"<button hx-delete="/items/7"></button>"#)
}

@Test func aTargetByIDIsWrittenAsAnEscapedCSSIDSelector() {
  #expect(
    Div(hx: Hx(request: .get("/a"), target: .id("1st.row")), children: []).render()
      == ##"<div hx-get="/a" hx-target="#\31 st\.row"></div>"##)
}

@Test func theExtendedSelectorsAreHtmxsWords() {
  #expect(
    Div(
      hx: Hx(
        target: .closest("tr"), indicator: [.inherit, .find(".spinner")],
        disabledElt: [.this], include: [.next("form input"), .previousSibling]),
      children: []
    ).render()
      == #"<div hx-target="closest tr" hx-indicator="inherit, find .spinner" hx-disabled-elt="this" hx-include="next form input, previous"></div>"#
  )
}

@Test func aSwapWritesItsStyleThenItsModifiers() {
  #expect(
    Div(
      hx: Hx(
        swap: HxSwap(
          .outerHTML, transition: true, swapDelay: .milliseconds(100), settleDelay: .seconds(1),
          scroll: .bottomOf("#log"), show: .noScroll, focusScroll: false)),
      children: []
    ).render()
      == #"<div hx-swap="outerHTML transition:true swap:100ms settle:1s scroll:#log:bottom show:none focus-scroll:false"></div>"#
  )
}

@Test func triggersAreCommaSeparatedWithTheirModifiers() {
  #expect(
    Input(
      name: "q",
      hx: Hx(
        request: .get("/search"),
        trigger: [
          HxTrigger(.input, changed: true, delay: .milliseconds(500)),
          HxTrigger(.custom("search-reset"), from: .element(.closest("form main"))),
          HxTrigger(.keyup, from: .document, queue: .noQueue), .every(.seconds(2)),
          .raw("click[ctrlKey]"),
        ])
    ).render()
      == #"<input name="q" hx-get="/search" hx-trigger="input changed delay:500ms, search-reset from:closest (form main), keyup from:document queue:none, every 2s, click[ctrlKey]">"#
  )
}

@Test func valsAndHeadersAreJSONInKeyOrder() {
  #expect(
    Button(
      hx: Hx(
        request: .post("/save"), vals: ["draft": "true", "a\"b": "line\nnext"],
        headers: ["X-CSRF": "t0k"]),
      children: []
    ).render()
      == #"<button hx-post="/save" hx-vals="{&quot;a\&quot;b&quot;:&quot;line\nnext&quot;,&quot;draft&quot;:&quot;true&quot;}" hx-headers="{&quot;X-CSRF&quot;:&quot;t0k&quot;}"></button>"#
  )
}

@Test func theRemainingAttributesWriteTheirValues() {
  #expect(
    Form(
      hx: Hx(
        select: "#result", confirm: "Delete it?", pushURL: .url("/done"), boost: false,
        params: .not(["secret", "token"]), sync: HxSync(.closest("form"), strategy: .queueLast)),
      children: []
    ).render()
      == ##"<form hx-select="#result" hx-confirm="Delete it?" hx-push-url="/done" hx-boost="false" hx-params="not secret,token" hx-sync="closest form:queue last"></form>"##
  )
}

@Test func aBodyBoostsItsLinks() {
  #expect(
    Body(hx: Hx(pushURL: .true, boost: true), children: []).render()
      == #"<body hx-push-url="true" hx-boost="true"></body>"#)
}

@Test func aCSSSelectorThatIsOneIDTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(target: .css("#list"))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("use .id(\"list\")"), "stderr: \(stderr)")
}

@Test func aCSSSelectorStartingWithAnHtmxKeywordTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(target: .css("closest tr"))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("use .closest"), "stderr: \(stderr)")
}

@Test func anInheritedTargetTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(target: .inherit)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("stands only in include"), "stderr: \(stderr)")
}

@Test func thisInAListOfDisabledElementsTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(disabledElt: [.this, .find("button")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("takes .this alone"), "stderr: \(stderr)")
}

@Test func aCustomEventWithASpaceTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxTrigger(.custom("item saved"))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("an event name holds no whitespace"), "stderr: \(stderr)")
}
