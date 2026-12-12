import Testing
import TypedHTML

@Test func aStrokedIconIsWrittenAsIconSetsWriteIt() {
  let icon = SVG(
    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(24),
    height: .number(24),
    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
    strokeLinejoin: .round, class: ["icon"], aria: ARIA(hidden: true),
    children: [
      Path(d: "M5 12h14"), Circle(cx: 12, cy: 12, r: 10),
      Rect(x: 3, y: 3, width: 18, height: 18, rx: 2),
      Line(x1: .number(12), y1: .number(8), x2: .number(12.5), y2: .number(16)),
      Polyline(points: "4 12 12 4 20 12"),
      Polygon(points: "12 2 22 22 2 22"), Ellipse(rx: 4, ry: 2),
    ])
  #expect(
    icon.render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" class="icon" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14"/><circle cx="12" cy="12" r="10"/><rect x="3" y="3" width="18" height="18" rx="2"/><line x1="12" y1="8" x2="12.5" y2="16"/><polyline points="4 12 12 4 20 12"/><polygon points="12 2 22 22 2 22"/><ellipse rx="4" ry="2"/></svg>"#
  )
}

@Test func aSpriteIconUsesItsSymbolAndIsNamedByItsTitle() {
  let gradient: ID = "fade"
  let html = Span(children: [
    SVG(
      role: .img,
      children: [
        SVGTitle(text: "Close & go"), Defs(children: []),
        G(fill: .url(gradient), children: [Use(href: "/icons.svg#close", width: 16, height: 16)]),
      ])
  ]).render()
  #expect(
    html
      == #"<span><svg xmlns="http://www.w3.org/2000/svg" role="img"><title>Close &amp; go</title><defs></defs><g fill="url(#fade)"><use href="/icons.svg#close" width="16" height="16"/></g></svg></span>"#
  )
}

@Test func anIconSizedInEmTakesItsTextsSize() {
  let icon = SVG(
    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .em(1), height: .em(1),
    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
    strokeLinejoin: .round, class: ["inline"], aria: ARIA(hidden: true),
    children: [Circle(cx: 12, cy: 12, r: 10, fill: .currentColor)])
  #expect(
    icon.render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" width="1em" height="1em" viewBox="0 0 24 24" class="inline" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10" fill="currentColor"/></svg>"#
  )
  #expect(
    SVG(width: .em(1.171), height: .em(0.995)).render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" width="1.171em" height="0.995em"></svg>"#)
}

@Test func aLengthThatIsNotFiniteTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = SVG(width: .em(.nan))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("SVG width nan: give a finite number"), "stderr: \(stderr)")
}

@Test func aNumberThatIsNotFiniteTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Circle(cx: 12, r: .infinity).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("Circle r inf: give a finite number"), "stderr: \(stderr)")
}

@Test func anSVGAttributeTypedOnTheElementTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Path(d: "M0 0", attributes: [Attribute(name: "stroke-width", value: "2")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Path's attributes give stroke-width, which TypedHTML decides for Path: pass it as strokeWidth:\n"
    ),
    "stderr: \(stderr)")
}

@Test func aCommonSVGAttributeTheElementLeavesOutTrapsSayingWhy() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Line(attributes: [Attribute(name: "fill", value: "red")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "Line's attributes give fill, which TypedHTML decides for Line: a line has no inside to fill: leave it out\n"
    ), "stderr: \(stderr)")
}

@Test func aPlotThatStretchesToItsBoxSaysSo() {
  #expect(
    SVG(
      viewBox: ViewBox(minX: 0, minY: 0, width: 600, height: 140),
      preserveAspectRatio: .noAlignment,
      height: .number(140)
    ).render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" height="140" viewBox="0 0 600 140" preserveAspectRatio="none"></svg>"#
  )
  #expect(
    SVG(preserveAspectRatio: .align(.xMaxYMid, .slice)).render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMaxYMid slice"></svg>"#)
  #expect(
    SVG(preserveAspectRatio: .align(.xMinYMin, .meet)).render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMinYMin meet"></svg>"#)
}

@Test func aTypedSVGNameInLowercaseThroughAttributesTraps() async {
  // Decision 28: the HTML parser gives an SVG attribute back its capitals.
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = SVG(attributes: [Attribute(name: "preserveaspectratio", value: "none")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("pass it as preserveAspectRatio:"), "stderr: \(stderr)")
}

@Test func anSVGNameWithCapitalsTrapsNamingItsLowercase() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Path(d: "M0 0", attributes: [Attribute(name: "pathLength", value: "1")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("write it as \"pathlength\""), "stderr: \(stderr)")
}

@Test func aGridLineEndsAtAPercentOfItsBox() {
  let grid = SVG(
    class: ["grid"], aria: ARIA(hidden: true),
    children: [
      Line(x1: .number(0), y1: .number(0), x2: .percent(100), y2: .number(0)),
      Line(x1: .number(0), y1: .percent(50), x2: .percent(100), y2: .percent(50)),
    ])
  #expect(
    grid.render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" class="grid" aria-hidden="true"><line x1="0" y1="0" x2="100%" y2="0"/><line x1="0" y1="50%" x2="100%" y2="50%"/></svg>"#
  )
}

