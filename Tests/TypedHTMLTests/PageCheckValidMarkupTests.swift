import Testing
@_spi(Raw) import TypedHTML

// Valid markup the page check refused before decision 36, each seen refused before its fix and passing after, with
// the refusals beside it that still hold. The element a refusal is about is written at `Pages/Jobs.swift:42`.

private func lines(_ node: any Node) -> [String] {
  node.check().map(\.description)
}

private func document(_ body: [any Flow]) -> Document {
  Document(lang: "en", head: Head(title: "Jobs"), body: Body(children: body))
}

private func missing(_ id: String, _ attribute: String = "for", path: String = "body > label")
  -> String
{
  "Pages/Jobs.swift:42: \(path): \(attribute) names id \"\(id)\", which no element has: give the element it means that id, or drop the reference"
}

// MARK: - Ids written in Raw

@Test func anIDRawWritesIsOneAReferenceFinds() {
  let page = document([
    Raw(
      reason: "a vendor's form",
      html:
        #"<div id=one><input id='two'><span ID="three"></span><p class=x id = "a&amp;b&#x21;"></p></div>"#
    ),
    Label(for: "one", children: []), Label(for: "two", children: []),
    Label(for: "three", children: []),
    Label(for: "a&b!", children: []),
  ])
  #expect(lines(page) == [])
}

@Test func anIDInRawsCommentScriptOrTemplateIsNotOne() {
  let page = document([
    Raw(
      reason: "a vendor's widget",
      html: #"<!-- <i id="four"> --><script>let s = '<b id="five">'</script>"#
        + #"<template><em id="six"></em></template><div data-id="seven" title='id="eight"'></div>"#),
    P(children: [
      Label(for: "four", children: [], fileID: "Pages/Jobs.swift", line: 42),
      Label(for: "five", children: [], fileID: "Pages/Jobs.swift", line: 42),
      Label(for: "six", children: [], fileID: "Pages/Jobs.swift", line: 42),
      Label(for: "seven", children: [], fileID: "Pages/Jobs.swift", line: 42),
      Label(for: "eight", children: [], fileID: "Pages/Jobs.swift", line: 42),
    ]),
  ])
  #expect(
    lines(page)
      == ["four", "five", "six", "seven", "eight"].enumerated().map {
        missing($1, path: "body > p > label:nth-of-type(\($0 + 1))")
      })
}

@Test func anIDBothRawAndATypedElementWriteIsRefused() {
  let page = document([
    P(id: "total", children: []),
    Raw(
      reason: "a vendor's badge", html: #"<span id="total">3</span>"#, fileID: "Pages/Jobs.swift",
      line: 42),
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body > Raw: id \"total\" written twice: give each element an id of its own, or build it from what makes the element unique"
    ])
}

@Test func anIDRawWritesTwiceIsRefused() {
  let page = Div(children: [
    Raw(
      reason: "a vendor's list", html: #"<li id=row></li><li id=row></li>"#,
      fileID: "Pages/Jobs.swift", line: 42)
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: div > Raw: id \"row\" written twice: give each element an id of its own, or build it from what makes the element unique"
    ])
}

// MARK: - Labels

@Test func aHiddenInputInALabelIsNotItsControl() {
  let page = Label(children: [
    Input(name: "token", type: .hidden), "Email", Input(name: "email", type: .email),
  ])
  #expect(lines(page) == [])
}

@Test func aHiddenInputInALabelForAnotherControlPasses() {
  let page = Div(children: [
    Label(for: "email", children: [Input(name: "token", type: .hidden), "Email"]),
    Input(name: "email", type: .email, id: "email"),
  ])
  #expect(lines(page) == [])
}

// MARK: - aria-hidden on what takes no focus

@Test func ariaHiddenOnWhatTakesNoFocusPasses() {
  let hidden = ARIA(hidden: true)
  let page = Div(children: [
    Div(contenteditable: .false, aria: hidden, children: []),
    Div(inert: true, children: [Button(aria: hidden, children: [])]),
    Div(hidden: true, children: [A(href: "/jobs", aria: hidden, children: [])]),
    Fieldset(disabled: true, children: [Input(name: "q", aria: hidden)]),
    Img(
      alt: .text("Floor plan"), src: "/plan.png", aria: hidden,
      attributes: [Attribute(name: "usemap", value: "#rooms")]),
  ])
  #expect(lines(page) == [])
}

@Test func ariaHiddenInADisabledFieldsetsLegendIsRefused() {
  let page = Fieldset(
    disabled: true,
    legend: Legend(children: [
      Input(
        name: "all", type: .checkbox, aria: ARIA(hidden: true), fileID: "Pages/Jobs.swift", line: 42
      )
    ]),
    children: [])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: fieldset > legend > input: aria-hidden=\"true\" on a focusable <input>: drop it, or take the element out of the focus order"
    ])
}

// MARK: - Links to a fragment

@Test func aLinkToTheTopOrToAPercentEncodedIDPasses() {
  let page = document([
    A(href: "#TOP", children: ["Top"]), A(href: "#Top", children: ["Top"]),
    H2(id: "café", children: []), A(href: "#caf%C3%A9", children: ["Café"]),
  ])
  #expect(lines(page) == [])
}

// MARK: - Sources

@Test func aMediaHoldingOnlyNonASCIISpaceAroundAllPasses() {
  let page = Picture(
    sources: [
      ImageSource(srcset: "/a.avif", attributes: [Attribute(name: "media", value: "all\u{A0}")]),
      ImageSource(srcset: "/a.webp"),
    ],
    img: Img(alt: .text("Logo"), src: "/a.png"))
  #expect(lines(page) == [])
}

// MARK: - Column groups

/// The second row's header stands in column 2, as the first row's cell spans down over column 1: outside a group of
/// two columns. Counted from its own row alone, it stood in column 1, inside.
@Test func aColumnGroupHeaderARowspanPushesOutOfItsGroupIsRefused() {
  let page = Table(
    colgroups: [Colgroup(cols: [Col(attributes: [Attribute(name: "span", value: "2")])])],
    rows: .rows([
      Tr(cells: [Td(rowspan: 2, children: []), Td(children: []), Td(children: [])]),
      Tr(cells: [
        Td(children: []),
        Th(scope: .colgroup, children: [], fileID: "Pages/Jobs.swift", line: 42),
      ]),
    ]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: table > tr:nth-of-type(2) > th: <th scope=colgroup> outside a column group: give the table a Colgroup over its column, or give it scope: .col"
    ])
}

@Test func aColumnGroupHeaderBesideARowspanInItsGroupPasses() {
  let page = Table(
    colgroups: [Colgroup(cols: [Col(attributes: [Attribute(name: "span", value: "2")])])],
    rows: .rows([
      Tr(cells: [Td(rowspan: 2, children: []), Td(children: [])]),
      Tr(cells: [Th(scope: .colgroup, children: [])]),
    ]))
  #expect(lines(page) == [])
}
