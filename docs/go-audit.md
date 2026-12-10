# Audit: shapes taken from the Go libraries (stage 10, 2026-12-10)

TypedHTML was built beside thtml (Go, typed structs over gomponents) and the Go kit ciderui. This audit asks of each
decision and public API shape whether its reason is Swift's (the language, the HTML/ARIA/htmx specifications, the
priorities in DESIGN.md, a measurement) or Go's (copied because thtml or gomponents wrote it so, or because a Go limit
forced the shape there). Which elements and attributes are offered (decision 38) is a choice of set, not of shape: it
stays gomponents' curated list plus additions with their needs, and only its text was rid of arguments from Go.

Verdicts: **keep** (the Swift reason is written in the decision), **changed**, **reworded** (the shape stays; the
decision's text argued from Go and no longer does). "Swift limit" marks a workaround Swift's own rules force, kept.

| Decision / shape | Go-shaped? | Swift reason or Go reason | Verdict |
|---|---|---|---|
| `Text("…")` for text | Yes | Go: a Go `string` cannot satisfy an interface with unexported methods, so thtml wraps it (`thtml.Text`). Swift conforms `String` to its own protocol | **changed** (41): a `String` is `Phrasing`; `Text` unavailable, naming the fix |
| 1. An element is a labeled `init`; children an array literal, no result builder | Partly: thtml has struct literals and slices, Go has no builders | Swift: labeled arguments are refused at compile time when missing or misspelled. The builder was measured: 315 ms (672 with `buildPartialBlock`) against 67 ms of type check for one 361-element page, diagnostics no better | keep, reason measured and written in 1 |
| 2. Categories are protocols (`Flow`, `Phrasing`, ...) | No | thtml uses interfaces with marker methods; Swift's protocol refinement and existential arrays are the language's own tool, and an unavailable conformance names the fix (5, 18) | keep |
| 3, 18, 20, 21. Structure as named fields and enums (`Table(rows: .bodies/.rows)`, `DlGroup(term:otherTerms:...)`) | No | thtml uses child unions (`TableChild`); Swift has sum types and labeled fields, so "one or more" and "one of two shapes" compile-time | keep |
| 4. `A`/`ABlock`, `Ins`/`InsBlock`, `Del`/`DelBlock` | Same shape as thtml, different cause | Swift limit: one generic `A<Child>` conditionally `Phrasing` or `Flow` does not compile, and with `Flow` unconditional the error points at the `A`, not the child (seen on 6.4.2) | keep (Swift limit) |
| 5. Unavailable overloads naming the fix | No | Go has no overloading; Swift's `@available(*, unavailable, message:)` | keep |
| 6, 19. `ID`, `Class`, `LanguageTag`, `CSSSelector` made from literals only | Names like thtml's; mechanism not | Swift: `ExpressibleByStringLiteral`/`Interpolation` with no `init(String)` refuses a `String` variable, which a Go named string type cannot. Swift limit: a literal's init cannot take its caller's line, and checking its text at compile time needs a macro (swift-syntax, refused by 35 and 40), so the value is checked and traps where the element takes it | keep (part Swift limit) |
| 6. `URLValue` | Name only | Swift: Foundation's `URL` would collide (13, 14); a computed URL is ordinary, so it takes `init(_ value: String)` | keep |
| 7. `Img(alt: Alt)` as `.text`/`.decorative` | No | thtml writes `Alt: ""`; Swift enum makes the choice required | keep |
| 8. `Optional` and `Array` as nodes | No | thtml has `FlowGroup`/`PhrasingGroup`; Swift's conditional conformance makes them nodes with no fragment type | keep |
| 9. Parts as `FlowPart`/`PhrasingPart` with `content: [any Flow]` | Names as thtml's | Swift limit: a protocol cannot refine `Flow` or `Phrasing` conditionally on an associated type, and `[any Flow]` is not itself `Flow` (an existential does not conform to its protocol), so one part protocol per category; the list lets `check()` and `typedhtml-lint` see a part | keep (Swift limit) |
| 10. `Raw(reason:html:)` behind `@_spi(Raw)` | Escape as thtml's `Raw`; gate not | Swift: SPI makes it invisible to a file that has not opted in, where thtml needs an analyzer's allowlist | keep |
| 11, 33, 36. The page check | Rules echo thtml's `CheckPage` | Each rule cites its WHATWG/ARIA section; the walk is over the typed tree with each element's call site (32), where thtml parses rendered markup. Shape and reasons are the specs' | keep |
| 12. `HTMLWriter` internal, `~Copyable` accumulators (35) | No | Swift's access control and noncopyable types; rendering cannot fail, so it neither throws nor returns an error as thtml's `Render(w) error` does | keep |
| 13, 14. Standard library only, generated from pinned specs, `DataElement`/`ProgressElement` | No | Swift: names Foundation declares collide; a Foundation-free library builds fast on Linux | keep (Swift limit for the suffixes) |
| 16. Keyword enums named `InputType`, `ButtonType`, `FormMethod` (flat, element prefix) | Looks like Go's lack of nested types | Swift: an enum is shared by every attribute with the same list (`formmethod` takes `FormMethod`), so it belongs to no element to nest in; `Input.Type` is the metatype; the call site writes `.email`, never the enum's name | keep |
| 17, 22. Simplifications (transparent elements as phrasing, ...) | Same list as thtml's | Each a content model no type holds yet; reasons are the index's conditions, not thtml's | keep |
| 23. One `ARIA` struct, fields without the prefix | Same grouping as thtml's `ARIA` | Swift: one optional parameter per element keeps each init's type check (37) and debug frame (31) small; `Bool?`/`ARIATristate?`/enums where thtml has `True`/`False`/`Mixed` constants | keep |
| 24. The globals typed | No | Reasons are accessibility, inline script and scope (shadow trees, microdata), each in Spec.swift | keep |
| 25. `role:` one `Role` enum, judged per element by the check | No | ARIA in HTML's rows hang on run-time values (an `a`'s `href`), so per-element enums would be wrong for some rows | keep |
| 26. A keyword `none` is `noPreload`, `noSwap` | No | Swift limit: `.none` given where an optional is taken is `Optional.none` and writes nothing | keep (Swift limit) |
| 27. `Hx` struct, `request:` one verb+URL, `HxSelector` enum, `Duration` timings | Grouping as thtml's `Hx`; values not | Swift: at most one request is an enum case (thtml has five URL fields); an extended selector is a sum type whose `.id(ID)` is the element's own value; `.nextSibling` because Swift refuses `case next` beside `case next(_:)` (Swift limit). The 19 typed are htmx's core attributes (but `hx-on*`, inline script, and the out-of-band ones, through `attributes:`) and eleven of its others; not thtml's 33 | keep |
| 28. `attributes: [Attribute]`, `dataset: [DataAttribute]` | Escape modelled on thtml's `Attrs`/`Dataset` | Swift: the name is a `StaticString`, a literal; the init traps at the caller's line on a name a parameter writes (thtml's analyzer refuses at lint time). Swift limit: a literal's text is not checked at compile time without a macro (35, 40), so the check is the first render's. `dataset:` is an array in written order, not thtml's map in name order | keep |
| 29. `Script`/`InlineScript`, `Style(source:)`, `Template(children: [any Node])` | No | scripting.html's restrictions; SPI for inline source as for `Raw` | keep |
| 30. The SVG subset, `SVGLength`, `PreserveAspectRatio` | No | Sum types for SVG's grammars; needs recorded | keep |
| 31, 37, 40. `Storage` per element, `nil` defaults, 100 elements a body | No | Swift's debug frames and type checker, measured | keep |
| 32. `fileID:line:` on every init, traps not throws | No | Swift's `#fileID` default arguments; a programmer's literal is a bug, so a trap at the caller's line (style decision 3); typed throws would put `try` on every element for errors only a literal causes | keep |
| 34, 35. Linux, values never change | No | Swift toolchains and Sendable | keep |
| 38. The emitted set: gomponents' list plus additions | The set, by the owner's choice; not a shape | A curated set many real sites use, the evidence of need. Its text called the additions "thtml's" and told thtml's own cut; both arguments from Go are gone, the needs and TypedHTML's measurements stay | **reworded** |
| 39. `ARIA.joined(with:)` (deleted at stage 11, no consumer left), `Class.name`, `ID.extended(by:)` | Text argued from ciderui's Go | The trap's reason is that a value one side writes and the other overwrites changes what the kit wires silently; it said "as ciderui's Go field panics". `Class.name`'s cited "thtml's analyzer" | **reworded** |
| "Evidence that shaped it" (the Go sites' 13 markup fixes, 119 untyped attributes) | No | Evidence of mistakes and use, not a shape | keep |

## Changes made at stage 10

- Decision 41, a `String` is text; `Text` unavailable with its fix (`Tests/CompileFail/text-type.swift`). Measured
  in DESIGN.md 41: `LargePageTests`' large and structured pages typecheck in 71 and 66 ms from 111 and 107, the
  interactive page 403 from 460; scopes 92,815 to 92,761; frames unchanged; the generated files unchanged.
- Decision 1 records the result builder measurement.
- Decisions 38 and 39 reworded; `Sources/generate/Additions.swift` no longer cites thtml's file.

## What swift-ciderui must change

Every `Text(x)` becomes `x` (`x` a `String`): `children: [Text(label)]` to `children: [label]`,
`children.append(Text(label))` to `children.append(label)`; an optional label needs no `.map`: `[detail]` writes
nothing for `nil`. About 42 calls in `Sources` (CiderConsole, CiderSite) and 52 in `Tests`, three of them in
`Tests/CompileFail`, to be converted too, as an unavailable `Text` would be reported beside the error each names. `Text(...)`
left anywhere fails with "a String is text: write "x" where Text("x") stood". Nothing else in its API use changes.
