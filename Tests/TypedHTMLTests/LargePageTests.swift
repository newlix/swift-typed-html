import Foundation
import Testing
import TypedHTML

// A page of 613 nodes (each element and each Text one) written as one expression, as a site's page is: its
// type-check time is measured by hand (DESIGN.md, "Built so far") and its render checked here.

func largePage() -> Main {
  Main(children: [
    Section(
      id: "s0", class: ["part"],
      children: [
        H2(children: ["Part 0"]),
        P(children: [
          "Read ", A(href: "/p/0", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 0"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 0"), src: "/f/0.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 0"])]),
          ]),
        ABlock(
          href: "/more/0",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s1", class: ["part"],
      children: [
        H2(children: ["Part 1"]),
        P(children: [
          "Read ", A(href: "/p/1", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 1"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 1"), src: "/f/1.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 1"])]),
          ]),
        ABlock(
          href: "/more/1",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s2", class: ["part"],
      children: [
        H2(children: ["Part 2"]),
        P(children: [
          "Read ", A(href: "/p/2", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 2"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 2"), src: "/f/2.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 2"])]),
          ]),
        ABlock(
          href: "/more/2",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s3", class: ["part"],
      children: [
        H2(children: ["Part 3"]),
        P(children: [
          "Read ", A(href: "/p/3", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 3"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 3"), src: "/f/3.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 3"])]),
          ]),
        ABlock(
          href: "/more/3",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s4", class: ["part"],
      children: [
        H2(children: ["Part 4"]),
        P(children: [
          "Read ", A(href: "/p/4", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 4"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 4"), src: "/f/4.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 4"])]),
          ]),
        ABlock(
          href: "/more/4",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s5", class: ["part"],
      children: [
        H2(children: ["Part 5"]),
        P(children: [
          "Read ", A(href: "/p/5", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 5"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 5"), src: "/f/5.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 5"])]),
          ]),
        ABlock(
          href: "/more/5",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s6", class: ["part"],
      children: [
        H2(children: ["Part 6"]),
        P(children: [
          "Read ", A(href: "/p/6", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 6"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 6"), src: "/f/6.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 6"])]),
          ]),
        ABlock(
          href: "/more/6",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s7", class: ["part"],
      children: [
        H2(children: ["Part 7"]),
        P(children: [
          "Read ", A(href: "/p/7", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 7"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 7"), src: "/f/7.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 7"])]),
          ]),
        ABlock(
          href: "/more/7",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s8", class: ["part"],
      children: [
        H2(children: ["Part 8"]),
        P(children: [
          "Read ", A(href: "/p/8", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 8"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 8"), src: "/f/8.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 8"])]),
          ]),
        ABlock(
          href: "/more/8",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s9", class: ["part"],
      children: [
        H2(children: ["Part 9"]),
        P(children: [
          "Read ", A(href: "/p/9", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 9"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 9"), src: "/f/9.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 9"])]),
          ]),
        ABlock(
          href: "/more/9",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s10", class: ["part"],
      children: [
        H2(children: ["Part 10"]),
        P(children: [
          "Read ", A(href: "/p/10", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 10"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 10"), src: "/f/10.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 10"])]),
          ]),
        ABlock(
          href: "/more/10",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s11", class: ["part"],
      children: [
        H2(children: ["Part 11"]),
        P(children: [
          "Read ", A(href: "/p/11", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 11"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 11"), src: "/f/11.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 11"])]),
          ]),
        ABlock(
          href: "/more/11",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s12", class: ["part"],
      children: [
        H2(children: ["Part 12"]),
        P(children: [
          "Read ", A(href: "/p/12", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 12"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 12"), src: "/f/12.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 12"])]),
          ]),
        ABlock(
          href: "/more/12",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s13", class: ["part"],
      children: [
        H2(children: ["Part 13"]),
        P(children: [
          "Read ", A(href: "/p/13", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 13"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 13"), src: "/f/13.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 13"])]),
          ]),
        ABlock(
          href: "/more/13",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s14", class: ["part"],
      children: [
        H2(children: ["Part 14"]),
        P(children: [
          "Read ", A(href: "/p/14", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 14"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 14"), src: "/f/14.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 14"])]),
          ]),
        ABlock(
          href: "/more/14",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s15", class: ["part"],
      children: [
        H2(children: ["Part 15"]),
        P(children: [
          "Read ", A(href: "/p/15", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 15"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 15"), src: "/f/15.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 15"])]),
          ]),
        ABlock(
          href: "/more/15",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s16", class: ["part"],
      children: [
        H2(children: ["Part 16"]),
        P(children: [
          "Read ", A(href: "/p/16", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 16"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 16"), src: "/f/16.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 16"])]),
          ]),
        ABlock(
          href: "/more/16",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
    Section(
      id: "s17", class: ["part"],
      children: [
        H2(children: ["Part 17"]),
        P(children: [
          "Read ", A(href: "/p/17", children: ["the part"]), " and ",
          Strong(children: ["its note"]), ".",
        ]),
        P(children: [
          Em(children: ["Short"]), " text ", Code(children: ["x < 17"]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 17"), src: "/f/17.png", width: 640, height: 480),
            P(children: [Span(class: ["caption"], children: ["Caption 17"])]),
          ]),
        ABlock(
          href: "/more/17",
          children: [
            H3(children: ["More"]),
            P(children: ["Continue", Br(), Small(children: ["2 min"])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: ["10 Dec"])])]),
      ]),
  ])
}

