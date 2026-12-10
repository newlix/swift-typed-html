import Testing
import TypedHTML

// Decisions 42 and 43.

@Test func wordsAreTextWrittenEscaped() {
  let label: Words = "Save & \("close")"
  #expect(Button(children: [label]).render() == "<button>Save &amp; close</button>")
}

@Test func wordsNameWhatTheSpecificationsGiveAName() {
  let html = Img(
    alt: .text("A <cat>"), src: "/cat.png", title: "Tabby",
    aria: ARIA(label: "Cat", roledescription: "photo")
  ).render()
  #expect(
    html
      == #"<img alt="A <cat>" src="/cat.png" title="Tabby" aria-label="Cat" aria-roledescription="photo">"#
  )
}

@Test func aFormNameIsTheNameAnIDSpells() {
  let email: ID = "email"
  let html = Input(name: FormName(email), id: email).render()
  #expect(html == #"<input name="email" id="email">"#)
}

@Test func aFormNameMayHoldWhatAnIDMayNot() {
  #expect(Input(name: "user[first name]").render() == #"<input name="user[first name]">"#)
}

@Test func emptyWordsInARIATrap() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let label: Words = ""
    _ = ARIA(label: label)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains(#"Words "" are empty or whitespace"#), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func aWhitespaceTitleTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let title: Words = " \n"
    _ = Div(title: title)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("Words \" \\n\" are empty or whitespace"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func anEmptyAltTextTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let alt: Words = ""
    _ = Img(alt: .text(alt), src: "/cat.png")
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("are empty or whitespace"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func anEmptyDocumentTitleTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let title: Words = ""
    _ = Head(title: title)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("are empty or whitespace"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func emptyWordsAsAChildTrap() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let label: Words = ""
    _ = Button(children: [label])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("are empty or whitespace"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func anEmptySVGTitleTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let title: Words = ""
    _ = SVGTitle(text: title)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("are empty or whitespace"), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func anEmptyFormNameTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let name: FormName = ""
    _ = Input(name: name)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains(#"FormName "": a form control's name is"#), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}

@Test func theFormNameIsindexTraps() async {
  let expectLine = #line + 1
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let name: FormName = "isindex"
    _ = Select(name: name, options: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains(#"FormName "isindex""#), "stderr: \(stderr)")
  #expect(stderr.contains("TypedHTMLTests/NameTests.swift:\(expectLine): "), "stderr: \(stderr)")
}
