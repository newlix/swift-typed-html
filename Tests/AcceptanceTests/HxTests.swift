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

@Test func anOutOfBandSwapWritesTrueAStyleOrAStyleAndASelector() {
  #expect(
    Div(id: "alerts", hx: Hx(swapOOB: .replace), children: []).render()
      == #"<div id="alerts" hx-swap-oob="true"></div>"#)
  #expect(
    Div(id: "log", hx: Hx(swapOOB: .byID(.beforeend)), children: []).render()
      == #"<div id="log" hx-swap-oob="beforeend"></div>"#)
  #expect(
    Div(hx: Hx(swapOOB: .bySelector(.beforeend, "#table tbody")), children: []).render()
      == #"<div hx-swap-oob="beforeend:#table tbody"></div>"#)
}

@Test func anOutOfBandSwapByItsOwnIDWithNoIDTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Tbody(hx: Hx(swapOOB: .replace), rows: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Tbody's hx gives swapOOB: .replace with no id: htmx swaps it for the element of the same id, and swaps nothing without one: give Tbody its id:, or name the element to swap with .bySelector\n"
    ),
    "stderr: \(stderr)")
}

@Test func anOutOfBandSwapByAStyleWithNoIDTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(hx: Hx(swapOOB: .byID(.beforeend)), children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Div's hx gives swapOOB: .byID(.beforeend) with no id: "), "stderr: \(stderr)")
}

@Test func anOutOfBandSwapOfOuterHTMLByIDTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(swapOOB: .byID(.outerHTML))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("Hx swapOOB: .byID(.outerHTML) is htmx's true: write .replace\n"),
    "stderr: \(stderr)")
}

@Test func disinheritWritesAStarOrTheAttributesNames() {
  #expect(
    Div(
      hx: Hx(request: .get("/account"), select: "#account", disinherit: .only([.select, .swap])),
      children: []
    ).render()
      == ##"<div hx-get="/account" hx-select="#account" hx-disinherit="hx-select hx-swap"></div>"##)
  #expect(
    Div(hx: Hx(boost: true, disinherit: .all), children: []).render()
      == #"<div hx-boost="true" hx-disinherit="*"></div>"#)
}

@Test func disinheritingNothingTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(disinherit: .only([]))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("Hx disinherit: .only([]) disinherits nothing: leave disinherit out\n"),
    "stderr: \(stderr)")
}

@Test func anOutOfBandSwapInAttributesNamesHx() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "hx-swap-oob", value: "true")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Div's attributes give hx-swap-oob: pass it as hx: Hx(…)\n"),
    "stderr: \(stderr)")
}

/// hx-swap-oob.html's "Slippery SVGs": an element with no hx: is swapped out of band too.
@Test func anElementWithoutHxTakesAnOutOfBandSwapInAttributes() {
  #expect(
    Circle(r: 35, id: "circle1", attributes: [Attribute(name: "hx-swap-oob", value: "true")])
      .render() == #"<circle r="35" id="circle1" hx-swap-oob="true"/>"#)
  #expect(
    Col(attributes: [Attribute(name: "hx-swap-oob", value: "true")]).render()
      == #"<col hx-swap-oob="true">"#)
}

@Test func anOutOfBandSelectorOfWhitespaceTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(swapOOB: .bySelector(.beforeend, " "))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains(#"CSSSelector " ": give the selector, as in "tr""#), "stderr: \(stderr)")
}

@Test func anOutOfBandSelectorThatIsOneIDTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(swapOOB: .bySelector(.noSwap, "#log"))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      ##"Hx swapOOB: .bySelector(.noSwap, "#log") names one id: give this element id: "log", the ID that element's id takes, and write .byID(.noSwap)"##
        + "\n"
    ),
    "stderr: \(stderr)")
}

@Test func anOutOfBandOuterHTMLSelectorThatIsOneIDNamesReplace() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(swapOOB: .bySelector(.outerHTML, "#log"))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains(#"takes, and write .replace"# + "\n"), "stderr: \(stderr)")
}

@Test func disinheritWritesEachInheritedAttributesName() {
  #expect(
    Div(
      hx: Hx(
        disinherit: .only([
          .target, .swap, .select, .vals, .confirm, .indicator, .pushURL, .boost, .disabledElt,
          .include, .params, .headers, .sync,
        ])), children: []
    ).render()
      == #"<div hx-disinherit="hx-target hx-swap hx-select hx-vals hx-confirm hx-indicator hx-push-url hx-boost hx-disabled-elt hx-include hx-params hx-headers hx-sync"></div>"#
  )
}

@Test func disinheritInAttributesNamesHx() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(attributes: [Attribute(name: "hx-disinherit", value: "*")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Div's attributes give hx-disinherit: pass it as hx: Hx(…)\n"),
    "stderr: \(stderr)")
}

/// Only hx-swap-oob is taken on an element with no hx:.
@Test func disinheritOnAnElementWithoutHxTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Col(attributes: [Attribute(name: "hx-disinherit", value: "*")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Col's attributes give hx-disinherit, but Col takes no htmx attributes\n"),
    "stderr: \(stderr)")
}

@Test func anOutOfBandSwapInADatasetNamesWhatTakesIt() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(dataset: [DataAttribute(name: "hx-swap-oob", value: "true")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains(
      "Div's dataset gives data-hx-swap-oob, which htmx reads as hx-swap-oob: pass it as hx: Hx(…)\n"
    ),
    "stderr: \(stderr)")
  let onCol = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Col(dataset: [DataAttribute(name: "hx-swap-oob", value: "true")])
  }
  let colStderr = String(decoding: onCol?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    colStderr.contains(
      #"Col's dataset gives data-hx-swap-oob, which htmx reads as hx-swap-oob: pass it as attributes: [Attribute(name: "hx-swap-oob", value: …)]"#
        + "\n"),
    "stderr: \(colStderr)")
}

/// Decision 51: a kit's part holding the question adds it to the page's Hx, every other attribute kept.
@Test func anHxConfirmingAQuestionWritesItBesideItsOwnAttributes() {
  let page = Hx(
    request: .delete("/jobs/7"), target: .closest("tr"), swapOOB: .bySelector(.delete, "tr"))
  #expect(
    Button(hx: page.confirming("Delete this job?"), children: []).render()
      == #"<button hx-delete="/jobs/7" hx-target="closest tr" hx-confirm="Delete this job?" hx-swap-oob="delete:tr"></button>"#
  )
}

@Test func confirmingAnHxThatAlreadyAsksTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(confirm: "Sure?").confirming("Delete this job?")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      #"Hx confirming("Delete this job?"): this Hx already asks "Sure?": give the question once, and leave confirm: out of the Hx"#
        + "\n"),
    "stderr: \(stderr)")
}

@Test func confirmingWithNoWordsTrapsAtTheLineGiven() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx().confirming(" ", fileID: "Site/Page.swift", line: 7)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("Site/Page.swift:7: "), "stderr: \(stderr)")
  #expect(stderr.contains(#"Words " " are empty or whitespace"#), "stderr: \(stderr)")
}

@Test func anHxWhoseQuestionIsBlankTrapsUnderItsParametersName() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Hx(request: .delete("/jobs/7"), confirm: " ")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/HxTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      #"Hx confirm: Words " " are empty or whitespace: words name something, so write them, or leave out the parameter or child they stand in"#
        + "\n"),
    "stderr: \(stderr)")
}