@Test func aLargePageWritesEveryElement() {
  let html = largePage().render()
  #expect(html.components(separatedBy: "<section").count - 1 == 18)
  #expect(html.components(separatedBy: "<img").count - 1 == 18)
  #expect(html.hasSuffix("</footer></section></main>"))
}

// A page of the same size built from decision 3's structured elements, typechecked by hand beside `largePage`.
func structuredPage() -> Main {
  Main(children: [
    Table(
      caption: Caption(children: ["Totals"]),
      head: Thead(rows: [
        Tr(cells: [
          Th(scope: .col, children: ["Name"]), Th(scope: .col, children: ["Count"]),
          Th(scope: .col, children: ["Double"]),
        ])
      ]),
      rows: .bodies([
        Tbody(rows: [
          Tr(cells: [
            Th(scope: .row, children: ["Row 0"]), Td(children: ["0"]),
            Td(children: [Strong(children: ["0"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 1"]), Td(children: ["1"]),
            Td(children: [Strong(children: ["2"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 2"]), Td(children: ["2"]),
            Td(children: [Strong(children: ["4"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 3"]), Td(children: ["3"]),
            Td(children: [Strong(children: ["6"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 4"]), Td(children: ["4"]),
            Td(children: [Strong(children: ["8"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 5"]), Td(children: ["5"]),
            Td(children: [Strong(children: ["10"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 6"]), Td(children: ["6"]),
            Td(children: [Strong(children: ["12"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 7"]), Td(children: ["7"]),
            Td(children: [Strong(children: ["14"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 8"]), Td(children: ["8"]),
            Td(children: [Strong(children: ["16"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 9"]), Td(children: ["9"]),
            Td(children: [Strong(children: ["18"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 10"]), Td(children: ["10"]),
            Td(children: [Strong(children: ["20"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 11"]), Td(children: ["11"]),
            Td(children: [Strong(children: ["22"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 12"]), Td(children: ["12"]),
            Td(children: [Strong(children: ["24"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 13"]), Td(children: ["13"]),
            Td(children: [Strong(children: ["26"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 14"]), Td(children: ["14"]),
            Td(children: [Strong(children: ["28"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 15"]), Td(children: ["15"]),
            Td(children: [Strong(children: ["30"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 16"]), Td(children: ["16"]),
            Td(children: [Strong(children: ["32"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 17"]), Td(children: ["17"]),
            Td(children: [Strong(children: ["34"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 18"]), Td(children: ["18"]),
            Td(children: [Strong(children: ["36"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 19"]), Td(children: ["19"]),
            Td(children: [Strong(children: ["38"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 20"]), Td(children: ["20"]),
            Td(children: [Strong(children: ["40"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 21"]), Td(children: ["21"]),
            Td(children: [Strong(children: ["42"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 22"]), Td(children: ["22"]),
            Td(children: [Strong(children: ["44"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 23"]), Td(children: ["23"]),
            Td(children: [Strong(children: ["46"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 24"]), Td(children: ["24"]),
            Td(children: [Strong(children: ["48"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 25"]), Td(children: ["25"]),
            Td(children: [Strong(children: ["50"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 26"]), Td(children: ["26"]),
            Td(children: [Strong(children: ["52"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 27"]), Td(children: ["27"]),
            Td(children: [Strong(children: ["54"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 28"]), Td(children: ["28"]),
            Td(children: [Strong(children: ["56"])]),
          ]),
          Tr(cells: [
            Th(scope: .row, children: ["Row 29"]), Td(children: ["29"]),
            Td(children: [Strong(children: ["58"])]),
          ]),
        ])
      ]),
      foot: Tfoot(rows: [Tr(cells: [Td(colspan: 3, children: ["End"])])])),
    Ul(items: [
      Li(children: [A(href: "/i/0", children: ["Item 0"])]),
      Li(children: [A(href: "/i/1", children: ["Item 1"])]),
      Li(children: [A(href: "/i/2", children: ["Item 2"])]),
      Li(children: [A(href: "/i/3", children: ["Item 3"])]),
      Li(children: [A(href: "/i/4", children: ["Item 4"])]),
      Li(children: [A(href: "/i/5", children: ["Item 5"])]),
      Li(children: [A(href: "/i/6", children: ["Item 6"])]),
      Li(children: [A(href: "/i/7", children: ["Item 7"])]),
      Li(children: [A(href: "/i/8", children: ["Item 8"])]),
      Li(children: [A(href: "/i/9", children: ["Item 9"])]),
      Li(children: [A(href: "/i/10", children: ["Item 10"])]),
      Li(children: [A(href: "/i/11", children: ["Item 11"])]),
      Li(children: [A(href: "/i/12", children: ["Item 12"])]),
      Li(children: [A(href: "/i/13", children: ["Item 13"])]),
      Li(children: [A(href: "/i/14", children: ["Item 14"])]),
      Li(children: [A(href: "/i/15", children: ["Item 15"])]),
      Li(children: [A(href: "/i/16", children: ["Item 16"])]),
      Li(children: [A(href: "/i/17", children: ["Item 17"])]),
      Li(children: [A(href: "/i/18", children: ["Item 18"])]),
      Li(children: [A(href: "/i/19", children: ["Item 19"])]),
      Li(children: [A(href: "/i/20", children: ["Item 20"])]),
      Li(children: [A(href: "/i/21", children: ["Item 21"])]),
      Li(children: [A(href: "/i/22", children: ["Item 22"])]),
      Li(children: [A(href: "/i/23", children: ["Item 23"])]),
      Li(children: [A(href: "/i/24", children: ["Item 24"])]),
      Li(children: [A(href: "/i/25", children: ["Item 25"])]),
      Li(children: [A(href: "/i/26", children: ["Item 26"])]),
      Li(children: [A(href: "/i/27", children: ["Item 27"])]),
      Li(children: [A(href: "/i/28", children: ["Item 28"])]),
      Li(children: [A(href: "/i/29", children: ["Item 29"])]),
    ]),
    Dl(
      groups: .bare([
        DlGroup(
          term: Dt(children: ["Term 0"]),
          detail: Dd(children: [P(children: ["Detail 0"])])),
        DlGroup(
          term: Dt(children: ["Term 1"]),
          detail: Dd(children: [P(children: ["Detail 1"])])),
        DlGroup(
          term: Dt(children: ["Term 2"]),
          detail: Dd(children: [P(children: ["Detail 2"])])),
        DlGroup(
          term: Dt(children: ["Term 3"]),
          detail: Dd(children: [P(children: ["Detail 3"])])),
        DlGroup(
          term: Dt(children: ["Term 4"]),
          detail: Dd(children: [P(children: ["Detail 4"])])),
        DlGroup(
          term: Dt(children: ["Term 5"]),
          detail: Dd(children: [P(children: ["Detail 5"])])),
        DlGroup(
          term: Dt(children: ["Term 6"]),
          detail: Dd(children: [P(children: ["Detail 6"])])),
        DlGroup(
          term: Dt(children: ["Term 7"]),
          detail: Dd(children: [P(children: ["Detail 7"])])),
        DlGroup(
          term: Dt(children: ["Term 8"]),
          detail: Dd(children: [P(children: ["Detail 8"])])),
        DlGroup(
          term: Dt(children: ["Term 9"]),
          detail: Dd(children: [P(children: ["Detail 9"])])),
        DlGroup(
          term: Dt(children: ["Term 10"]),
          detail: Dd(children: [P(children: ["Detail 10"])])),
        DlGroup(
          term: Dt(children: ["Term 11"]),
          detail: Dd(children: [P(children: ["Detail 11"])])),
        DlGroup(
          term: Dt(children: ["Term 12"]),
          detail: Dd(children: [P(children: ["Detail 12"])])),
        DlGroup(
          term: Dt(children: ["Term 13"]),
          detail: Dd(children: [P(children: ["Detail 13"])])),
        DlGroup(
          term: Dt(children: ["Term 14"]),
          detail: Dd(children: [P(children: ["Detail 14"])])),
        DlGroup(
          term: Dt(children: ["Term 15"]),
          detail: Dd(children: [P(children: ["Detail 15"])])),
        DlGroup(
          term: Dt(children: ["Term 16"]),
          detail: Dd(children: [P(children: ["Detail 16"])])),
        DlGroup(
          term: Dt(children: ["Term 17"]),
          detail: Dd(children: [P(children: ["Detail 17"])])),
        DlGroup(
          term: Dt(children: ["Term 18"]),
          detail: Dd(children: [P(children: ["Detail 18"])])),
        DlGroup(
          term: Dt(children: ["Term 19"]),
          detail: Dd(children: [P(children: ["Detail 19"])])),
      ])),
    Details(
      summary: Summary(children: ["Pick"]),
      children: [
        Fieldset(
          legend: Legend(children: ["Choice"]),
          children: [
            Select(
              name: "choice",
              options: [
                Optgroup(
                  label: "Group 0",
                  options: [
                    Option(value: "0-0", text: "Choice 0-0"),
                    Option(value: "0-1", text: "Choice 0-1"),
                    Option(value: "0-2", text: "Choice 0-2"),
                    Option(value: "0-3", text: "Choice 0-3"),
                    Option(value: "0-4", text: "Choice 0-4"),
                    Option(value: "0-5", text: "Choice 0-5"),
                  ]),
                Optgroup(
                  label: "Group 1",
                  options: [
                    Option(value: "1-0", text: "Choice 1-0"),
                    Option(value: "1-1", text: "Choice 1-1"),
                    Option(value: "1-2", text: "Choice 1-2"),
                    Option(value: "1-3", text: "Choice 1-3"),
                    Option(value: "1-4", text: "Choice 1-4"),
                    Option(value: "1-5", text: "Choice 1-5"),
                  ]),
                Optgroup(
                  label: "Group 2",
                  options: [
                    Option(value: "2-0", text: "Choice 2-0"),
                    Option(value: "2-1", text: "Choice 2-1"),
                    Option(value: "2-2", text: "Choice 2-2"),
                    Option(value: "2-3", text: "Choice 2-3"),
                    Option(value: "2-4", text: "Choice 2-4"),
                    Option(value: "2-5", text: "Choice 2-5"),
                  ]),
                Optgroup(
                  label: "Group 3",
                  options: [
                    Option(value: "3-0", text: "Choice 3-0"),
                    Option(value: "3-1", text: "Choice 3-1"),
                    Option(value: "3-2", text: "Choice 3-2"),
                    Option(value: "3-3", text: "Choice 3-3"),
                    Option(value: "3-4", text: "Choice 3-4"),
                    Option(value: "3-5", text: "Choice 3-5"),
                  ]),
              ])
          ])
      ]),
    Figure(
      caption: .last(Figcaption(children: ["A chart"])),
      children: [
        Picture(
          sources: [ImageSource(type: "image/avif", srcset: "/c.avif")],
          img: Img(alt: .text("Chart"), src: "/c.png"))
      ]),
  ])
}

@Test func aStructuredPageWritesEveryRowItemGroupAndOption() {
  let html = structuredPage().render()
  #expect(html.components(separatedBy: "<tr>").count - 1 == 32)
  #expect(html.components(separatedBy: "<li>").count - 1 == 30)
  #expect(html.components(separatedBy: "<dt>").count - 1 == 20)
  #expect(html.components(separatedBy: "<option ").count - 1 == 24)
}

// A page of 540 nodes using htmx, ARIA and SVG on most elements, as a shop's card grid does: typechecked by hand beside
// `largePage` (DESIGN.md, "Built so far").
func interactivePage() -> Main {
  Main(
    hx: Hx(boost: true),
    children: [
      Nav(
        aria: ARIA(label: "Sections"),
        children: [
          Ul(
            role: .tablist,
            items: [
              Li(children: [
                A(href: "/", aria: ARIA(current: .page), children: ["All"])
              ]),
              Li(children: [A(href: "/new", children: ["New"])]),
            ]),
          Div(id: "cart", aria: ARIA(atomic: true, live: .polite), children: ["Cart empty"]),
        ]),
      Section(
        class: ["grid"], aria: ARIA(busy: false, label: "Products"),
        children: [
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-0-title"]),
            children: [
              H3(id: "card-0-title", children: ["Product 0"]),
              P(children: ["A short line about product 0."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-0-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/0/more"), target: .id("card-0-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-0-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "0"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-0", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-0", aria: ARIA(describedby: ["qty-0-help"])
                  ),
                  Small(id: "qty-0-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-1-title"]),
            children: [
              H3(id: "card-1-title", children: ["Product 1"]),
              P(children: ["A short line about product 1."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-1-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/1/more"), target: .id("card-1-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-1-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "1"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-1", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-1", aria: ARIA(describedby: ["qty-1-help"])
                  ),
                  Small(id: "qty-1-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-2-title"]),
            children: [
              H3(id: "card-2-title", children: ["Product 2"]),
              P(children: ["A short line about product 2."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-2-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/2/more"), target: .id("card-2-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-2-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "2"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-2", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-2", aria: ARIA(describedby: ["qty-2-help"])
                  ),
                  Small(id: "qty-2-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-3-title"]),
            children: [
              H3(id: "card-3-title", children: ["Product 3"]),
              P(children: ["A short line about product 3."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-3-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/3/more"), target: .id("card-3-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-3-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "3"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-3", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-3", aria: ARIA(describedby: ["qty-3-help"])
                  ),
                  Small(id: "qty-3-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-4-title"]),
            children: [
              H3(id: "card-4-title", children: ["Product 4"]),
              P(children: ["A short line about product 4."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-4-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/4/more"), target: .id("card-4-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-4-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "4"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-4", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-4", aria: ARIA(describedby: ["qty-4-help"])
                  ),
                  Small(id: "qty-4-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-5-title"]),
            children: [
              H3(id: "card-5-title", children: ["Product 5"]),
              P(children: ["A short line about product 5."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-5-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/5/more"), target: .id("card-5-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-5-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "5"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-5", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-5", aria: ARIA(describedby: ["qty-5-help"])
                  ),
                  Small(id: "qty-5-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-6-title"]),
            children: [
              H3(id: "card-6-title", children: ["Product 6"]),
              P(children: ["A short line about product 6."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-6-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/6/more"), target: .id("card-6-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-6-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "6"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-6", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-6", aria: ARIA(describedby: ["qty-6-help"])
                  ),
                  Small(id: "qty-6-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-7-title"]),
            children: [
              H3(id: "card-7-title", children: ["Product 7"]),
              P(children: ["A short line about product 7."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-7-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/7/more"), target: .id("card-7-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-7-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "7"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-7", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-7", aria: ARIA(describedby: ["qty-7-help"])
                  ),
                  Small(id: "qty-7-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-8-title"]),
            children: [
              H3(id: "card-8-title", children: ["Product 8"]),
              P(children: ["A short line about product 8."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-8-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/8/more"), target: .id("card-8-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-8-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "8"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-8", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-8", aria: ARIA(describedby: ["qty-8-help"])
                  ),
                  Small(id: "qty-8-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-9-title"]),
            children: [
              H3(id: "card-9-title", children: ["Product 9"]),
              P(children: ["A short line about product 9."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-9-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/9/more"), target: .id("card-9-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-9-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "9"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-9", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-9", aria: ARIA(describedby: ["qty-9-help"])
                  ),
                  Small(id: "qty-9-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-10-title"]),
            children: [
              H3(id: "card-10-title", children: ["Product 10"]),
              P(children: ["A short line about product 10."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-10-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/10/more"), target: .id("card-10-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-10-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "10"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-10", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-10",
                    aria: ARIA(describedby: ["qty-10-help"])),
                  Small(id: "qty-10-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-11-title"]),
            children: [
              H3(id: "card-11-title", children: ["Product 11"]),
              P(children: ["A short line about product 11."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-11-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/11/more"), target: .id("card-11-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-11-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "11"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-11", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-11",
                    aria: ARIA(describedby: ["qty-11-help"])),
                  Small(id: "qty-11-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-12-title"]),
            children: [
              H3(id: "card-12-title", children: ["Product 12"]),
              P(children: ["A short line about product 12."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-12-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/12/more"), target: .id("card-12-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-12-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "12"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-12", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-12",
                    aria: ARIA(describedby: ["qty-12-help"])),
                  Small(id: "qty-12-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-13-title"]),
            children: [
              H3(id: "card-13-title", children: ["Product 13"]),
              P(children: ["A short line about product 13."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-13-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/13/more"), target: .id("card-13-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-13-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "13"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-13", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-13",
                    aria: ARIA(describedby: ["qty-13-help"])),
                  Small(id: "qty-13-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-14-title"]),
            children: [
              H3(id: "card-14-title", children: ["Product 14"]),
              P(children: ["A short line about product 14."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-14-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/14/more"), target: .id("card-14-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-14-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "14"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-14", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-14",
                    aria: ARIA(describedby: ["qty-14-help"])),
                  Small(id: "qty-14-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-15-title"]),
            children: [
              H3(id: "card-15-title", children: ["Product 15"]),
              P(children: ["A short line about product 15."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-15-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/15/more"), target: .id("card-15-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-15-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "15"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-15", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-15",
                    aria: ARIA(describedby: ["qty-15-help"])),
                  Small(id: "qty-15-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-16-title"]),
            children: [
              H3(id: "card-16-title", children: ["Product 16"]),
              P(children: ["A short line about product 16."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-16-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/16/more"), target: .id("card-16-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-16-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "16"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-16", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-16",
                    aria: ARIA(describedby: ["qty-16-help"])),
                  Small(id: "qty-16-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-17-title"]),
            children: [
              H3(id: "card-17-title", children: ["Product 17"]),
              P(children: ["A short line about product 17."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-17-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/17/more"), target: .id("card-17-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-17-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "17"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-17", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-17",
                    aria: ARIA(describedby: ["qty-17-help"])),
                  Small(id: "qty-17-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-18-title"]),
            children: [
              H3(id: "card-18-title", children: ["Product 18"]),
              P(children: ["A short line about product 18."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-18-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/18/more"), target: .id("card-18-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-18-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "18"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-18", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-18",
                    aria: ARIA(describedby: ["qty-18-help"])),
                  Small(id: "qty-18-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-19-title"]),
            children: [
              H3(id: "card-19-title", children: ["Product 19"]),
              P(children: ["A short line about product 19."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-19-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/19/more"), target: .id("card-19-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-19-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "19"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-19", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-19",
                    aria: ARIA(describedby: ["qty-19-help"])),
                  Small(id: "qty-19-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-20-title"]),
            children: [
              H3(id: "card-20-title", children: ["Product 20"]),
              P(children: ["A short line about product 20."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-20-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/20/more"), target: .id("card-20-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-20-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "20"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-20", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-20",
                    aria: ARIA(describedby: ["qty-20-help"])),
                  Small(id: "qty-20-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-21-title"]),
            children: [
              H3(id: "card-21-title", children: ["Product 21"]),
              P(children: ["A short line about product 21."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-21-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/21/more"), target: .id("card-21-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-21-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "21"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-21", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-21",
                    aria: ARIA(describedby: ["qty-21-help"])),
                  Small(id: "qty-21-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-22-title"]),
            children: [
              H3(id: "card-22-title", children: ["Product 22"]),
              P(children: ["A short line about product 22."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-22-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/22/more"), target: .id("card-22-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-22-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "22"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-22", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-22",
                    aria: ARIA(describedby: ["qty-22-help"])),
                  Small(id: "qty-22-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
          Article(
            class: ["card"], aria: ARIA(labelledby: ["card-23-title"]),
            children: [
              H3(id: "card-23-title", children: ["Product 23"]),
              P(children: ["A short line about product 23."]),
              Button(
                type: .button,
                aria: ARIA(controls: ["card-23-more"], expanded: false),
                hx: Hx(
                  request: .get("/cards/23/more"), target: .id("card-23-more"),
                  swap: HxSwap(.innerHTML, settleDelay: .milliseconds(200)),
                  indicator: [.closest("article")]),
                children: [
                  SVG(
                    viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), width: .number(16),
                    height: .number(16),
                    fill: .noPaint, stroke: .currentColor, strokeWidth: 2, strokeLinecap: .round,
                    strokeLinejoin: .round, aria: ARIA(hidden: true),
                    children: [Path(d: "m6 9 6 6 6-6")]),
                  "More",
                ]),
              Div(id: "card-23-more", role: .region, aria: ARIA(live: .polite), children: []),
              Form(
                hx: Hx(
                  request: .post("/cart"), target: .id("cart"), swap: HxSwap(.outerHTML),
                  vals: ["product": "23"], disabledElt: [.find("button")]),
                children: [
                  Label(for: "qty-23", children: ["Quantity"]),
                  Input(
                    name: "qty", type: .number, id: "qty-23",
                    aria: ARIA(describedby: ["qty-23-help"])),
                  Small(id: "qty-23-help", children: ["Up to 9"]),
                  Button(
                    type: .submit,
                    children: [
                      SVG(
                        viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24),
                        width: .number(16),
                        height: .number(16),
                        fill: .noPaint, stroke: .currentColor, strokeWidth: 2,
                        aria: ARIA(hidden: true),
                        children: [
                          Circle(cx: 8, cy: 21, r: 1), Circle(cx: 19, cy: 21, r: 1),
                          Path(
                            d:
                              "M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"
                          ),
                        ]),
                      "Add",
                    ]),
                ]),
            ]),
        ]),
    ])
}

@Test func anInteractivePageWritesEveryCard() {
  let html = interactivePage().render()
  #expect(html.components(separatedBy: "<article").count - 1 == 24)
  #expect(html.components(separatedBy: "<svg").count - 1 == 48)
  #expect(html.components(separatedBy: "hx-target=\"#cart\"").count - 1 == 24)
  #expect(html.hasSuffix("</form></article></section></main>"))
}
