import Testing
import TypedHTML

// A part's content is a list (decision 9): siblings of different elements, written in order and walked by the page
// check, and an element chosen at run time with no type parameter.

/// A form field as a kit writes one: its label, its input, and the help line the input refers to.
private struct Field: FlowPart {
  let name: String
  let help: String

  var content: [any Flow] {
    let input: ID = "\(name)"
    let helpID: ID = "\(name)-help"
    return [
      Label(for: input, children: [Text(name)], fileID: "Kit/Field.swift", line: 7),
      Input(
        name: name, type: .text, id: input, aria: ARIA(describedby: [helpID]),
        fileID: "Kit/Field.swift", line: 8),
      P(id: helpID, children: [Text(help)], fileID: "Kit/Field.swift", line: 9),
    ]
  }
}

/// A pill that is a link or a button, which its `href` decides at run time.
private struct Pill: PhrasingPart {
  let label: String
  let href: URLValue?

  var content: [any Phrasing] {
    if let href {
      return [A(href: href, children: [Text(label)])]
    }
    return [Button(type: .button, children: [Text(label)])]
  }
}

@Test func aPartWritesSiblingsOfDifferentElementsInOrder() {
  #expect(
    Field(name: "email", help: "We write once a month.").render()
      == #"<label for="email">email</label><input name="email" type="text" id="email" aria-describedby="email-help"><p id="email-help">We write once a month.</p>"#
  )
}

@Test func thePageCheckSeesInsideAPartOfSiblings() {
  let page = Document(
    lang: "en", head: Head(title: "Join"),
    body: Body(children: [
      Field(name: "email", help: "Once a month."),
      Field(name: "email", help: "Twice."),
    ]))
  #expect(
    page.check().map(\.description) == [
      "Kit/Field.swift:8: body > input:nth-of-type(2): id \"email\" written twice: give each element an id of its own, or build it from what makes the element unique",
      "Kit/Field.swift:9: body > p:nth-of-type(2): id \"email-help\" written twice: give each element an id of its own, or build it from what makes the element unique",
    ])
}

@Test func aReferenceIntoAPartFindsItsID() {
  let page = Document(
    lang: "en", head: Head(title: "Join"),
    body: Body(children: [
      Field(name: "email", help: "Once a month."),
      P(aria: ARIA(describedby: ["email-help"]), children: [Text("See above.")]),
    ]))
  #expect(page.check().isEmpty)
}

@Test func aPartChoosesItsElementAtRunTime() {
  #expect(
    P(children: [Pill(label: "Buy", href: "/buy"), Pill(label: "Wait", href: nil)]).render()
      == #"<p><a href="/buy">Buy</a><button type="button">Wait</button></p>"#)
}
