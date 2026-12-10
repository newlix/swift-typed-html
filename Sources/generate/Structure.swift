/// How a field of one of decision 3's elements is written.
enum FieldWrite: Equatable {
  /// The value's own `render(into:)`, in the field's place; an array's elements in order, an absent optional nothing.
  case content
  /// The `String` as escaped text.
  case text
  /// The `String` as escaped text inside an element of this name, written here (`head`'s `title`).
  case element(String)
  /// The value's `renderBefore(into:)` before the next field and its `renderAfter(into:)` after it (`Figure`'s
  /// caption around its content, `Ruby`'s parentheses around its annotation).
  case around
  /// The value's `renderAttributes(into:)` in the start tag, then its `render(into:)` here (`MediaResource`: a `src`
  /// attribute or `source` children).
  case attributesAndContent
  /// The `String` unescaped, as the text of a raw text element (`script`, `style`), which the init has checked holds
  /// nothing that would end the element (decision 29).
  case rawText
  /// Not written: an `InlineScript`'s `reason`, held for the reader of the code (decision 10).
  case notWritten
}

/// A named child of a structured element: the init's parameter `label: type`, defaulted only when the type is an
/// optional (`nil`) or an array (`[]`), as decision 1 says.
struct Field: Equatable {
  let label: String
  let type: String
  var write: FieldWrite = .content
}

/// One Swift type of an element whose children are fixed kinds (decision 18): its fields in document order replace
/// the index's Children column, which cannot say them.
struct Structure {
  /// Decision 14's name when nil.
  var typeName: String?
  /// The protocols the type conforms to; `Node` alone when empty, so it stands only in its parent's field.
  var conformances: [String] = []
  /// The index row's attributes this type takes, in this order, for an element made several types; all of them but
  /// `omittedAttributes`' when nil.
  var attributes: [String]?
  /// Attributes, global ones included, the type requires (no default).
  var required: Set<String> = []
  /// Global attributes this type does not take, each for a reason beside its entry.
  var omittedGlobals: Set<String> = []
  var fields: [Field]
  /// Markup written before the start tag.
  var beforeTag: String?
  /// Markup written first inside the element.
  var firstContent: String?
  /// A sentence added to the doc comment, for a type that is one of an element's several.
  var note: String?
  /// The parents this type stands in, where they are fewer than the index's Parents column says.
  var parents: [String]?
  /// The SPI the type is visible through (`Raw`, decision 10), or nil for a type every importer sees.
  var spi: String?
}

