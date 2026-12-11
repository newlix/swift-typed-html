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

@Test func eachRequestVerbWritesItsOwnAttribute() {
  let requests: [HxRequest] = [.get("/a"), .post("/a"), .put("/a"), .patch("/a"), .delete("/a")]
  #expect(
    requests.map { Div(hx: Hx(request: $0), children: []).render() } == [
      #"<div hx-get="/a"></div>"#, #"<div hx-post="/a"></div>"#, #"<div hx-put="/a"></div>"#,
      #"<div hx-patch="/a"></div>"#, #"<div hx-delete="/a"></div>"#,
    ], "each verb writes hx-<verb>")
}

@Test func hxWritesItsAttributesInTheInitsOrder() {
  #expect(
    Div(
      hx: Hx(
        request: .post("/save"), target: .closest("tr"), swap: HxSwap(.outerHTML),
        trigger: [HxTrigger(.submit)], select: "main", vals: ["a": "1"], confirm: "Sure?",
        indicator: [.find(".spinner")], pushURL: .false, boost: false, disabledElt: [.this],
        include: [.closest("form")], params: .noParams, headers: ["X": "y"],
        sync: HxSync(.closest("form"), strategy: .abort)),
      children: []
    ).render()
      == #"<div hx-post="/save" hx-target="closest tr" hx-swap="outerHTML" hx-trigger="submit" hx-select="main" hx-vals="{&quot;a&quot;:&quot;1&quot;}" hx-confirm="Sure?" hx-indicator="find .spinner" hx-push-url="false" hx-boost="false" hx-disabled-elt="this" hx-include="closest form" hx-params="none" hx-headers="{&quot;X&quot;:&quot;y&quot;}" hx-sync="closest form:abort"></div>"#,
    "Hx writes its attributes in its parameters' order, so a page writes the same bytes")
}

@Test func aTriggerTargetWithASpaceIsParenthesized() {
  #expect(
    Div(hx: Hx(trigger: [HxTrigger(.click, target: "tr td")]), children: []).render()
      == #"<div hx-trigger="click target:(tr td)"></div>"#,
    "htmx reads target: up to a space unless the selector is in parentheses")
}

@Test func anIDStartingWithADashAndADigitIsEscaped() {
  #expect(
    Div(hx: Hx(target: .id("-1x")), children: []).render()
      == ##"<div hx-target="#-\31 x"></div>"##, "CSS.escape escapes a digit after a leading dash")
}

@Test func aNegativeTimingTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxSwap(.innerHTML, swapDelay: .seconds(-1))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("give a duration of zero or more"), "stderr: \(stderr)")
}

@Test func aCustomEventWithACommaTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxTrigger(.custom("saved,closed"))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("an event name holds no whitespace, comma"), "stderr: \(stderr)")
}

@Test func aTimingOfPartOfAMillisecondTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxTrigger.every(.microseconds(1500))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "htmx timing 0.0015 seconds: htmx reads whole milliseconds; give a multiple of 1 ms"),
    "stderr: \(stderr)")
}

@Test func anEmptyListOfParamsToIncludeTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(params: .only([]))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("Hx params: .only([]) includes no parameter: use .noParams"),
    "stderr: \(stderr)")
}

@Test func anEmptyListOfParamsToExcludeTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(params: .not([]))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("Hx params: .not([]) excludes no parameter: use .all"), "stderr: \(stderr)")
}

/// A browser's timer reads its delay as a 32-bit integer of milliseconds: a longer one wraps and fires at once.
@Test func aTimingLongerThanABrowserTimerWaitsTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxTrigger.every(.seconds(Int64.max / 1000 + 1) + .milliseconds(1))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "a browser's timer waits at most 2147483647 ms (about 24.8 days); give a shorter duration"),
    "stderr: \(stderr)")
}

@Test func aTimingOfWholeSecondsLongerThanABrowserTimerWaitsTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxSwap(.innerHTML, settleDelay: .seconds(2_147_484))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "htmx timing 2147484.0 seconds: a browser's timer waits at most 2147483647 ms"),
    "stderr: \(stderr)")
}

@Test func theLongestTimingABrowserTimerWaitsIsWritten() {
  #expect(
    Div(hx: Hx(trigger: [.every(.milliseconds(2_147_483_647))]), children: []).render()
      == #"<div hx-trigger="every 2147483647ms"></div>"#)
}

@Test func anEveryOfZeroTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = HxTrigger.every(.zero)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "HxTrigger.every(0.0 seconds) polls with no gap between requests: give it an interval of 1 ms or more"
    ),
    "stderr: \(stderr)")
}

/// Only every refuses zero: a delay, throttle, swap or settle of zero waits for nothing, as asked.
@Test func aTimingOfZeroIsWrittenWhereItWaits() {
  #expect(
    Div(
      hx: Hx(
        swap: HxSwap(.innerHTML, swapDelay: .zero, settleDelay: .zero),
        trigger: [HxTrigger(.input, delay: .zero, throttle: .zero)]), children: []
    ).render()
      == #"<div hx-swap="innerHTML swap:0s settle:0s" hx-trigger="input delay:0s throttle:0s"></div>"#
  )
}