@Test func aPaintURLNamingAnIDWithASpaceTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = G(fill: .url("two words"), children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(stderr.contains("ID \"two words\": an id is one token"), "stderr: \(stderr)")
}

/// Every element with every parameter it takes, so a render order, a written name or a walk that changes is seen.
@Test func everyElementWritesEachParameterInItsOrder() {
  let mark: ID = "mark"
  let data = [DataAttribute(name: "kind", value: "x")]
  let extra = [Attribute(name: "opacity", value: "0.5")]
  let shapes: [any SVGContent] = [
    G(
      fill: .url(mark), stroke: .color("red"), strokeWidth: 1.5, strokeLinecap: .square,
      strokeLinejoin: .miterClip, id: "g", class: ["a"], dataset: data, attributes: extra,
      children: [SVGTitle(text: "T")]),
    Defs(id: "d", class: ["b"], dataset: data, attributes: extra, children: [Circle(r: 1)]),
    Path(
      d: "M0 0", fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .butt,
      strokeLinejoin: .bevel, id: "p", class: ["c"], dataset: data, attributes: extra),
    Circle(
      cx: 1, cy: 2, r: 3, fill: .noPaint, stroke: .noPaint, strokeWidth: 0.25,
      strokeLinecap: .round, strokeLinejoin: .arcs, id: "c", class: ["d"], dataset: data,
      attributes: extra),
    Ellipse(
      cx: 1, cy: 2, rx: 3, ry: 4, fill: .noPaint, stroke: .noPaint, strokeWidth: 1,
      strokeLinecap: .round, strokeLinejoin: .round, id: "e", class: ["e"], dataset: data,
      attributes: extra),
    Rect(
      x: 1, y: 2, width: 3, height: 4, rx: 5, ry: 6, fill: .noPaint, stroke: .noPaint,
      strokeWidth: 1, strokeLinecap: .round, strokeLinejoin: .miter, id: "r", class: ["f"],
      dataset: data, attributes: extra),
    Line(
      x1: .em(1), y1: .percent(2), x2: .number(3), y2: .number(-4), stroke: .url(mark),
      strokeWidth: 1, strokeLinecap: .round, id: "l", class: ["g"], dataset: data,
      attributes: extra),
    Polyline(
      points: "0 0 1 1", fill: .noPaint, stroke: .noPaint, strokeWidth: 1, strokeLinecap: .round,
      strokeLinejoin: .round, id: "pl", class: ["h"], dataset: data, attributes: extra),
    Polygon(
      points: "0 0 1 1 2 0", fill: .noPaint, stroke: .noPaint, strokeWidth: 1,
      strokeLinecap: .round, strokeLinejoin: .round, id: "pg", class: ["i"], dataset: data,
      attributes: extra),
    Use(
      href: "#p", x: 1, y: 2, width: 3, height: 4, fill: .noPaint, stroke: .noPaint,
      strokeWidth: 1, strokeLinecap: .round, strokeLinejoin: .round, id: "u", class: ["j"],
      dataset: data, attributes: extra),
  ]
  let svg = SVG(
    viewBox: ViewBox(minX: -1, minY: 0.5, width: 24, height: 24),
    preserveAspectRatio: .align(.xMidYMid, .meet), width: .em(1), height: .percent(50),
    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
    strokeLinejoin: .round, id: "mark", class: ["icon"], role: .img, aria: ARIA(label: "Mark"),
    dataset: data, attributes: extra, children: shapes)
  let attributes = #"data-kind="x" opacity="0.5""#
  #expect(
    svg.render()
      == #"<svg xmlns="http://www.w3.org/2000/svg" width="1em" height="50%" viewBox="-1 0.5 24 24" preserveAspectRatio="xMidYMid meet" id="mark" class="icon" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" role="img" aria-label="Mark" "#
      + attributes
      + #"><g id="g" class="a" fill="url(#mark)" stroke="red" stroke-width="1.5" stroke-linecap="square" stroke-linejoin="miter-clip" "#
      + attributes
      + #"><title>T</title></g><defs id="d" class="b" "# + attributes
      + #"><circle r="1"/></defs><path d="M0 0" id="p" class="c" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="butt" stroke-linejoin="bevel" "#
      + attributes
      + #"/><circle cx="1" cy="2" r="3" id="c" class="d" fill="none" stroke="none" stroke-width="0.25" stroke-linecap="round" stroke-linejoin="arcs" "#
      + attributes
      + #"/><ellipse cx="1" cy="2" rx="3" ry="4" id="e" class="e" fill="none" stroke="none" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" "#
      + attributes
      + #"/><rect x="1" y="2" width="3" height="4" rx="5" ry="6" id="r" class="f" fill="none" stroke="none" stroke-width="1" stroke-linecap="round" stroke-linejoin="miter" "#
      + attributes
      + #"/><line x1="1em" y1="2%" x2="3" y2="-4" id="l" class="g" stroke="url(#mark)" stroke-width="1" stroke-linecap="round" "#
      + attributes
      + #"/><polyline points="0 0 1 1" id="pl" class="h" fill="none" stroke="none" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" "#
      + attributes
      + #"/><polygon points="0 0 1 1 2 0" id="pg" class="i" fill="none" stroke="none" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" "#
      + attributes
      + ##"/><use href="#p" x="1" y="2" width="3" height="4" id="u" class="j" fill="none" stroke="none" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" "##
      + attributes + #"/></svg>"#)
  #expect(Div(children: [svg]).check().map(\.description) == [])
}

