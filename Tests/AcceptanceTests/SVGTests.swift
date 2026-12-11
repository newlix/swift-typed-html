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