/// Decision 3's elements, each with the sections of the pinned pages its fields follow. An element of no category
/// that is not here (`li`, `td`, `dt`) takes its index row's Children column as any other.
let structures: [String: [Structure]] = [
  // grouping-content.html: "Zero or more li and script-supporting elements".
  "ul": [Structure(conformances: ["Flow"], fields: [Field(label: "items", type: "[Li]")])],
  "ol": [Structure(conformances: ["Flow"], fields: [Field(label: "items", type: "[Li]")])],
  "menu": [Structure(conformances: ["Flow"], fields: [Field(label: "items", type: "[Li]")])],
  // "Zero or more groups each consisting of one or more dt elements followed by one or more dd elements", or "one
  // or more div elements": either form for the whole list, `DlGroups` (decision 20).
  "dl": [Structure(conformances: ["Flow"], fields: [Field(label: "groups", type: "DlGroups")])],
  // A div is a flow container, or, as a dl's child, one group: "one or more dt elements followed by one or more dd
  // elements". One type per parent (decision 20): `DlDiv` stands only in `Dl(groups: .divs(…))`.
  "div": [
    Structure(conformances: ["Flow"], fields: [Field(label: "children", type: "[any Flow]")]),
    Structure(
      typeName: "DlDiv", fields: [Field(label: "group", type: "DlGroup")],
      note: "One group of a `Dl`, wrapped: what `Dl(groups: .divs(…))` takes.", parents: ["dl"]),
  ],
  // "figcaption followed by flow content", "flow content followed by figcaption", or flow content.
  "figure": [
    Structure(
      conformances: ["Flow"],
      fields: [
        Field(label: "caption", type: "FigureCaption?", write: .around),
        Field(label: "children", type: "[any Flow]"),
      ])
  ],
  // interactive-elements.html: "One summary element followed by flow content".
  "details": [
    Structure(
      conformances: ["Flow"],
      fields: [
        Field(label: "summary", type: "Summary"), Field(label: "children", type: "[any Flow]"),
      ])
  ],
  // "Phrasing content, optionally intermixed with heading content".
  "summary": [Structure(fields: [Field(label: "children", type: "[any PhrasingOrHeading]")])],
  // form-elements.html: "Optionally, a legend element, followed by flow content".
  "fieldset": [
    Structure(
      conformances: ["Flow"],
      fields: [
        Field(label: "legend", type: "Legend?"), Field(label: "children", type: "[any Flow]"),
      ])
  ],
  // Outside an optgroup, "Phrasing content, optionally intermixed with heading content"; a legend in an optgroup
  // is not built.
  "legend": [
    Structure(
      fields: [Field(label: "children", type: "[any PhrasingOrHeading]")], parents: ["fieldset"])
  ],
  // The select's option, optgroup and hr children; its button, div and noscript are not built (decision 22).
  "select": [
    Structure(
      conformances: ["Phrasing"], fields: [Field(label: "options", type: "[any SelectOption]")])
  ],
  // "Zero or more option and script-supporting elements"; the phrasing-content form is not built.
  "datalist": [
    Structure(conformances: ["Phrasing"], fields: [Field(label: "options", type: "[Option]")])
  ],
  // "The label attribute must be specified if the optgroup has no child legend element": with no legend built, the
  // label is required.
  "optgroup": [
    Structure(
      conformances: ["SelectOption"], required: ["label"],
      fields: [Field(label: "options", type: "[Option]")])
  ],
  "option": [
    Structure(
      conformances: ["SelectOption"],
      fields: [Field(label: "text", type: "String", write: .text)])
  ],
  // embedded-content.html: "Zero or more source elements, followed by one img element".
  "picture": [
    Structure(
      conformances: ["Phrasing"],
      fields: [Field(label: "sources", type: "[ImageSource]"), Field(label: "img", type: "Img")])
  ],
  // The source element's requirements "depend on whether the parent is a picture element or a media element": one
  // type for each (decision 20), the attributes each takes as the section's "(in picture)" says.
  "source": [
    Structure(
      typeName: "ImageSource", attributes: ["type", "media", "srcset", "sizes", "width", "height"],
      required: ["srcset"], fields: [],
      note:
        "The image source a `Picture` takes: in a picture, \"the srcset attribute must be present\".",
      parents: ["picture"]),
    Structure(
      typeName: "MediaSource", attributes: ["type", "media", "src"], required: ["src"], fields: [],
      note:
        "The media source a `Video` or an `Audio` takes: in a media element, the src attribute \"must be present\".",
      parents: ["video", "audio"]),
  ],
  // media.html: with a src, "zero or more track elements, then transparent"; without, "zero or more source elements,
  // then zero or more track elements, then transparent". Transparent is phrasing (decision 22).
  "video": [mediaStructure],
  "audio": [mediaStructure],
  // text-level-semantics.html: one base and one annotation, the rp form around it (decision 21).
  "ruby": [
    Structure(
      conformances: ["Phrasing"],
      fields: [
        Field(label: "base", type: "[any Phrasing]"),
        Field(label: "parentheses", type: "RubyParentheses?", write: .around),
        Field(label: "annotation", type: "Rt"),
      ])
  ],
  // sections.html: "Zero or more p elements, followed by one h1, h2, h3, h4, h5, or h6 element, followed by zero or
  // more p elements".
  "hgroup": [
    Structure(
      conformances: ["Flow", "PhrasingOrHeading"],
      fields: [
        Field(label: "before", type: "[P]"), Field(label: "heading", type: "any Heading"),
        Field(label: "after", type: "[P]"),
      ])
  ],
  // tables.html: caption?, colgroup*, thead?, (tbody* | tr+), tfoot?.
  "table": [
    Structure(
      conformances: ["Flow"],
      fields: [
        Field(label: "caption", type: "Caption?"), Field(label: "colgroups", type: "[Colgroup]"),
        Field(label: "head", type: "Thead?"), Field(label: "rows", type: "TableRows"),
        Field(label: "foot", type: "Tfoot?"),
      ])
  ],
  "colgroup": [Structure(fields: [Field(label: "cols", type: "[Col]")])],
  "thead": [Structure(fields: [Field(label: "rows", type: "[Tr]")])],
  "tbody": [Structure(fields: [Field(label: "rows", type: "[Tr]")])],
  "tfoot": [Structure(fields: [Field(label: "rows", type: "[Tr]")])],
  "tr": [Structure(fields: [Field(label: "cells", type: "[any TableCell]")])],
  // semantics.html: "A head element followed by a body element". The html element is `Document`, which writes the
  // doctype; its lang is required and its title attribute, which reads as the page's title, is not taken (decision 19).
  "html": [
    Structure(
      typeName: "Document", required: ["lang"], omittedGlobals: ["title"],
      fields: [Field(label: "head", type: "Head"), Field(label: "body", type: "Body")],
      beforeTag: "<!DOCTYPE html>")
  ],
  // "exactly one is a title element": the title is a required field, the charset meta written first (decision 19).
  // Head's title attribute would read as that title, so it is not taken.
  // scripting.html: a script with a src and an inline one require different things (decision 29): `Script` fetches
  // one (its content may only be "script documentation", which is not taken), `InlineScript` holds its source, which
  // runs code, so it is behind the Raw SPI as `Raw` is.
  "script": [
    Structure(
      typeName: "Script", conformances: ["Metadata", "Phrasing"],
      attributes: [
        "src", "type", "nomodule", "async", "defer", "crossorigin", "integrity", "referrerpolicy",
        "blocking", "fetchpriority",
      ],
      required: ["src"], fields: []),
    Structure(
      typeName: "InlineScript", conformances: ["Metadata", "Phrasing"], attributes: ["type"],
      fields: [
        Field(label: "reason", type: "String", write: .notWritten),
        Field(label: "source", type: "String", write: .rawText),
      ],
      note:
        "Code that runs where it stands, so it is behind the Raw SPI with a reason, as `Raw` is (decision 29).",
      spi: "Raw"),
  ],
  // "text that gives a conformant style sheet": raw text, which must not hold "</style".
  "style": [
    Structure(
      conformances: ["Metadata", "Flow"],
      fields: [Field(label: "source", type: "String", write: .rawText)])
  ],
  // "the template contents": a document fragment, of any node (decision 29).
  "template": [
    Structure(
      conformances: ["Metadata", "Phrasing"],
      fields: [Field(label: "children", type: "[any Node]")])
  ],
  // In the body, "transparent, but there must be no noscript element descendants": taken as flow, the place a page
  // gives its fallback; noscript in head is not built (decision 29).
  "noscript": [
    Structure(conformances: ["Flow"], fields: [Field(label: "children", type: "[any Flow]")])
  ],
  "head": [
    Structure(
      omittedGlobals: ["title"],
      fields: [
        Field(label: "title", type: "String", write: .element("title")),
        Field(label: "children", type: "[any Metadata]"),
      ],
      firstContent: "<meta charset=\"utf-8\">")
  ],
]

private let mediaStructure = Structure(
  conformances: ["Phrasing"],
  fields: [
    Field(label: "resource", type: "MediaResource", write: .attributesAndContent),
    Field(label: "tracks", type: "[Track]"),
    Field(label: "fallback", type: "[any Phrasing]"),
  ])

/// Protocols an element of the index's ordinary rows conforms to beside its category's, for the parent that takes it.
let extraConformances: [String: [String]] = [
  "th": ["TableCell"], "td": ["TableCell"], "hr": ["SelectOption"],
  "h1": ["Heading"], "h2": ["Heading"], "h3": ["Heading"], "h4": ["Heading"], "h5": ["Heading"],
  "h6": ["Heading"],
]

/// Attributes an element's index row lists that are not taken, each for its reason.
let omittedAttributes: [(element: String, attribute: String, reason: String)] = [
  ("meta", "charset", "Head writes <meta charset=\"utf-8\"> first (decision 19)"),
  ("video", "src", "MediaResource writes it (decision 20)"),
  ("audio", "src", "MediaResource writes it (decision 20)"),
  ("option", "label", "the option's text is its label, the one way to give it (decision 21)"),
  ("colgroup", "span", "a second way to write a <col span> inside it (decision 21)"),
]
