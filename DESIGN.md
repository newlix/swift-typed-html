# TypedHTML: decisions and their reasons

Numbered and cited across the repository; a new decision takes the next number, a withdrawn one keeps its number and
says what replaced it.

## What it is for

Agents write the sites; a person rarely reads or writes this code. TypedHTML is judged by how early a mistake an agent
makes is refused, how plainly the refusal names the fix, and whether there is exactly one way to write each thing.
Brevity for a typist is not a goal.

Evidence that shaped it: the owner's Go sites, 2026-12-10, about 5,660 lines of HTML-rendering code. Their history holds
13 markup fixes: a class on the wrong element or one the stylesheet lacks, 4; a kit's markup written by hand beside the
kit's own, 5; a child the kit's CSS does not accept, 1; a duplicate id, 1; an id referred to under another spelling, 1;
an empty required value, 1; a heading level chosen by the caller, 1. 101 of their 119 untyped attributes were htmx's.

## Decisions

1. **One way to write each thing.** An element is its `init` with labeled arguments: no modifiers, no result builder,
   no second overload for the same markup. A parameter has a default only when the value may be absent (`nil`, an
   empty list); a required one has none, so leaving it out does not compile.
2. **Content categories are protocols**: `Metadata`, `Flow`, `PhrasingOrHeading: Flow`, `Phrasing: PhrasingOrHeading`,
   `Heading: PhrasingOrHeading` (`h1` to `h6`). An element's children are typed by the category its specification
   allows (`P(children: [any Phrasing])`), so a `div` in a `p` does not compile.
3. **Structure is fields, not children.** An element whose children are fixed kinds takes them by name, in document
   order: `Ul(items: [Li])`, `Table(caption:colgroups:head:rows:foot:)`, `Picture(sources:img:)`,
   `Document(lang:head:body:)`. Decision 18 says how they are built.