/// The traps' order: the attributes, then the id, classes and paints, then each number in the order it is written,
/// the stroke width last.
@Test func theFirstTrapIsTheAttributesThenTokensThenNumbersInWrittenOrder() async {
  let attributes = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = SVG(
      viewBox: ViewBox(minX: .nan, minY: 0, width: 1, height: 1), width: .em(.infinity),
      strokeWidth: .nan, id: "two words", attributes: [Attribute(name: "fill", value: "x")])
  }
  let renderOrder = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = SVG(
      viewBox: ViewBox(minX: 0, minY: .nan, width: 1, height: 1), height: .number(.nan),
      strokeWidth: .nan)
  }
  let tokens = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = Rect(width: 1, height: 1, ry: .nan, stroke: .url("a b"), strokeWidth: .nan)
  }
  let strokeWidth = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = Use(href: "#a", height: .nan, strokeWidth: .nan)
  }
  let stderr = [attributes, renderOrder, tokens, strokeWidth].map {
    String(decoding: $0?.standardErrorContent ?? [], as: UTF8.self)
  }
  #expect(
    stderr[0].contains("SVG's attributes give fill, which TypedHTML decides for SVG"),
    "\(stderr[0])")
  #expect(stderr[1].contains("SVG height nan: give a finite number"), "\(stderr[1])")
  #expect(stderr[2].contains("ID \"a b\": an id is one token"), "\(stderr[2])")
  #expect(stderr[3].contains("Use height nan: give a finite number"), "\(stderr[3])")
}

/// ARIA in HTML has no rule for SVG's shapes: the subset takes no role or aria-* on them, and says so as its own.
@Test func aRoleOnAShapeTrapsAsTheSubsetsChoice() async {
  let expectLine = #line + 1
  let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = Path(d: "M0 0", attributes: [Attribute(name: "role", value: "img")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("AcceptanceTests/SVGTests.swift:\(expectLine): "), "stderr: \(stderr)")
  #expect(
    stderr.contains("Path's attributes give role, but Path takes no role or aria-* attribute\n"),
    "stderr: \(stderr)")
}

/// No SVG element takes `hx:`, so an htmx name's trap does not send the caller to it.
@Test func anHtmxNameOnAnSVGElementTrapsWithoutNamingHx() async {
  let attribute = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = SVG(attributes: [Attribute(name: "hx-get", value: "/x")])
  }
  let dataset = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = G(dataset: [DataAttribute(name: "hx-post", value: "/x")])
  }
  let handler = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = Circle(r: 1, attributes: [Attribute(name: "hx-on:click", value: "go()")])
  }
  let dataHandler = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = G(dataset: [DataAttribute(name: "hx-on-click", value: "go()")])
  }
  let stderr = [attribute, dataset, handler, dataHandler].map {
    String(decoding: $0?.standardErrorContent ?? [], as: UTF8.self)
  }
  #expect(
    stderr[0].contains("SVG's attributes give hx-get, but SVG takes no htmx attributes\n"),
    "\(stderr[0])")
  #expect(
    stderr[1].contains(
      "G's dataset gives data-hx-post, which htmx reads as hx-post, but G takes no htmx attributes\n"
    ),
    "\(stderr[1])")
  #expect(
    stderr[2].contains(
      "Circle's attributes give hx-on:click, an event handler, which runs inline script: use a Script file, which adds the listener: addEventListener(\"click\", …)\n"
    ), "\(stderr[2])")
  #expect(
    stderr[3].contains(
      "G's dataset gives data-hx-on-click, which htmx reads as hx-on-click, an event handler, which runs inline script: use a Script file, which adds the listener: addEventListener(\"click\", …)\n"
    ), "\(stderr[3])")
}
