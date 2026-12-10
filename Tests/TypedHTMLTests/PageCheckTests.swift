import Testing
import TypedHTML

// One test per rule of the page check (decision 33), each the smallest page that breaks it, asserting the whole line.
// The element a refusal is about is given the place `Pages/Jobs.swift:42`, as a site's page would be (decision 32).

/// The refusal lines of a node's check.
private func lines(_ node: any Node) -> [String] {
  node.check().map(\.description)
}

private func document(head: [any Metadata] = [], _ body: [any Flow]) -> Document {
  Document(lang: "en", head: Head(title: "Jobs", children: head), body: Body(children: body))
}

// MARK: - Content models

@Test func aLinkInsideALinkIsRefused() {
  let page = A(
    href: "/jobs", children: [A(href: "/job", children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == ["Pages/Jobs.swift:42: a > a: <a> inside <a>: move the <a> out of the <a>"])
}

@Test func interactiveContentInsideALinkIsRefused() {
  let page = A(
    href: "/jobs", children: [Button(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: a > button: interactive content inside <a>: move the <button> out of the <a>"
    ])
}

@Test func anElementWithTabindexInsideALinkIsRefused() {
  let page = A(
    href: "/jobs", children: [Span(tabindex: 0, children: [], fileID: "Pages/Jobs.swift", line: 42)]
  )
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: a > span: an element with tabindex inside <a>: move the <span> out of the <a>"
    ])
}

@Test func aLinkWithoutHrefInsideALinkIsStillALink() {
  let page = A(href: "/jobs", children: [A(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == ["Pages/Jobs.swift:42: a > a: <a> inside <a>: move the <a> out of the <a>"])
}

@Test func interactiveContentInsideAButtonIsRefused() {
  let page = Main(children: [
    Form(children: [
      Button(children: [
        A(href: "/jobs", children: [Text("Jobs")], fileID: "Pages/Jobs.swift", line: 42)
      ])
    ])
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: main > form > button > a: interactive content inside <button>: move the <a> out of the <button>"
    ])
}

@Test func aHiddenInputInsideAButtonIsNotInteractive() {
  #expect(lines(Button(children: [Input(name: "id", type: .hidden, value: "7")])) == [])
}

@Test func anElementWithTabindexInsideAButtonIsRefused() {
  let page = Button(children: [
    Span(tabindex: -1, children: [], fileID: "Pages/Jobs.swift", line: 42)
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: button > span: an element with tabindex inside <button>: move the <span> out of the <button>"
    ])
}

@Test func aFormInsideAFormIsRefused() {
  let page = Form(children: [Form(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: form > form: <form> inside <form>: move the <form> out of the <form>"
    ])
}

@Test func aLabelInsideALabelIsRefused() {
  let page = Label(children: [Label(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: label > label: <label> inside <label>: move the <label> out of the <label>"
    ])
}

@Test func aControlInsideALabelForAnotherIsRefused() {
  let page = Label(
    for: "email", children: [Input(id: "name", fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: label > input#name: <input> inside a <label> for \"email\": move the <input> out of the label, or point the label's for: at it"
    ])
}

@Test func aSecondControlInsideALabelIsRefused() {
  let page = Label(children: [Input(), Select(fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: label > select: a second labelable <select> inside one <label>: move the <select> out of the label: a label labels one control"
    ])
}

@Test func aLabelsOwnControlInsideItPasses() {
  #expect(lines(Label(for: "email", children: [Text("Email"), Input(id: "email")])) == [])
  #expect(lines(Label(children: [Text("Email"), Input()])) == [])
}

@Test func aFooterInsideAHeaderIsRefused() {
  let page = Header(children: [Footer(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: header > footer: <footer> inside <header>: move the <footer> out of the <header>"
    ])
}

@Test func aHeadingInsideAnAddressIsRefused() {
  let page = Address(children: [H2(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: address > h2: heading content inside <address>: move the <h2> out of the <address>"
    ])
}

@Test func sectioningContentInsideAnAddressIsRefused() {
  let page = Address(children: [Section(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: address > section: sectioning content inside <address>: move the <section> out of the <address>"
    ])
}

@Test func anAddressInsideAnAddressIsRefused() {
  let page = Address(children: [Address(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: address > address: <address> inside <address>: move the <address> out of the <address>"
    ])
}

@Test func aHeadingInsideAHeaderCellIsRefused() {
  let page = Table(
    rows: .rows([
      Tr(cells: [Th(children: [H3(children: [], fileID: "Pages/Jobs.swift", line: 42)])])
    ]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: table > tr > th > h3: heading content inside <th>: move the <h3> out of the <th>"
    ])
}

@Test func aHeaderInsideATermIsRefused() {
  let page = Dl(
    groups: .bare([
      DlGroup(
        term: Dt(children: [Header(children: [], fileID: "Pages/Jobs.swift", line: 42)]),
        detail: Dd(children: []))
    ]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: dl > dt > header: <header> inside <dt>: move the <header> out of the <dt>"
    ])
}

@Test func aHeaderInsideATermOfADivGroupIsRefused() {
  let page = Dl(
    groups: .divs([
      DlDiv(
        group: DlGroup(
          term: Dt(children: [Header(children: [], fileID: "Pages/Jobs.swift", line: 42)]),
          detail: Dd(children: [])))
    ]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: dl > div > dt > header: <header> inside <dt>: move the <header> out of the <dt>"
    ])
}

@Test func aTableInsideACaptionIsRefused() {
  let inner = Table(rows: .rows([]), fileID: "Pages/Jobs.swift", line: 42)
  let page = Table(caption: Caption(children: [inner]), rows: .rows([]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: table > caption > table: <table> inside <caption>: move the <table> out of the <caption>"
    ])
}

@Test func aDefinitionInsideADefinitionIsRefused() {
  let page = Dfn(children: [Dfn(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: dfn > dfn: <dfn> inside <dfn>: move the <dfn> out of the <dfn>"
    ])
}

@Test func aProgressInsideAProgressIsRefused() {
  let page = ProgressElement(children: [ProgressElement(fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: progress > progress: <progress> inside <progress>: move the <progress> out of the <progress>"
    ])
}

@Test func aMeterInsideAMeterIsRefused() {
  let page = Meter(
    value: "0.5", children: [Meter(value: "0.2", fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: meter > meter: <meter> inside <meter>: move the <meter> out of the <meter>"
    ])
}

@Test func aVideoInsideAVideosFallbackIsRefused() {
  let inner = Video(resource: .src("/b.mp4"), fileID: "Pages/Jobs.swift", line: 42)
  let page = Video(resource: .src("/a.mp4"), fallback: [inner])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: video > video: <video> inside <video>: move the <video> out of the <video>"
    ])
}

@Test func aNoscriptInsideANoscriptIsRefused() {
  let page = Noscript(children: [Noscript(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: noscript > noscript: <noscript> inside <noscript>: move the <noscript> out of the <noscript>"
    ])
}

@Test func interactiveContentInsideASummaryPasses() {
  let page = Details(
    summary: Summary(children: [Text("More"), A(href: "/help", children: [Text("help")])]))
  #expect(lines(page) == [])
}

// MARK: - main

@Test func aMainInsideASectionIsRefused() {
  let page = Section(children: [Main(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: section > main: <main> inside <section>: a main stands only in body, div or an unnamed form: move it out of the <section>"
    ])
}

@Test func aMainInsideANamedFormIsRefused() {
  let page = Form(
    title: "Search", children: [Main(children: [], fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: form > main: <main> inside <form>: a main stands only in body, div or an unnamed form: move it out of the <form>"
    ])
}

@Test func aSecondVisibleMainIsRefused() {
  let page = document([
    Main(children: []), Div(children: [Main(children: [], fileID: "Pages/Jobs.swift", line: 42)]),
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body > div > main: a second visible <main>: keep one main, or give the others hidden: true"
    ])
  #expect(lines(document([Main(children: []), Main(hidden: true, children: [])])) == [])
}

// MARK: - ids

@Test func anIDWrittenTwiceIsRefused() {
  let page = Div(children: [
    Span(id: "row", children: []),
    Span(id: "row", children: [], fileID: "Pages/Jobs.swift", line: 42),
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: div > span:nth-of-type(2): id \"row\" written twice: give each element an id of its own, or build it from what makes the element unique"
    ])
}

@Test func aReferenceToAMissingIDIsRefusedOnADocument() {
  let page = document([
    Label(for: "email", children: [Text("Email")], fileID: "Pages/Jobs.swift", line: 42)
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body > label: for names id \"email\", which no element has: give the element it means that id, or drop the reference"
    ])
}

@Test func aFragmentDoesNotJudgeReferences() {
  #expect(lines(Label(for: "email", children: [Text("Email")])) == [])
}

@Test func anARIAReferenceToAMissingIDIsRefused() {
  let page = document([
    Input(aria: ARIA(describedby: ["hint"]), fileID: "Pages/Jobs.swift", line: 42)
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body > input: aria-describedby names id \"hint\", which no element has: give the element it means that id, or drop the reference"
    ])
}

@Test func anHtmxTargetToAMissingIDIsRefused() {
  let page = document([
    Button(hx: Hx(target: .id("list")), children: [], fileID: "Pages/Jobs.swift", line: 42)
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body > button: hx-target names id \"list\", which no element has: give the element it means that id, or drop the reference"
    ])
}

@Test func aFragmentLinkToAMissingIDIsRefused() {
  let page = document([
    A(href: "#", children: []), A(href: "#top", children: []),
    A(href: "#pricing", children: [], fileID: "Pages/Jobs.swift", line: 42),
  ])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body > a:nth-of-type(3): href \"#pricing\" names an id no element has: give the element it means id \"pricing\", or link elsewhere"
    ])
}

@Test func aTemplatesContentsAreAFragmentOfTheirOwn() {
  let page = document([
    Span(id: "row", children: []),
    Template(children: [Span(id: "row", children: []), Label(for: "elsewhere", children: [])]),
  ])
  #expect(lines(page) == [])
}

// MARK: - Structure

@Test func anImageWithoutASourceIsRefused() {
  let page = Img(alt: .text("Logo"), fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: img: <img> without src or srcset: give it src: or srcset:"
    ])
}

@Test func aSourceWithoutMediaOrTypeBeforeAnotherIsRefused() {
  let page = Picture(
    sources: [ImageSource(srcset: "/a.avif"), ImageSource(type: "image/webp", srcset: "/a.webp")],
    img: Img(alt: .text("Logo"), src: "/a.png"), fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: picture: <source> 1 is followed by another source but has no media or type, so the ones after it are never chosen: give it type:, or attributes: [Attribute(name: \"media\", value: …)]"
    ])
}

@Test func twoDefaultSubtitleTracksAreRefused() {
  let page = Video(
    resource: .src("/a.mp4"),
    tracks: [
      Track(
        src: "/en.vtt",
        attributes: [
          Attribute(name: "default", value: nil), Attribute(name: "kind", value: "captions"),
          Attribute(name: "srclang", value: "en"),
        ]),
      Track(
        src: "/fr.vtt",
        attributes: [
          Attribute(name: "default", value: nil), Attribute(name: "srclang", value: "fr"),
        ]),
    ], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: video: a second default <track> of kind subtitles or captions in one <video>: mark one of them default"
    ])
}

@Test func aSubtitleTrackWithoutALanguageIsRefused() {
  let page = Video(
    resource: .src("/a.mp4"), tracks: [Track(src: "/en.vtt", fileID: "Pages/Jobs.swift", line: 42)])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: video > track: <track> of kind subtitles without srclang: give it attributes: [Attribute(name: \"srclang\", value: \"en\")]"
    ])
}

@Test func aRowGroupHeaderOutsideARowGroupIsRefused() {
  let page = Table(
    rows: .rows([
      Tr(cells: [Th(scope: .rowgroup, children: [], fileID: "Pages/Jobs.swift", line: 42)])
    ]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: table > tr > th: <th scope=rowgroup> outside a row group: put its row in a Tbody, Thead or Tfoot, or give it scope: .row"
    ])
}

@Test func aColumnGroupHeaderOutsideAColumnGroupIsRefused() {
  let page = Table(
    colgroups: [Colgroup(cols: [Col()])],
    rows: .rows([
      Tr(cells: [
        Th(scope: .colgroup, children: []),
        Th(scope: .colgroup, children: [], fileID: "Pages/Jobs.swift", line: 42),
      ])
    ]))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: table > tr > th:nth-of-type(2): <th scope=colgroup> outside a column group: give the table a Colgroup over its column, or give it scope: .col"
    ])
}

@Test func aSecondBaseIsRefused() {
  let page = document(
    head: [Base(href: "/"), Base(href: "/app/", fileID: "Pages/Jobs.swift", line: 42)], [])
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: head > base:nth-of-type(2): a second <base>: keep one base element"
    ])
}

// MARK: - ARIA

@Test func ariaHiddenOnAFocusableElementIsRefused() {
  let page = Button(aria: ARIA(hidden: true), children: [], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: button: aria-hidden=\"true\" on a focusable <button>: drop it, or take the element out of the focus order"
    ])
}

@Test func ariaHiddenOnTheBodyIsRefused() {
  let page = Document(
    lang: "en", head: Head(title: "Jobs"),
    body: Body(aria: ARIA(hidden: true), fileID: "Pages/Jobs.swift", line: 42))
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: body: aria-hidden=\"true\" on <body>: drop it: the whole page would be hidden"
    ])
}

@Test func aRoleTheElementDoesNotAllowIsRefused() {
  let page = Button(role: .heading, children: [], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: button: role=heading on <button>: ARIA in HTML allows <button> only button, checkbox, combobox, gridcell, link, menuitem, menuitemcheckbox, menuitemradio, option, radio, separator, slider, switch, tab, treeitem: use one, or another element"
    ])
}

@Test func aRoleOnAnElementThatTakesNoneIsRefused() {
  let page = Input(type: .hidden, role: .button, fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: input: role=button on <input>: ARIA in HTML allows <input> no role: drop role:"
    ])
}

@Test func anARIAAttributeOnAnElementThatTakesNoneIsRefused() {
  let page = Input(type: .hidden, aria: ARIA(label: "Id"), fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: input: aria-label on <input>: ARIA in HTML allows <input> no aria-* attribute: drop it"
    ])
}

@Test func anARIAAttributeButHiddenOnABreakIsRefused() {
  let page = Br(aria: ARIA(label: "gap"), fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: br: aria-label on <br>: ARIA in HTML allows <br> only aria-hidden: drop it"
    ])
}

@Test func anARIAAttributeTheRoleDoesNotSupportIsRefused() {
  let page = Button(aria: ARIA(checked: .true), children: [], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: button: aria-checked on <button> of role button: role button does not support it: drop it, or give the element a role that does"
    ])
}