4. **A transparent element is two types**: `A` takes and is `Phrasing`; `ABlock` takes `Flow` and is `Flow` alone; so
   for `Ins` and `Del`. One generic `A<Child>` conforming to `Phrasing` when `Child == any Phrasing` and to `Flow`
   when `Child == any Flow` does not compile (Swift 6.4.2: "'Phrasing' requires the types 'any Phrasing' and 'any
   Flow' be equivalent"), and with `Flow` unconditional, a block child in an inline `A` is reported at the `A`'s
   initializer ("requires the types 'any Phrasing' and 'any Flow' be equivalent"), not at the child. With two types
   the error points at the child ("cannot convert value of type 'Div' to expected element type … 'any Phrasing'").
5. **A refusal names its fix.** Where the compiler's own words do not, an `@available(*, unavailable, message:)`
   overload says it: `P(children:)` given flow content reports "P takes Phrasing children: put a Flow element beside
   the P, or use Span" (seen on Swift 6.4.2, with the valid calls unaffected). An element that stands only in a
   parent's field has an unavailable `Flow` conformance saying where it goes (decision 18).
6. **Attribute values are typed.** An enumerated attribute is an enum with no string conversion (`InputType.email`);
   an id is `ID`, and an attribute that refers to an element (`for`, `aria-describedby`, `form`, `list`, htmx's
   targets) takes `ID`, never `String`, so a reference and its target are spelled by one value. Each element takes
   only the ARIA attributes ARIA in HTML allows it.
7. **A choice the markup requires is a required enum**: an `Img`'s `alt` is `.text(String)` or `.decorative`.
8. **Absence and repetition are `Optional` and `Array`**: each is a node of its element's category, writing nothing
   or its elements in order. They are the one way to leave a child out or repeat one; there is no fragment type.
9. **A component is a part**: a type conforming to `FlowPart` or `PhrasingPart` gives its `content` and stands where
   that category does. What the part writes itself is not a parameter of its `init`, so a caller cannot set it.
10. **Raw markup is behind SPI**: `Raw(reason:html:)` is visible only to a file that writes `@_spi(Raw) import
    TypedHTML`, and takes its reason, so every use is found by a search and explained where it stands.
11. **Rules over a whole page are checked in tests**: `Document.check()` walks the typed tree and returns refusals for
    what no type can hold (an interactive element inside `a` or `button`, a `form` inside a `form`, an id written
    twice, a reference to an id the document lacks), each with the node's path and its fix.
12. **Output is UTF-8 bytes** written by `HTMLWriter`, whose initializer and methods are internal: only TypedHTML's
    own types write, so nothing reaches the output unescaped but through `Raw`. Escaping works on bytes: `&`, `<`,
    `>` in text; `&`, `"` in a double-quoted attribute value. Rendering cannot fail and throws nothing.
13. **No Foundation, no environment.** The library uses the standard library alone, so its names (`Text`, `Data` is
    `DataElement`) never collide with a site's imports and it builds fast on Linux; the gate refuses an import of
    Foundation under `Sources/TypedHTML`.
14. **Elements are generated** from the WHATWG HTML index and ARIA in HTML, pinned with their dates; generated files
    start `// Code generated … DO NOT EDIT.` and a test compares them with what the generator writes. Names are the
    specification's in UpperCamelCase; a name Foundation has takes the suffix `Element`.
15. **What TypedHTML refuses at compile time is tested**: each `Tests/CompileFail/*.swift` must fail to typecheck
    against the built module with the error its first line names (`scripts/compile-fail.sh`, in the gate).

16. **An attribute's keywords are one enum per keyword list**, named for the attribute (`Dir`, `Loading`); with its
    element's name in front when another row of the attributes table defines the same name (`InputType` and
    `ButtonType`, `BdoDir` beside the global `Dir`, `FormAutocomplete`) or when Foundation has the bare name
    (`FormMethod`: `Method` is the Objective-C runtime's, which Foundation re-exports). Attributes with one list share
    the enum of the shortest-named (`formmethod` takes `FormMethod`, `formenctype` `Enctype`). "The empty string",
    which the index lists beside the keyword it stands for, is no case; a list the index leaves open (`button`'s
    `command`: "a custom command keyword") is `String`.
17. **Where the index is not followed exactly yet**, each a simplification a later stage may lift: the transparent
    elements but `a`, `ins` and `del` (`canvas`, `map`, `object`, `slot`) take and are `Phrasing`; a starred category,
    which holds under a condition (`link` and `meta` are phrasing only in the body), is not typed; `hidden` is a `Bool`
    (its `until-found` is not typed); a value the index gives no keywords or number for (`rel`, `srcset`, `sizes`,
    `referrerpolicy`, the autofill tokens of `autocomplete`, every floating-point number) is `String`; `img`'s `src`
    is optional, as embedded-content.html requires `src` or `srcset`, which no parameter's type holds yet.
18. **Decision 3's elements are generated from a table of fields.** `Sources/generate/Structure.swift` gives each its
    fields in document order, each `label: Type` defaulted only when an optional or an array (decision 1), after the
    element's attributes in the init, where the other elements take `children`; beside each entry, the pinned section
    it follows. The generator writes every element, its attributes from the index and its fields from that table, so
    each element is in one place, `Elements.generated.swift`. What a field holds that is not an element (`DlGroup`,
    `TableRows`, `FigureCaption`, `MediaResource`, `RubyParentheses`) and the protocols `TableCell` and
    `SelectOption` are written by hand in `Sources/TypedHTML/Structure.swift`. An element of no category (`Li`, `Td`,
    `Option`) conforms to `Node` alone, so it stands only in its parent's field, and has an unavailable `Flow`
    conformance whose message names those parents (decision 5): `Div(children: [Text("x"), Td(…)])` reports "Td is
    not flow content: put it in Tr", where the compiler alone said "cannot convert value of type 'Td' to expected
    element type … 'any Flow'" (Swift 6.4.2). An unavailable `Div(children: [Td])` overload would not catch a `Td`
    in an array of mixed elements; the conformance does.
19. **The document.** The `html` element is `Document(lang:head:body:)`, which writes `<!DOCTYPE html>` before its
    tag; there is no `Html`, as nothing else holds one. `lang` is required: a page that does not give its language
    is read aloud in the reader's own (WCAG 2, success criterion 3.1.1). `Head(title:children:)` writes `<meta
    charset="utf-8">` first, then a `title` from its required `title`: semantics.html requires exactly one title
    outside an iframe's `srcdoc`, and a page without one is announced by its address (WCAG 2, 2.4.2). So there is no
    `Title` type and `Meta` takes no `charset`, each a second way to write what `Head` writes. `Head` and `Body` stay
    types of their own, as each takes its element's attributes (`Body(class:)`). `Document` and `Head` take no global
    `title` attribute, which would read as the page's title; `Body`'s event handler attributes are not typed, as no
    element's are.
20. **One of several kinds is a protocol; one of several shapes is an enum.** A field that takes any of a few
    elements takes a protocol they conform to, as decision 2's categories do: `Tr(cells: [any TableCell])` (`Th`,
    `Td`), `Select(options: [any SelectOption])` (`Option`, `Optgroup`, `Hr`), `Hgroup(heading: any Heading)`, and
    `Summary` and `Legend` take `[any PhrasingOrHeading]`. An enum of the kinds would make each cell `.td(Td(…))`, a
    second word for what the type already says. A field whose content model is one of two shapes is an enum:
    `Table(rows:)` is `.bodies([Tbody])` or `.rows([Tr])`; `Figure(caption:)` `.first(Figcaption)` or `.last(…)`;
    `Video(resource:)` and `Audio(resource:)` `.src(URLValue)` or `.sources([MediaSource])`, as a media element with
    a `src` takes no `source`. An element whose requirements differ by parent is one type per parent, named from the
    index's description ("Image source for img or media source for video or audio"): `ImageSource`, in a `Picture`,
    requires `srcset` and takes the attributes embedded-content.html marks "(in picture)"; `MediaSource` requires
    `src`.
21. **One way where the specification has two.** "One or more" is a required first and a defaulted list of the
    others: `DlGroup(term:otherTerms:detail:otherDetails:)`, so a group lacking a term or a detail does not compile
    and the common group reads `DlGroup(term:detail:)`; an array with a precondition would trap at run time what the
    type refuses at compile time. A `Colgroup` takes `cols` and no `span` (`<colgroup span=2>` is `<colgroup><col
    span=2></colgroup>`). An `Option`'s text is its label, so it takes no `label` attribute. A `Ruby` is one base and
    one annotation (`Ruby(base:parentheses:annotation:)`): text-level-semantics.html writes a ruby of several
    segments and several rubies of one each as the other.
22. **Where the content models are not followed exactly yet**, each a simplification a later stage may lift:
    script-supporting elements, which nothing takes yet; a `dl`'s groups wrapped in `div`; a `select`'s `button`
    (with its `selectedcontent`), `div` and `noscript`, an `optgroup`'s `legend` (so its `label` is required, as the
    specification requires without one), an `option`'s content beyond text, a `datalist`'s phrasing-content form; a
    nested ruby, or several annotations on one base. `video` and `audio`, transparent, take and are `Phrasing`, as
    decision 17's transparent elements do. What no field's type can hold is decision 11's page check: the
    descendants `th`, `dt` and `caption` refuse (headings, sectioning content, `header`, `footer`; a table in a
    caption), "no media element descendants", a `source` followed by another needing `media` or `type`, a `track`'s
    `srclang` when its kind is subtitles, two default `track`s of one kind, a `th`'s `scope` naming a group it is not
    in, one `base` per head.

## Built so far

Decisions 1–9 and 12–22: the categories, `Text`, parts, `Optional` and `Array` as nodes, `HTMLWriter`, and 107 elements
of the index in 111 types (`ABlock`, `InsBlock`, `DelBlock`; `source` as `ImageSource` and `MediaSource`; `html` as
`Document`), with 21 keyword enums; `ol`'s `type` keywords are named for the states grouping-content.html gives them
(`OlType.upperRoman` is `I`). `swift run generate` prints the elements and attributes it leaves out. Not built: `script`
and `style` (raw text, needing a writer of their own), `template`, `noscript`, `math`, `svg` and `selectedcontent`;
`Raw` (10); the page check (11); the ARIA attributes (6, 14); the global attributes beyond `id`, `class`, `hidden`,
`lang`, `title`, `tabindex` and `dir`.

Decision 14's suffix falls on `DataElement` and `ProgressElement`, the names Foundation declares, found by
typechecking each public name's bare use beside `import Foundation` (Swift 6.4.2). A standard-library name takes none: TypedHTML's
`Span` shadows the standard library's `Span` in a file importing TypedHTML, with no ambiguity (seen on Swift 6.4.2,
with Foundation imported too); that file names the standard library's as `Swift.Span`. `InputType`'s 22 keywords are
read from the pinned input.html's keyword table. `form`'s `rel` has no row of the attributes table and is `String`.

Measured on this Mac (Swift 6.4.2, 2026-12-10), each the fastest of three runs after a first: `swift build --product
TypedHTML` into an empty scratch path takes 2.2 s (the generated file is 5,221 lines). With
`-debug-time-function-bodies` on `LargePageTests.swift`, its 613-node page of category elements, one expression,
typechecks in 19 ms, and its 490-node page of decision 3's elements in 6 ms.
