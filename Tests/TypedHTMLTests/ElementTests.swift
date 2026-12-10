import Testing
import TypedHTML

@Test func aDecorativeImageWritesAnEmptyAltAndNoEndTag() {
  #expect(Img(alt: .decorative, src: "/rule.png").render() == #"<img alt="" src="/rule.png">"#)
}

@Test func anImagesTextAlternativeIsEscaped() {
  #expect(
    Img(alt: .text(#"A "cat" & a dog"#), src: "/pets.png").render()
      == #"<img alt="A &quot;cat&quot; &amp; a dog" src="/pets.png">"#)
}

@Test func aTrueBooleanAttributeIsItsBareName() {
  #expect(Input(checked: true, type: .checkbox).render() == #"<input checked type="checkbox">"#)
}

@Test func aFalseBooleanAttributeWritesNothing() {
  #expect(Input(checked: false, type: .checkbox).render() == #"<input type="checkbox">"#)
}

@Test func anEnumeratedAttributeWritesItsKeyword() {
  #expect(
    Button(type: .submit, children: [Text("Send")]).render()
      == #"<button type="submit">Send</button>"#)
}

@Test func aKeywordWithAHyphenKeepsItsSpelling() {
  #expect(Input(type: .datetimeLocal).render() == #"<input type="datetime-local">"#)
}

@Test func aLabelRefersToItsControlByOneID() {
  let email: ID = "email"
  let html = Div(children: [
    Label(for: email, children: [Text("Email")]),
    Input(name: "email", type: .email, id: email),
  ]).render()
  #expect(
    html
      == #"<div><label for="email">Email</label><input name="email" type="email" id="email"></div>"#
  )
}

@Test func anInterpolatedIDIsWrittenAsItsText() {
  let job = 7
  let row: ID = "job-\(job)"
  #expect(Label(for: row, children: []).render() == #"<label for="job-7"></label>"#)
}

@Test func aListOfIDsIsSpaceSeparated() {
  #expect(Output(for: ["a", "b"]).render() == #"<output for="a b"></output>"#)
}

@Test func attributeValuesAndTextAreEscaped() {
  #expect(
    A(href: URLValue(#"/find?q="x"&n=1"#), children: [Text("<x> & y")]).render()
      == #"<a href="/find?q=&quot;x&quot;&amp;n=1">&lt;x&gt; &amp; y</a>"#)
}

@Test func classesAreWrittenSpaceSeparated() {
  #expect(Div(class: ["card", "wide"]).render() == #"<div class="card wide"></div>"#)
}

@Test func globalAttributesFollowTheElementsOwnInTheInitsOrder() {
  #expect(
    A(
      href: "/", id: "home", class: ["nav"], hidden: true, lang: "en", title: "Home", tabindex: 0,
      dir: .rtl,
      children: []
    ).render()
      == #"<a href="/" id="home" class="nav" hidden lang="en" title="Home" tabindex="0" dir="rtl"></a>"#
  )
}

@Test func phrasingNestsInAParagraph() {
  let html = P(children: [
    Text("See "),
    A(href: "/guide", children: [Span(class: ["key"], children: [Text("the guide")])]),
    Text("."),
  ]).render()
  #expect(html == #"<p>See <a href="/guide"><span class="key">the guide</span></a>.</p>"#)
}

@Test func aBlockLinkHoldsFlowInADiv() {
  let html = Div(children: [
    ABlock(href: "/post", children: [H2(children: [Text("Post")]), P(children: [])])
  ])
  .render()
  #expect(html == #"<div><a href="/post"><h2>Post</h2><p></p></a></div>"#)
}

@Test func aTextOnlyElementEscapesItsText() {
  #expect(Textarea(text: "a < b & c").render() == "<textarea>a &lt; b &amp; c</textarea>")
}

@Test func anElementWithNoChildrenThatIsNotVoidWritesItsEndTag() {
  #expect(Iframe(src: "/frame").render() == #"<iframe src="/frame"></iframe>"#)
}

@Test func aSetOfKeywordsIsSpaceSeparated() {
  #expect(
    Iframe(sandbox: [.allowForms, .allowScripts]).render()
      == #"<iframe sandbox="allow-forms allow-scripts"></iframe>"#)
}

@Test func bdoNarrowsDirToItsTwoKeywords() {
  #expect(Bdo(dir: .rtl, children: [Text("x")]).render() == #"<bdo dir="rtl">x</bdo>"#)
}

@Test func aMeterRequiresItsValue() {
  #expect(Meter(value: "0.5", children: []).render() == #"<meter value="0.5"></meter>"#)
}

@Test func aClassHoldingASpaceTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let classes: [Class] = ["card wide"]
    _ = Div(class: classes).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("a Class is one class name"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/ElementTests.swift:115: "), "stderr: \(stderr)")
}

@Test func anEmptyIDTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let id: ID = ""
    _ = Div(id: id).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("an id is one token"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/ElementTests.swift:127: "), "stderr: \(stderr)")
}

@Test func aListOfURLsIsSpaceSeparated() {
  #expect(
    A(href: "/", ping: ["/a", "/b"], children: []).render() == #"<a href="/" ping="/a /b"></a>"#)
}