@Test func anARIAAttributeTheRoleProhibitsIsRefused() {
  let page = Span(aria: ARIA(label: "Status"), children: [], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: span: aria-label on <span> of role generic: WAI-ARIA prohibits it on role generic: drop it, or give the element a role that takes it"
    ])
}

@Test func anARIAAttributeOnAnElementWithNoRoleIsRefused() {
  let page = SVG(aria: ARIA(checked: .true), children: [], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: svg: aria-checked on <svg>, which has no role: only global aria-* attributes stand here: drop it, or give the element a role that takes it"
    ])
}

@Test func namingAnElementARIAInHTMLProhibitsNamingIsRefused() {
  let page = Code(aria: ARIA(label: "Snippet"), children: [], fileID: "Pages/Jobs.swift", line: 42)
  #expect(
    lines(page) == [
      "Pages/Jobs.swift:42: code: aria-label on <code> of role code: WAI-ARIA prohibits it on role code: drop it, or give the element a role that takes it"
    ])
}

// MARK: - Whole pages

/// A page as a site writes it: a header with navigation, a form with labelled fields and htmx, a table, a footer.
func jobsPage() -> Document {
  let search: ID = "search"
  let results: ID = "results"
  let hint: ID = "search-hint"
  return document(
    head: [
      Meta(name: "viewport", content: "width=device-width"),
      Link(href: "/site.css", rel: "stylesheet"),
    ],
    [
      Header(children: [
        Nav(
          aria: ARIA(label: "Main"),
          children: [
            Ul(items: [
              Li(children: [A(href: "/", children: [Text("Home")])]),
              Li(children: [A(href: "#jobs", children: [Text("Jobs")])]),
            ])
          ])
      ]),
      Main(children: [
        H1(children: [Text("Jobs")]),
        Form(
          action: "/jobs", method: .get,
          children: [
            Label(for: search, children: [Text("Search")]),
            Input(name: "q", type: .search, id: search, aria: ARIA(describedby: [hint])),
            P(id: hint, children: [Text("A title or a city.")]),
            Button(
              type: .submit, hx: Hx(request: .get("/jobs"), target: .id(results)),
              children: [Text("Search")]),
          ]),
        Section(
          id: "jobs",
          children: [
            H2(children: [Text("Open")]),
            Table(
              caption: Caption(children: [Text("Open jobs")]),
              head: Thead(rows: [
                Tr(cells: [
                  Th(scope: .col, children: [Text("Title")]),
                  Th(scope: .col, children: [Text("City")]),
                ])
              ]),
              rows: .bodies([
                Tbody(
                  id: results,
                  rows: [
                    Tr(cells: [Td(children: [Text("Baker")]), Td(children: [Text("Taipei")])])
                  ])
              ])),
          ]),
      ]),
      Footer(children: [P(children: [Small(children: [Text("2026")])])]),
    ])
}

@Test func aCleanPageHasNoRefusals() {
  #expect(lines(jobsPage()) == [])
}

@Test func readmesPageHasNoRefusals() {
  #expect(lines(page) == [])
}

@Test func theLargePagesHaveNoRefusals() {
  #expect(lines(largePage()) == [])
  #expect(lines(structuredPage()) == [])
  #expect(lines(interactivePage()) == [])
}
