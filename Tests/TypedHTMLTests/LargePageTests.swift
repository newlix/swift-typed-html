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
        H2(children: [Text("Part 0")]),
        P(children: [
          Text("Read "), A(href: "/p/0", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 0")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 0"), src: "/f/0.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 0")])]),
          ]),
        ABlock(
          href: "/more/0",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s1", class: ["part"],
      children: [
        H2(children: [Text("Part 1")]),
        P(children: [
          Text("Read "), A(href: "/p/1", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 1")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 1"), src: "/f/1.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 1")])]),
          ]),
        ABlock(
          href: "/more/1",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s2", class: ["part"],
      children: [
        H2(children: [Text("Part 2")]),
        P(children: [
          Text("Read "), A(href: "/p/2", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 2")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 2"), src: "/f/2.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 2")])]),
          ]),
        ABlock(
          href: "/more/2",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s3", class: ["part"],
      children: [
        H2(children: [Text("Part 3")]),
        P(children: [
          Text("Read "), A(href: "/p/3", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 3")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 3"), src: "/f/3.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 3")])]),
          ]),
        ABlock(
          href: "/more/3",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s4", class: ["part"],
      children: [
        H2(children: [Text("Part 4")]),
        P(children: [
          Text("Read "), A(href: "/p/4", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 4")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 4"), src: "/f/4.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 4")])]),
          ]),
        ABlock(
          href: "/more/4",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s5", class: ["part"],
      children: [
        H2(children: [Text("Part 5")]),
        P(children: [
          Text("Read "), A(href: "/p/5", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 5")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 5"), src: "/f/5.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 5")])]),
          ]),
        ABlock(
          href: "/more/5",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s6", class: ["part"],
      children: [
        H2(children: [Text("Part 6")]),
        P(children: [
          Text("Read "), A(href: "/p/6", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 6")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 6"), src: "/f/6.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 6")])]),
          ]),
        ABlock(
          href: "/more/6",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s7", class: ["part"],
      children: [
        H2(children: [Text("Part 7")]),
        P(children: [
          Text("Read "), A(href: "/p/7", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 7")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 7"), src: "/f/7.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 7")])]),
          ]),
        ABlock(
          href: "/more/7",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s8", class: ["part"],
      children: [
        H2(children: [Text("Part 8")]),
        P(children: [
          Text("Read "), A(href: "/p/8", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 8")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 8"), src: "/f/8.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 8")])]),
          ]),
        ABlock(
          href: "/more/8",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s9", class: ["part"],
      children: [
        H2(children: [Text("Part 9")]),
        P(children: [
          Text("Read "), A(href: "/p/9", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 9")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 9"), src: "/f/9.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 9")])]),
          ]),
        ABlock(
          href: "/more/9",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s10", class: ["part"],
      children: [
        H2(children: [Text("Part 10")]),
        P(children: [
          Text("Read "), A(href: "/p/10", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 10")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 10"), src: "/f/10.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 10")])]),
          ]),
        ABlock(
          href: "/more/10",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s11", class: ["part"],
      children: [
        H2(children: [Text("Part 11")]),
        P(children: [
          Text("Read "), A(href: "/p/11", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 11")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 11"), src: "/f/11.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 11")])]),
          ]),
        ABlock(
          href: "/more/11",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s12", class: ["part"],
      children: [
        H2(children: [Text("Part 12")]),
        P(children: [
          Text("Read "), A(href: "/p/12", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 12")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 12"), src: "/f/12.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 12")])]),
          ]),
        ABlock(
          href: "/more/12",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s13", class: ["part"],
      children: [
        H2(children: [Text("Part 13")]),
        P(children: [
          Text("Read "), A(href: "/p/13", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 13")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 13"), src: "/f/13.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 13")])]),
          ]),
        ABlock(
          href: "/more/13",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s14", class: ["part"],
      children: [
        H2(children: [Text("Part 14")]),
        P(children: [
          Text("Read "), A(href: "/p/14", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 14")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 14"), src: "/f/14.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 14")])]),
          ]),
        ABlock(
          href: "/more/14",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s15", class: ["part"],
      children: [
        H2(children: [Text("Part 15")]),
        P(children: [
          Text("Read "), A(href: "/p/15", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 15")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 15"), src: "/f/15.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 15")])]),
          ]),
        ABlock(
          href: "/more/15",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s16", class: ["part"],
      children: [
        H2(children: [Text("Part 16")]),
        P(children: [
          Text("Read "), A(href: "/p/16", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 16")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 16"), src: "/f/16.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 16")])]),
          ]),
        ABlock(
          href: "/more/16",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
    Section(
      id: "s17", class: ["part"],
      children: [
        H2(children: [Text("Part 17")]),
        P(children: [
          Text("Read "), A(href: "/p/17", children: [Text("the part")]), Text(" and "),
          Strong(children: [Text("its note")]), Text("."),
        ]),
        P(children: [
          Em(children: [Text("Short")]), Text(" text "), Code(children: [Text("x < 17")]),
        ]),
        Div(
          class: ["figure"],
          children: [
            Img(alt: .text("Figure 17"), src: "/f/17.png", width: 640, height: 480),
            P(children: [SpanElement(class: ["caption"], children: [Text("Caption 17")])]),
          ]),
        ABlock(
          href: "/more/17",
          children: [
            H3(children: [Text("More")]),
            P(children: [Text("Continue"), Br(), Small(children: [Text("2 min")])]),
          ]),
        Footer(children: [P(children: [Time(datetime: "2026-12-10", children: [Text("10 Dec")])])]),
      ]),
  ])
}

@Test func aLargePageWritesEveryElement() {
  let html = largePage().render()
  #expect(html.components(separatedBy: "<section").count - 1 == 18)
  #expect(html.components(separatedBy: "<img").count - 1 == 18)
  #expect(html.hasSuffix("</footer></section></main>"))
}
