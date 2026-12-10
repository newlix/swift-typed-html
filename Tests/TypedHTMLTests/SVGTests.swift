import Testing
import TypedHTML

@Test func aStrokedIconIsWrittenAsIconSetsWriteIt() {
  let icon = SVG(
    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: 24, height: 24,
    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
    strokeLinejoin: .round, class: ["icon"], aria: ARIA(hidden: true),
    children: [
      Path(d: "M5 12h14"), Circle(cx: 12, cy: 12, r: 10),
      Rect(x: 3, y: 3, width: 18, height: 18, rx: 2),
      Line(x1: 12, y1: 8, x2: 12.5, y2: 16), Polyline(points: "4 12 12 4 20 12"),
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

@Test func aNumberThatIsNotFiniteTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Circle(r: .infinity).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/SVGTests.swift:38: "), "stderr: \(stderr)")
  #expect(stderr.contains("give a finite number"), "stderr: \(stderr)")
}

@Test func anSVGAttributeTypedOnTheElementTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Path(d: "M0 0", attributes: [Attribute(name: "stroke-width", value: "2")])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/SVGTests.swift:49: "), "stderr: \(stderr)")
  #expect(stderr.contains("which TypedHTML decides for Path"), "stderr: \(stderr)")
}
