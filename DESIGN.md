# TypedHTML: decisions and their reasons

Numbered and cited across the repository; a new decision takes the next number, a withdrawn one keeps its number and
says what replaced it.

## What it is for

Agents write the sites; a person rarely reads or writes this code. TypedHTML is judged by how early a mistake an agent
makes is refused, how plainly the refusal names the fix, and whether there is exactly one way to write each thing.
Brevity for a typist is not a goal. Its priorities, highest first: correctness (a page TypedHTML writes is the page the
caller meant, valid where it can say so); observability (a refusal names where it was written, decision 32); how fast
an agent's mistake is reported, with its fix (at compile time, else at the first render in a test, else by the page
check); then performance, which none of the three is traded for.

Evidence that shaped it: the owner's Go sites, 2026-12-10, about 5,660 lines of HTML-rendering code. Their history holds
13 markup fixes: a class on the wrong element or one the stylesheet lacks, 4; a kit's markup written by hand beside the
kit's own, 5; a child the kit's CSS does not accept, 1; a duplicate id, 1; an id referred to under another spelling, 1;
an empty required value, 1; a heading level chosen by the caller, 1. 101 of their 119 untyped attributes were htmx's.

## Decisions

1. **One way to write each thing.** An element is its `init` with labeled arguments: no modifiers, no result builder,
   no second overload for the same markup. A parameter has a default only when the value may be absent (`nil`, an
   empty list); a required one has none, so leaving it out does not compile. Children are an array literal, not a
   result builder, by measurement (Swift 6.4.2, 2026-12-10, `-debug-time-function-bodies`, fastest of three): a
   page of 40 sections, 361 elements and 320 strings, typechecks in 67 ms as arrays, 315 ms through a builder of
   `buildExpression` and a variadic `buildBlock`, 672 ms with `buildPartialBlock`; the builder's misplaced child is
   reported as well as the array's (an unavailable `buildExpression(_: any Flow)` names the fix as decision 5's
   overload does), so it buys nothing an agent needs and costs five times the type check.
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
   targets) takes `ID`, never `String`, so a reference and its target are spelled by one value. An element ARIA in
   HTML allows no `aria-*` attribute takes no `aria:`; which ones an element and its role allow is decision 25.
7. **A choice the markup requires is a required enum**: an `Img`'s `alt` is `.text(String)` or `.decorative`.
8. **Absence and repetition are `Optional` and `Array`**: each is a node of its element's category, writing nothing
   or its elements in order. They are the one way to leave a child out or repeat one; there is no fragment type.
9. **A component is a part**: a type conforming to `FlowPart` or `PhrasingPart` gives its `content`, a list
   (`[any Flow]`, `[any Phrasing]`), and stands where that category does; it writes the list in order, and the page
   check walks each of it (33). What the part writes itself is not a parameter of its `init`, so a caller cannot set
   it. Until stage 8 `content` was one associated type, so a part wrote one element: swift-ciderui's `TextField` (a
   label, an input, its help line) and `GlobalNav` (a skip link, then the nav) could not be parts and wrote their
   pieces in a `render` the check does not see into, and its `PillButton` and `Message`, which choose `<a>` or
   `<button>`, `<p>` or `<div>` at run time, were generic over the element only because the content's type had to
   be one. A list holds both, and is the one way: a part of one element gives a list of one, so there is no second
   protocol and no fragment type (decision 8). Measured (Swift 6.4.2, 2026-12-10): `LargePageTests`' pages, which
   hold no part, unchanged (92,524 constraint scopes, debug frames 37,568, 20,160 and 18,784 bytes before and after;
   typecheck 108, 103 and 433 ms against 111, 108 and 453, fastest of five, noise); its 613-node page written as a
   part's `[any Flow]` of one `Main` against the same `Main` returned by a function, 105 against 107 ms of type check
   (fastest of five) and 20,160 against 20,144 bytes of debug frame.
10. **Raw markup is behind SPI**: `Raw(reason:html:)` is visible only to a file that writes `@_spi(Raw) import
    TypedHTML`, and takes its reason, so every use is found by a search and explained where it stands.
11. **Rules over a whole page are checked in tests**: `Document.check()` walks the typed tree and returns refusals for
    what no type can hold (an interactive element inside `a` or `button`, a `form` inside a `form`, an id written
    twice, a reference to an id the document lacks), each with the node's path and its fix (decision 33).
12. **Output is UTF-8 bytes** written by `HTMLWriter`, whose initializer and methods are internal: only TypedHTML's
    own types write, so nothing reaches the output unescaped but through `Raw` and the raw text of `InlineScript` and
   `Style`, refused when it would end its element (decision 29). Escaping works on bytes: `&`, `<`,
    `>` in text; `&`, `"` in a double-quoted attribute value. Rendering cannot fail and throws nothing.
13. **No Foundation, no environment.** The library uses the standard library alone, so its names (`Data` is
    `DataElement`) never collide with a site's imports and it builds fast on Linux; decision 35's source rules refuse
    any `import` under `Sources/TypedHTML`.
14. **Elements are generated** from the WHATWG HTML index, ARIA in HTML and WAI-ARIA, pinned with their dates; generated files
    start `// Code generated … DO NOT EDIT.` and a test compares them with what the generator writes. Names are the
    specification's in UpperCamelCase; a name Foundation has takes the suffix `Element`.
15. **What TypedHTML refuses at compile time is tested**: each `Tests/CompileFail/*.swift` must fail to typecheck
    against the built module with the error its first line names (`scripts/compile-fail.sh`, in the gate).

16. **An attribute's keywords are one enum per keyword list**, named for the attribute (`Dir`, `Loading`); with its
    element's name in front when another row of the attributes table defines the same name (`InputType` and
    `ButtonType`, `FormAutocomplete`) or when Foundation has the bare name
    (`FormMethod`: `Method` is the Objective-C runtime's, which Foundation re-exports). Attributes with one list share
    the enum of the shortest-named (`formmethod` takes `FormMethod`, `formenctype` `Enctype`). "The empty string",
    which the index lists beside the keyword it stands for, is no case; a list the index leaves open (`button`'s
    `command`: "a custom command keyword") is `String`.
17. **Where the index is not followed exactly yet**, each a simplification a later stage may lift: the transparent
    elements but `a`, `ins` and `del` (`canvas`, `object`, `slot`) take and are `Phrasing`; a starred category,
    which holds under a condition (`link` and `meta` are phrasing only in the body), is not typed; `hidden` is a `Bool`
    (its `until-found` is not typed); a value the index gives no keywords or number for (`rel`, `srcset`, `sizes`,
    `referrerpolicy`, the autofill tokens of `autocomplete`, every floating-point number) is `String`; `img`'s `src`
    is optional, as embedded-content.html requires `src` or `srcset`, which no parameter's type holds yet.
18. **Decision 3's elements are generated from a table of fields.** `Sources/generate/Structure.swift` gives each its
    fields in document order, each `label: Type` defaulted only when an optional or an array (decision 1), after the
    element's attributes in the init, where the other elements take `children`; beside each entry, the pinned section
    it follows. The generator writes every element, its attributes from the index and its fields from that table, so
    each element is in one place, `Elements.generated.swift`. What a field holds that is not an element (`DlGroup`,
    `DlGroups`, `TableRows`, `FigureCaption`, `MediaResource`, `RubyParentheses`) and the protocols `TableCell` and
    `SelectOption` are written by hand in `Sources/TypedHTML/Structure.swift`. An element of no category (`Li`, `Td`,
    `Option`) conforms to `Node` alone, so it stands only in its parent's field, and has an unavailable `Flow`
    conformance whose message names those parents (decision 5): `Div(children: ["x", Td(…)])` reports "Td is
    not flow content: put it in Tr", where the compiler alone said "cannot convert value of type 'Td' to expected
    element type … 'any Flow'" (Swift 6.4.2). An unavailable `Div(children: [Td])` overload would not catch a `Td`
    in an array of mixed elements; the conformance does.
19. **The document.** The `html` element is `Document(lang:head:body:)`, which writes `<!DOCTYPE html>` before its
    tag; there is no `Html`, as nothing else holds one. `lang` is required: a page that does not give its language
    is read aloud in the reader's own (WCAG 2, success criterion 3.1.1). It is a `LanguageTag`, as every element's
    `lang` is (the index's "Valid BCP 47 language tag", generated as `ValueKind.languageTag`): made from a literal,
    interpolated or not, as `ID` is, so a `String` variable does not stand for one, and checked where the element
    takes it, trapping on that line (32) on what RFC 5646's syntax refuses short of its registry: empty, whitespace,
    `en_US`, a subtag over 8 characters, a first subtag of digits. A trap and not the page check: a literal's init
    cannot name its caller's line, the element's can, and an init reports at the first render where the check waits
    for a page's test. Its need: swift-ciderui's `Page` trapped an empty `lang` itself, as `Document(lang: "")`
    compiled and wrote `lang=""`. HTML's `lang=""` on an element, a language unknown, is refused too: no site needs
    it. `Head(title:children:)` writes `<meta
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
    `src`. So `div` is two types: `Div`, flow content, and `DlDiv`, one group of a `dl`
    (grouping-content.html: "one or more dt elements followed by one or more dd elements"), with the global
    attributes. A `Dl`'s groups are one shape for the whole list, `DlGroups`: `.bare([DlGroup])` or
    `.divs([DlDiv])`, as the specification allows either form but not both in one `dl`. Its need: swift-ciderui's
    `DescriptionList`, whose rows ciderui's dl.css lays out by `dl > div > dt`, spliced its `div`s in through `Raw` around the
    `Dt`s and `Dd`s.
21. **One way where the specification has two.** "One or more" is a required first and a defaulted list of the
    others: `DlGroup(term:otherTerms:detail:otherDetails:)`, so a group lacking a term or a detail does not compile
    and the common group reads `DlGroup(term:detail:)`; an array with a precondition would trap at run time what the
    type refuses at compile time. A `Colgroup` takes `cols` and no `span` (`<colgroup span=2>` is `<colgroup><col
    span=2></colgroup>`, the `col`'s `span` given through `attributes:`, decision 38). An `Option`'s text is its label, so it takes no `label` attribute. A `Ruby` is one base and
    one annotation (`Ruby(base:parentheses:annotation:)`): text-level-semantics.html writes a ruby of several
    segments and several rubies of one each as the other.
22. **Where the content models are not followed exactly yet**, each a simplification a later stage may lift:
    script-supporting elements (`Script`, `Template`) where a list, a table or a `select` takes them; a `select`'s
    `button`
    (with its `selectedcontent`), `div` and `noscript`, an `optgroup`'s `legend` (so its `label` is required, as the
    specification requires without one), an `option`'s content beyond text, a `datalist`'s phrasing-content form; a
    nested ruby, or several annotations on one base. `video` and `audio`, transparent, take and are `Phrasing`, as
    decision 17's transparent elements do. What no field's type can hold is decision 11's page check: the
    descendants `th`, `dt` and `caption` refuse (headings, sectioning content, `header`, `footer`; a table in a
    caption), "no media element descendants", a `source` followed by another needing `media` or `type`, a `track`'s
    `srclang` when its kind is subtitles, two default `track`s of one kind, a `th`'s `scope` naming a group it is not
    in, one `base` per head.

23. **ARIA is one `ARIA` struct, generated** from the pinned WAI-ARIA 1.2 (`spec/wai-aria-1.2.html`): a field per
    state and property, named without the prefix (`ARIA(label:)`, `describedby: [ID]`), in the specification's
    order, typed from its "Value:" row: true/false a `Bool` whose false writes nothing; true/false/undefined a
    `Bool?` (`expanded: false` writes `aria-expanded="false"`, a collapsed control); tristate `ARIATristate?`; an ID
    reference `ID?`, a list `[ID]`; integer `Int?`; number `String?` (decision 17); string `String?`; a token an enum
    named `ARIA` and the attribute (`ARIACurrent`), a token list an array of one. The value marked "(default)" is
    absence, so it is no case (`aria-current`'s `false`, `aria-live`'s `off`). The deprecated `aria-grabbed` and
    `aria-dropeffect` are not taken. One struct, not a struct per role: which states a role supports depends on the
    `role` an element is given at run time, and the role's implicit one on the element and its attributes (`a`
    with or without `href`), so per-role types would make the caller name the role twice; that check is the page
    check's (decision 25). Every public type of TypedHTML is a struct, `ARIA` and `Hx` (decision 27) included: a
    value outside, its values held inside by one internal final class of `let`s, as `Array` and `String` hold a
    buffer (decision 31). The root cause, measured: every element's init takes `aria: ARIA? = nil`, and a debug build
    keeps each argument a one-expression page passes, defaulted ones included, in the page function's stack frame.
    With `ARIA` a 46-field struct holding its fields, `Div` was 696 bytes and `LargePageTests`' three pages took
    590,032, 587,088 and 540,192 bytes of frame, over the 512 KB stack of the thread a test runs on (decision 31):
    signal 10, SIGBUS (Swift 6.4.2, debug; release builds reuse stack slots and passed). With the elements one
    reference and `ARIA` and `Hx` structs holding their fields, the frames were still 476,320, 481,648 and 429,760,
    each defaulted `aria:` a 416-byte `ARIA?` in the caller's frame; with each holding one reference, 8 bytes.
24. **The global attributes** typed are the index's but those recorded in `Sources/generate/Spec.swift`'s
    `omittedGlobalAttributes`, each with its reason, which a site writes through `attributes:` (decision 28):
    `accesskey` (its shortcuts collide with the browser's and screen readers'), microdata's `item*` (structured data
    is JSON-LD in an `InlineScript`), `style` (styles belong in the stylesheet, where a class names them; a
    custom property a page computes goes through `attributes:`), `slot`, `is` and `customelementregistry` (shadow
    trees and custom elements are not built), and `autocorrect` (its on/off list is a form's `autocomplete`'s, whose
    enum decision 16 would rename after it), `headingoffset`, `headingreset` and `writingsuggestions` (new; no site
    of the evidence uses one). Event handler attributes (`onclick`) are not taken: they run inline script; htmx and a
    `Script` file take their place, and `attributes:` refuses them. A keyword list of exactly `"true"` and `"false"`
    (`draggable`, `spellcheck`) is a `Bool?` written as the keyword, as absent and false differ.
25. **`role` is one `Role` enum and the page check judges it per element.** `Role` holds WAI-ARIA 1.2's roles an
    author may write (not abstract, not deprecated). ARIA in HTML's table (`spec/html-aria.html`) gives each
    element `role:` when a row of it allows a role other than its implicit one, and `aria:` and `hx:` when a row
    allows any `aria-*`; an element with several rows (`a` with and without `href`, `input` by type) takes what any
    row allows, as which row holds is a value set at run time. So `Meta`, `Script`, `Head`, `Document`,
    `Datalist`, `Template` take neither, `Body`, `Main`, `Legend`, `Picture` no `role:`. A role enum per element
    was not generated: the table's allowed roles hang on conditions (an `a`'s `href`, an `input`'s `type`, a
    `td`'s table's role, an `li`'s list's), so a per-element enum would be wrong for some rows; what a row allows
    beyond that (`picture` only `aria-hidden`, a role's supported states, NOT RECOMMENDED roles) is decision 11's.
26. **A keyword `none` is never a case named `none`**: Swift reads `.none` given where an optional is taken as
    `Optional.none` and only warns (Swift 6.4.2), so `Video(preload: .none)` wrote nothing. Its case is `no` and the
    enum's name (`Preload.noPreload`, `Inputmode.noInputmode`); a hand-written enum the same way (`Paint.noPaint`,
    `HxSwapStyle.noSwap`). `Role` has no `none`: it is `presentation`'s synonym, which `Role` has.
27. **htmx is `Hx`**, the `hx:` of every element that takes `aria:` (the elements a page shows; not `Head`'s
    children, `Script` or `Template`), from htmx's pinned pages (`spec/htmx/`, htmx 2.0.11). One request at most,
    so the verb and URL are one value, `request: .post("/x")`. An element named by htmx's extended selector is an
    `HxSelector`: `.id(ID)` writes `#id` escaped as `CSS.escape` does, `.closest`, `.find`, `.next`, `.previous`
    take a `CSSSelector` (a literal, as `ID` is); htmx's bare `next` and `previous` are `.nextSibling` and
    `.previousSibling`, as Swift refuses `case next` beside `case next(_:)` ("invalid redeclaration"). A `.css`
    that is one id or starts with htmx's keyword traps, naming the case to use. `swap` is `HxSwap(style, …)` with
    each modifier of hx-swap.html a parameter; `trigger` a list of `HxTrigger(event, …)` with hx-trigger.html's
    modifiers, `.every(_:)` for a poll and `.raw(_:)` for an event filter (JavaScript htmx evaluates) and what
    the parameters lack (`intersect`'s `root:`, `threshold:`); timings are the standard library's `Duration`, which
    is why the package needs macOS 13. `vals` and `headers` are `[String: String]` written as JSON in key order, so
    no value is spliced into JSON by hand; `pushURL` is `.true`, `.false` or `.url(…)`; `params`, `sync` enums of
    their pages' values; `confirm` a `String`. What the pages leave open stays `String`: a `CSSSelector`'s text, a
    `Paint.color`, an event filter. `hx-on*` is not taken (inline script) and `attributes:` refuses it; the htmx
    attributes `Hx` lacks (`hx-swap-oob`, `hx-ext`, `hx-select-oob`, `hx-replace-url`, `hx-preserve`, …) go through
    `attributes:`.
28. **Two escape hatches, neither a second way.** `attributes: [Attribute]` writes an attribute TypedHTML does not
    type, after the typed ones: `Attribute(name:value:)`, its name a `StaticString`, so a literal, its value
    escaped, nil writing the bare name. Every element takes it, and its init traps on a name the index lists on
    that element that TypedHTML types or leaves out by a decision (`Option`'s `label`, `Video`'s `src`), not one
    decision 38 does not emit, which it writes; a typed global, any
    `aria-*` or `role` (naming `aria:` or saying ARIA in HTML allows none), a name `Hx` writes, any `data-*`, an
    event handler, a name given twice, or a name with a capital or a character a name cannot hold. A capital is refused
    on SVG's elements too, its fix the name in lowercase: the tokenizer lowers every attribute name and gives an SVG
    element's back its capitals (parsing.html, "adjust SVG attributes", `pathlength` to `pathLength`), so the lowercase
    spelling is the same attribute and the one way. So an SVG element compares its typed names without case, and
    `attributes:` given `preserveaspectratio` on an `SVG` traps naming `preserveAspectRatio:`, where it wrote a second
    one. Accepting SVG's own capitals instead would need that table pinned and give each such name two spellings. `dataset:
    [DataAttribute]` writes `data-*`: `DataAttribute(name:value:)`, the name a literal without the prefix, in
    lowercase letters, digits, `-`, `_`, `.`; not `data:`, the name of `object`'s own `data` attribute, and refused
    when htmx would read it as an `Hx` attribute (`data-hx-post`). A runtime trap, not a compile error: the name
    is a literal, so the trap fires on the first render of the page, in its test. `Raw` (decision 10) stays the
    one way to write markup.
29. **Raw text elements.** A `script` with a `src` and one with its source require different things
    (scripting.html), so they are two types (decision 20): `Script(src:…)`, `src` required, with the index's
    attributes; `InlineScript(type:…, reason:, source:)`, behind the Raw SPI with a reason as `Raw` is, because its
    source runs as code, as dangerous as raw markup; a `<script src>` needs no SPI. `Style(source:)` is public: CSS
    runs no code. Each init traps on what would end or change its element, ASCII case-insensitively: in a script
    `<!--`, `<script` and `</script`, which scripting.html's "Restrictions for contents of script elements" says to
    escape (the message names `\x3C`); in a style `</style`. `Template(children: [any Node])` takes any node, an
    `Li` or a `Tr` included, as its contents are a fragment of their own. `Noscript(children: [any Flow])` is flow
    content: in the body it is transparent, and its use is a block of fallback; in `head`, where it holds
    metadata, it is not built (a page's styles do not depend on scripting being off).
30. **SVG is a hand-written subset** in `Sources/TypedHTML/SVG.swift`, as no pinned index lists SVG's elements:
    what sites draw and icon sets use (Lucide's elements and attributes): `SVG` (phrasing, writing `xmlns`; any
    `role:` and `aria:`, as ARIA in HTML allows), `G`, `Defs`, `SVGTitle`, `Path`, `Circle`, `Ellipse`, `Rect`,
    `Line`, `Polyline`, `Polygon`, `Use`. Each but `SVG` conforms to `SVGContent`, which only `SVG`, `G` and
    `Defs` take, and has an unavailable `Flow` conformance naming where it goes ("Path is SVG content: put it in
    SVG, G or Defs"). Numbers are `Double` written without `.0` (`r: 10`), unlike decision 17's HTML numbers: each
    is a plain number in SVG's grammar, and an icon's coordinates are numbers in the source it is copied from; path
    data and point lists are `String`; `viewBox` a `ViewBox`; `fill` and `stroke` a `Paint`, whose `.url(ID)`
    writes `url(#id)`; `stroke-linecap` and `-linejoin` enums. An `SVG`'s `width` and `height` and a `Line`'s `x1`, `y1`,
    `x2`, `y2` are an `SVGLength`, `.number(_:)`, `.em(_:)` or `.percent(_:)`: every Lucide icon is `width="1em"
    height="1em"` (ciderui's go/lucide), and ciderui's field error glyph `1.171em` by `0.995em`, which swift-ciderui
    wrote through `Raw` as a `Double` could not say them, so its icons took no class of the page's and the check did
    not see inside them. `.percent` came at stage 9 with its need: ciderui's console chart draws its grid as two
    `line`s across a box of no `viewBox`, `x2="100%"` and `y1="50%"` (go/console/chart.go's `gridLine`), which
    swift-ciderui wrote as one `Raw` constant. A `Line` coordinate is a length in SVG's grammar as a `svg`'s size is,
    so one type; the other shapes' coordinates stay numbers until a site needs one otherwise. No `.px` (a plain
    number is CSS pixels already). No literal
    conformance, so `width: 16` does not compile and a size says its unit, `.number(16)`: measured on
    `LargePageTests`' 48 SVGs written so (Swift 6.4.2, 2026-12-10), 92,524 constraint scopes to 92,719 and the
    interactive page 433 to 469 ms of type check (fastest of five, as close to noise as decision 38's runs). Lucide needs
    nothing else the subset lacks: its files draw with `path`, `circle`, `rect`, `line`, `ellipse`, `polyline` and
    `polygon` and the attributes the subset types (lucide-static 1.61.0's `icon-nodes.json`, counted 2026-12-10).
    `Use`'s and `Rect`'s `width` and `height` stay numbers, user units as an icon's coordinates are.
    `SVG(preserveAspectRatio:)` is a `PreserveAspectRatio`: `.noAlignment` (SVG's `none`, decision 26) or
    `.align(SVGAlignment, SVGMeetOrSlice)`, the attribute's grammar whole, as decision 16 types a keyword list whole:
    nine alignments, `meet` or `slice`. Its need: ciderui's chart stretches its plot's bars to the plot's box with
    `preserveAspectRatio="none"` (its console-chart examples), which swift-ciderui spliced after the rendered
    `<svg` through `Raw`, as `SVG` had no parameter and `attributes:` refuses a capital (28). The other
    presentation attributes (`opacity`, `transform`, `fill-rule`) go through `attributes:`; a shape's own `title`
    child is not built.

31. **An element is one reference.** Each element, generated or SVG's (decision 30; `SVGTitle`, one `String`,
    aside), and `ARIA` and `Hx`, is a struct holding one internal `final class Storage: Sendable` of `let`s (an
    element's attributes, its global attributes, where it was written (decision 32), its children or fields), which
    renders it: a value outside, one
    reference inside, as `Array` and `String` hold a buffer; the public inits are unchanged. A public class was the
    alternative for `ARIA` and `Hx` (one reference too), and is not taken: every public type stays a struct, so a
    caller never meets identity. Root cause: a debug build keeps every value a one-expression page builds in that
    function's stack frame, each element and each argument its init is given, defaulted ones included, and a test runs
    on a secondary thread with a 512 KB stack, as a site's handler does on Dispatch's threads. Measured by
    `scripts/frame-sizes.sh` (the sum of a function's `sub sp, sp, #…` in `objdump -d` of the debug test binary;
    Swift 6.4.2, arm64, 2026-12-10), the interactive, large and structured pages of `LargePageTests`: with elements
    holding their fields and `ARIA` and `Hx` classes, `Div` and `P` 288 bytes, `Input` 680, `Table` 1,168, the frames
    155,440, 133,664 and 129,280 bytes, about 260 bytes a node, so a page a few times larger overflows again; with
    `Storage` in every element, `ARIA` and `Hx`, each 8 bytes and the frames 38,752, 19,552 and 18,880, and 37,632,
    20,176 and 19,792 with decision 32's call sites (`ARIA` and
    `Hx` holding their fields instead: 476,320, 481,648, 429,760, decision 23). The gate fails a page's frame over
    64,000 bytes, half of musl's 128 KB thread stack below, the other half left to the render beneath it; the fields
    back in the elements' structs exceed it for all three. Rendering each page 1,000 times in release, the best of two runs of three: 22.3, 14.5 and
    87.1 ms before, 22.4, 16.0 and 78.0 ms after, 21.7, 14.9 and 74.9 ms with decision 32's call sites. Not taken,
    for performance alone: children held in the struct beside an attributes `Storage` that is `nil` when every
    attribute is at its default, so a bare element fits an existential's 24-byte inline buffer and costs no
    allocation; every element keeps where it was written instead (32).

    The 512 KB: `pthread_attr_getstacksize` of a new attribute gives 524,288 bytes, and `pthread_get_stacksize_np` of
    the current thread gives 536,576 inside a Swift Testing test (synchronous and `async`), a Foundation `Thread` and
    a `DispatchQueue.global()` block, against 8,372,224 on the main thread, which is what `ulimit -s` (8,176 KB)
    sets (macOS 27.2, 2026-12-10, printed by a test and a program built for it). So **a site writes a page as
    parts**: a part's content is its own function (`FlowPart.content`, evaluated when the page renders), and a page
    function composes parts, so a frame holds one part's elements and frames nest only as deep as parts do.

    On Linux (2026-12-10, arm64, a program printing `pthread_attr_getstacksize` of a new attribute and of
    `pthread_getattr_np` inside a new pthread, a `DispatchQueue.global()` block and a `Task.detached`): in the
    `swift:6.4.2` image, glibc, all four 8,388,608 bytes, glibc's default being `ulimit -s` (8,192 KB there); built
    with the Static Linux SDK 0.1.0 (musl 1.2.5) and run in `alpine:3` and `ubuntu:24.04`, a new attribute 131,072
    and each thread 133,736: **128 KB, the smallest**, and what a deployed site's handlers run on. A site raises it
    at link time, `swift build -Xlinker -z -Xlinker stack-size=1048576` (or `linkerSettings: [.unsafeFlags(["-Xlinker",
    "-z", "-Xlinker", "stack-size=1048576"])]` in its executable), which musl reads as the default of every new
    thread: each form seen giving all three 1,051,240 bytes. `StackTests` runs its pages on a thread made with 128 KB,
    so the claim holds in a debug build on either platform: the three `LargePageTests` pages render and check, and
    nesting held, measured in debug on a 128 KB thread, 250 levels of render and 100 of the check on macOS, 200 and
    75 under glibc (the check walks more frames per level); the tests assert 150 and 60, and 200 of both on 512 KB.
    The Static Linux SDK has no Swift Testing module, so the suite itself runs under glibc (decision 34).
32. **Every refusal names the caller's line.** Every element's init, generated or SVG's, and `ARIA`, `Hx`, `HxSwap`,
    `HxTrigger` (with `.every`), `Attribute`, `DataAttribute` and `Raw` end with `fileID: StaticString = #fileID, line: UInt =
    #line`, after the children, and an element keeps them in its `Storage`, so the page check names the line of the
    element a refusal is about; `ID.extended(by:)` (39) takes them too. A trap in one of those inits passes them to `precondition(_:_:file:line:)`, which
    prints `<fileID>:<line>: Precondition failed: <message>`: the line starts with the caller's place and a crash
    report points at it. `ID`, `Class`, `CSSSelector` and `LanguageTag` (19) are literals, whose init cannot take
    its caller's line, so they are checked where an element, `ARIA` or `Hx` takes them and trap naming that line. In an exit test the body
    runs in a function the macro writes, so `#line` there is the `#expect`'s line, which the tests assert.

    The place is kept in release builds too, unlike Flutter's track-widget-creation, Jetpack Compose's source
    information and React's `__source` and owner stacks, which keep it in development builds only: a crash report
    from a release build names the caller's line as a test's trap does, and stage 5 measured no cost to keeping it
    (decision 31: the three large pages' debug frames 37,632, 20,176 and 19,792 bytes against 38,752, 19,552 and
    18,880 without it, their release render 21.7, 14.9 and 74.9 ms against 22.4, 16.0 and 78.0, within noise).
33. **The page check.** `check() -> [Refusal]` on any node walks the typed tree, never the rendered string: each
    element's generated `walk` enters its name with the attributes its render writes (one `AttributeWriter` writes
    them for both), the place it was written (32), then its children in document order. A `Refusal`'s
    `description` is one line, `<fileID>:<line>: <path>: <problem>: <fix>`, the path from the fragment's root (a
    `Document`'s from `head` or `body`) with `#id` where the id is unique, else `:nth-of-type(n)` where a sibling
    shares the name. A whole `Document` is judged for references to ids too; any other node is a fragment, whose
    references may point outside it. A `template`'s contents are a fragment of their own. `Raw` (but the ids its
    markup writes, decision 36), the source of `InlineScript` and `Style`, and a node type of a site's own that is
    not a part are opaque: what they hold is not judged.

    Generated from the pinned pages where they are tables: indices.html's content categories (interactive content
    with its conditions, sectioning, heading, labelable), ARIA in HTML's rules table (each element's implicit role,
    allowed roles and allowed `aria-*`) and WAI-ARIA 1.2's role characteristics (supported, inherited and
    prohibited states and properties; `roletype`'s are the globals). Hand-written in `PageRules.swift`, each citing
    its section: the content models' refused descendants (`a`, `button`, `form`, `label`, `header`, `footer`,
    `address`, `th`, `dt`, `caption`, `dfn`, `progress`, `meter`, media fallback, `noscript`), a labelable element
    in a label not its control, `main`'s ancestors and one visible `main`, an id written twice, `img` without `src`
    or `srcset`, a `source` that hides the ones after it, one default `track` per kind, a subtitle `track`'s
    `srclang`, a `th`'s `scope` group, one `base`, `aria-hidden="true"` on a focusable element or `body`, a role or
    an `aria-*` the element or its role does not take, naming where ARIA in HTML prohibits it, and a reference to
    an id no element has (ID attributes, ARIA references, htmx `#id`, SVG `url(#id)`, `href="#id"` but `#` and
    `#top`).

    Not judged, each by a reason: interactive content in `summary` (its content model, phrasing and headings,
    restricts none); ARIA in HTML's rows whose roles hang on what the walk does not model (`li`, `td`, `th`, `tr`
    by their table's or list's role, `label`, `figure`, `div`, `summary`, custom elements: 11 rows); its prose
    rules outside the table (`aria-checked` on a checkbox `input`). A focusable element is decision 36's
    approximation of html-aria.html's definition, which hangs on the browser.

34. **Linux is proven by the gate.** `scripts/linux.sh` cross-compiles the library for `x86_64` and `aarch64`
    with the swift.org toolchain 6.4.2 and the Static Linux SDK 0.1.0 (the binary a site deploys), into
    `.build/static-linux`, apart from the Xcode toolchain's `.build`; a missing toolchain or SDK fails naming how to
    install it. It then runs the whole suite in Docker's official `swift:6.4.2` image (Ubuntu 26.04, arm64 on this
    Mac), the checkout mounted read-only and copied but its `.build` into the container, which builds and tests
    there; the container's `.build` is the named volume `swift-typed-html-linux-build`, so the Linux build is
    incremental (the step took 11.4 s building afresh, about 4 s after; a test planted failing was still caught). Nothing differed: the first run on Linux passed every test, the exit tests' traps included. Not run on
    Linux: the compile-fail snippets and the frame sizes, which read the Xcode toolchain's output, and
    `x86_64` tests, as the image runs native.

35. **A value never changes, and a render or a check reads nothing but the node.** So a page writes the same bytes
    and the same refusals in every run, and a value is safe to share across threads without a lock. Held three
    ways:
    - `Tests/SourceRulesTests` reads every file of `Sources/TypedHTML` and refuses, each as `<file>:<line>: <what>:
      <fix>`: `@unchecked` (a `Sendable` the compiler did not check), `nonisolated(unsafe)`, a stored `var` at file
      scope or a type's scope (stored properties are `let`), a stored `static var`, a `public` or `open` `class` or
      `actor`, any `import` (decision 13), and the names `impureNames` lists in one place, each with what it reaches:
      clocks (`Date`, `ContinuousClock`, `SuspendingClock`, `DispatchTime`, `clock_gettime`, `gettimeofday`,
      `mach_absolute_time`), randomness (`random`, `randomElement`, `shuffled`, `shuffle`,
      `SystemRandomNumberGenerator`, `arc4random`, `arc4random_uniform`, `UUID`), the file system (`FileManager`,
      `FileHandle`, `fopen`, `open(`), the network (`URLSession`) and the environment (`ProcessInfo`, `getenv`,
      `setenv`). Each is seen refusing a planted line, and the shapes it must leave alone (a computed `var`, a local
      `var`, one in a closure, a protocol's requirement, a string or a comment holding the words, `open` as a label)
      passing, in that target's tests; a stored `var` and a `shuffled()` planted in `Raw.swift` were refused by name
      and line. A small lexer, not swift-syntax (the package's first dependency, for one test), in the `SourceRules` target
      since stage 9, which decision 40's tool shares: it drops comments,
      reads a string literal as one token but the code in its `\( )`, and knows which `{` opens a type, so a `var`
      is judged only where it declares a stored property: a body of `get`/`set` is computed, an initial value, no
      body, or `willSet`/`didSet` is stored. A compile-time trick was not found: the compiler accepts a stored `var`
      in a `Sendable` struct. Swift 6 already refuses a stored `static var` ("not concurrency-safe because it is
      nonisolated global shared mutable state", seen on a plant), so that rule only says why earlier.
    - The one exception is by shape, not by name: a stored `var` stands in a `~Copyable` struct, whose one owner is
      the only one to see it change. Those are the accumulators of one pass: `HTMLWriter`'s bytes, and the page
      check's `PageWalker`, `ElementAttributes` and `PageState`; what they gather comes out as `let`s
      (`CheckedElement`'s children and `CheckedAttributes` are `let`, where the walker used to append to a class's
      `var children`).
    - `Package.swift` makes the compiler's `ExplicitSendable` warning an error for the library: a public type that
      does not say whether it is `Sendable` does not compile (seen on `HTMLWriter`, now `Sendable`), and the
      conformance it states is checked, `@unchecked` being refused above.
    `DeterminismTests` renders and checks each page of the suite twice (the three large pages, README's, a clean
    page and one with refusals) and compares; a random number planted in text's render and in each refusal's fix
    failed both. Within one process: a `Dictionary`'s or `Set`'s order differs between processes, which exact
    outputs in the tests hold (README's page, each rule's line).

36. **The page check refuses no valid markup it can read; what it cannot read, it lets pass.** A refusal of valid
    markup is a correctness bug, as it sends an agent to "fix" a correct page; a refusal missed is recorded and may
    stay. Each fixed below was seen refused by a test before its fix (`PageCheckValidMarkupTests`):
    - **An id `Raw` writes.** A reference to it was reported missing. The walk now enters a `Raw` as an element named
      `Raw` (a path reads `body > Raw`; `Raw` takes its caller's line, decision 32) that writes the ids its markup
      declares, read by `markupIDs` in `RawIDs.swift`: an approximation of parsing.html's tokenizer that reads each
      start tag's first `id`, its value double-quoted, single-quoted or unquoted, the attribute name in any ASCII
      case, and skips comments (`<!-->` too), doctypes, CDATA, end tags, the text of the raw text elements (`script`,
      `style`, `textarea`, `title`, `iframe`, `noembed`, `noframes`, `xmp`; `plaintext` to the end) and what a
      `template` holds, a fragment of its own. One written by both `Raw` and a typed element, or twice in `Raw`, is
      refused at the `Raw`. Approximations, each a missed refusal at worst: a value's numeric references and `&amp;`,
      `&lt;`, `&gt;`, `&quot;`, `&apos;` are decoded, other named ones kept as written (an id spelled `&eacute;` in
      `Raw` and `é` in a typed reference is reported missing: the one false refusal left, as a named reference in an
      id is rare and the full table, named-characters.html, is not pinned); markup a `Raw` leaves open or closes is not matched with the
      typed tree; `noscript`'s ids count, as typed `Noscript` children's do; the references `Raw`'s own markup makes
      are not judged.
    - **A hidden input in a label.** input.html makes an `input` labelable only "If the type attribute is not in the
      Hidden state"; the generated set of indices.html lists `input` whole, so `label` refused a hidden input
      before its control. `isLabelable` excludes it.
    - **`aria-hidden` on what takes no focus.** It was refused on `contenteditable="false"`, on a control under
      `inert` or `hidden` (interaction.html: neither is focused), on a control a disabled `fieldset` disables (but in
      its first `legend`, form-control-infrastructure.html), and on an `img` with `usemap`, which is interactive
      content but whose map's areas take the focus. Still approximate: `iframe`, `embed` and `audio`/`video` with
      `controls` count as focusable; an element hidden by CSS does not.
    - **A link to the fragment.** browsing-the-web.html's indicated part tries the fragment as written, then
      percent-decoded, and takes one that decodes to `top` in any ASCII case as the top of the document: `#TOP`
      and `#caf%C3%A9` for an `id` of `café` were refused.
    - **A `source`'s `media`** is stripped of ASCII whitespace and compared ASCII case-insensitively with `all`, as
      embedded-content.html says; Swift's `isWhitespace` also stripped a no-break space.
    A missed refusal fixed beside them: a `th scope=colgroup` is placed by tables.html's algorithm for processing
    rows, rowspans of the rows above in its group included, where its row's colspans alone placed it too far left.
    Kept, and not an approximation of the specification: `InlineScript` traps on any `<!--` (decision 29), which
    scripting.html allows when a `-->` follows; it is the escape the section itself recommends as "the easiest and
    safest way", and the trap names it.
37. **An absent optional parameter defaults to `nil`, though `.none` typechecks faster.** Measured with
    `-stats-output-dir`'s `Sema.NumConstraintScopes` (Swift 6.4.2, 2026-12-10): a call to an init of 40 `Int?`
    parameters defaulted to `nil`, given one argument, costs the caller's type check about 83 solver scopes, the same
    when left out; `= .none` 7, `= Int?.none` 4; 40 parameters `= 0`, `= false` or `= []` about 5 in all. So a bare
    `ARIA(hidden: true)` costs 66 scopes and a `Div` about 40 (6 and 6 with `.none`). Written `.none` everywhere,
    `LargePageTests.swift` fell from 93,036 scopes to 45,826 and its pages typechecked in 394, 96 and 97 ms from 455,
    113 and 106 (interactive, large, structured; the fastest of five runs, alternated with the commit before in a
    worktree). Not taken: the debug frames grew fourfold, the interactive page's from 37,632 bytes to 151,344, the
    large and structured pages' to 61,024 and 57,936, and `StackTests`' 128 KB thread died of SIGBUS (signal 10).
    A `nil` default is the compiler's nil-literal default, made inline at the call; any other default is a value
    the call keeps a debug stack slot for, one per parameter of every element (decision 31's cause again). The
    mechanism of the scopes is the compiler's (a `nil` default seems to enter each call's constraint system as a
    literal; a guess, not read in its source). Correctness ranks above how fast an error is reported, so
    `SourceRulesTests` refuses a parameter defaulted to `.none`, `Optional.none` or `T?.none`, naming this decision.

    Why the interactive page took four times the others: a one-expression page is one constraint system, and its
    cost grows faster than its size. The same page with 6, 12 and 24 of its cards typechecks in 38, 110 and 394 ms
    (with `.none` defaults; the scopes grow linearly, the time per scope with the system), and its cards carry more
    arguments than the other pages' elements: an `ARIA`, an `Hx`, two `SVG`s with a `ViewBox`, numbers and paints,
    each argument more type variables in the one system. 48 `SVG`s left empty took 213 ms, with their arguments but
    no children 361. Number literals were not it (`16.0` for `16`: 378 ms), nor the implicit members (`Paint.noPaint`
    for `.noPaint`: 432). Written as decision 31's parts, each card its own function, the page and its 24 cards
    typecheck in 87 ms in all, against 455 as one expression: a site that writes a page as parts gets its type
    errors five times sooner, beside the smaller frames.

38. **An element or attribute is emitted when gomponents offers it or a site needed it.** The generator writes an
    element of the index, and an attribute on each element whose row of the index lists it, only when
    maragu.dev/gomponents' `html` package (v1.4.0) has the name, or when it is a row of
    `Sources/generate/Additions.swift` naming the site or part that needs it. The set is a choice of what to offer,
    not a shape: gomponents' list is a curated set many real sites use, the owner's five among them, so it is the
    evidence of need; how each name is written (its type, its parameter, its keyword enum) is this library's own,
    from the index and the decisions above, never from the Go source. Its source is pinned in
    `spec/gomponents/` with its MIT license and `versions`, and the generator reads the names from its `g.El("…")`
    and `g.Attr("…")` calls as text (`Aria` and `Data` write a prefix: `aria:` and `dataset:` here). The additions,
    each with its need: `button`'s `command` and `commandfor` (ciderui's console dialog, which its button opens with
    no script) and `meta`'s `http-equiv` (ferry's page reloading itself); everything decisions 3 and 19 build is
    gomponents' already (`Document` is its `html`). The decisions before narrow it further (24's globals, 19's
    `charset`); ARIA (`aria:`, `role:`) and htmx (`hx:`) stay one parameter each (23, 25, 27), event handlers out.
    An addition gets in as a row with its need: an element of indices.html's elements table or an attribute of its
    attributes table (an `hx-*` one, a row of htmx's reference) that gomponents lacks. `GenerateTests` holds every
    emitted element and attribute name to gomponents' lists or an addition, refuses an addition with an empty need,
    a name gomponents has or one no pinned table lists (each seen on a planted row), and `swift run generate` will
    not write while an addition is wrong.

    What is not emitted: the elements `bdi`, `bdo` and `map` (and `math`, not built before), which a site writes
    through `Raw` until an addition brings one, and 56 attributes of the elements built, which `attributes:` now
    takes, as it refuses only what a parameter writes or a decision leaves out (28): among them `track`'s `kind`,
    `srclang` and `default`, `source`'s, `link`'s, `style`'s and `meta`'s `media`, `col`'s `span`, `ol`'s `start`
    and `reversed`, `td`'s and `th`'s `headers` (an ID reference the page check no longer resolves, written as
    text), `form`'s `novalidate`, `iframe`'s `sandbox`, `allow` and `srcdoc`, `img`'s `usemap`, `decoding` and
    `fetchpriority`, `meter`'s `low`, `high` and `optimum`, `object`'s `data`, `textarea`'s `wrap`, `input`'s and
    `select`'s `size` (`swift run generate` prints all of them). The page check's rules that read one (a subtitle
    track's `srclang`, one default track per kind, a source's `media`, a column's `span`, an `img`'s `usemap`) read
    it the same from `attributes:`, as the walk enters every attribute an element writes; their fixes name
    `attributes:`. The content models stay the whole index's, and so do the page check's tables (judged later by
    evidence): an element left out is written only through `Raw`, so no typed child of it can be.

    The cut is small, as event handlers and ARIA were never parameters of each element here (23, 24, 27): `Elements.generated.swift` 17,052 lines to
    16,157, 116 types to 113, 29 keyword enums to 19; the init's parameters (with `fileID` and `line`) `Div` 26 and
    `Button` 40 unchanged (each global it types and `command`/`commandfor` are gomponents' or an addition), `Input`
    60 to 55. Measured as decisions 31 and 37 did (Swift 6.4.2, 2026-12-10, alternated with a worktree of the commit
    before): `swift build --product TypedHTML` into an empty scratch path 3.15 s to 3.05 s (fastest of three after a
    first); `LargePageTests.swift`'s type check 93,036 constraint scopes to 92,524 and its pages 106, 105 and 429 ms
    to 113, 106 and 444 (large, structured, interactive; fastest of five): noise; the debug frames 20,176, 19,792 and
    37,632 bytes to 20,160, 18,784 and 37,568. The rule is taken for what each name rests on, not for size: every
    typed name has a site behind it, and a new one comes with its need.

39. **A kit's part derives its values from the page's.** A part builds its element from the page's attributes and its
    own (swift-ciderui's decision 4), so it may need to read or extend them; each operation came with that need, and
    goes when the need does.
    - `ARIA.joined(with:)`, stage 8 to 11, gave the properties of a part's ARIA and the page's, trapping when both set
      one. Its need was swift-ciderui's `TextField` (then `Field`), which wired `aria-describedby` and
      `aria-invalid` and took the page's `aria:`; since its stage D (its decision 19) no part that wires ARIA takes
      the page's, so a conflict does not compile, and `PillButton`, `ConsoleButton` and `ConsoleCheckbox`, which
      wire none, take the page's whole `ARIA`. With no consumer it was deleted at stage 11 (38's rule: a name with no
      need is not offered), with its tests. A part that needs the page's ARIA beside its own takes the properties
      it does not wire as parameters of its own.
    - `Class.name` is public: swift-ciderui's kit cannot refuse a site's class in its own namespace (`cui-`, ciderui's
      rule for its classes) without reading it. `URLValue` stays unreadable: a URL is compared with
      `==` (it is `Equatable`), which is all the kit does with one.
    - `ID.extended(by: ID, fileID:line:) -> ID` is the page's id followed by the kit's suffix: `email` and `"-error"`
      give `email-error`, an `"-option-\(place)"` interpolated as any `ID` is. It traps, naming the caller's line (32),
      when either part is not an id's one token, as an empty page's id would leave the suffix alone an id. Its need:
      swift-ciderui's `ConsoleDialog` and `ConsoleField` (and its site set's `TextField` and `OptionGroup`) build their
      lines' ids from the page's, so they took a `String` held to an id's rule by a check of their own, as an `ID`
      could not be extended; with this they take the page's `ID`, the one value its `Label(for:)` and references
      spell. Not a public getter, as `Class.name` is: the text would come back as an `ID` only by interpolation,
      `"\(id.value)-error"`, a second way to build one, and the suffix would go unchecked at the kit's line; nothing
      the kit does needs to read an id, only to derive one, and `ID` is `Equatable` for a comparison. A control's
      name from the same `ID` is `FormName(id)` (43).
    - `DataAttribute` stays unreadable (stage 11, swift-ciderui's decision 20). A part that writes `data-*` takes no
      `dataset:`; the one page data a kit needed (totality's confirmation data on a console button) is a type of the
      kit's own, `ConsoleButton.ScriptData(name:value:)`, which reads its name where it is made and refuses one the
      button writes on that value's line, then builds the `DataAttribute`. A getter here would serve only the shape
      that type replaced, the kit reading the page's attributes after the fact and refusing at the part's line, not
      the value's; and `dataset:` already traps on a name given twice, at the element's line.

40. **One body builds at most 100 elements**, held by `typedhtml-lint`, an executable this package exports, so a
    consuming package's gate runs `swift run typedhtml-lint <paths>` (with Swift alone: no plugin, which macOS
    sandboxes and asks permission for, and no swift-syntax, which a consumer would download and build; it runs on
    Linux, where `scripts/linux.sh` runs it). It reads each Swift file of the paths with the lexer decision 35's
    rules use (the `SourceRules` target, which the tool and `SourceRulesTests` share), counts in each function,
    `init`, computed property, accessor, stored property's initializer and closure body the inits it calls of
    TypedHTML's elements (`ElementNames.generated.swift`, which `swift run generate` writes from every type of
    `Sources/TypedHTML` that the page check walks, `Raw` included; a `String` is no element) and of the types the scanned files
    declare `FlowPart` or `PhrasingPart` (a part's init builds its content where it is called), and prints
    `<file>:<line>: <name> builds <n> elements in one body (limit 100): split it into parts, each its own function`,
    exiting 1. A block of `if`, `for`, `switch` and the like is its body's; a closure is a body of its own, as it
    is its own function and frame. `--exclude <path>=<reason>` leaves a file out with its reason beside it in the
    gate, refused without a reason or when it names no file scanned; `--counts` prints every body's count. Part
    names are gathered over all the paths of one run, so a part of a test target counts in another target's same
    name: a run is given the paths of the modules that build pages.

    Its need: decisions 31 and 37 measured that a one-expression page costs a debug frame and a type check that grow
    with its size, the type check faster than linearly, and that parts are the remedy; nothing refused the large
    body before a 128 KB thread overflowed or a type error took seconds to come. Measured (Swift 6.4.2, arm64,
    2026-12-10): `func page() -> Main`, one expression of a `Main` and a `Section` holding k of
    `LargePageTests`' interactive cards (an `Article` with `ARIA`, `Hx`, two `SVG`s: 16 elements a card, the
    heaviest arguments of the suite) or k of its large page's sections (20 plain elements each), counted by the
    tool; type check by `xcrun swiftc -swift-version 6 -typecheck -Xfrontend -debug-time-function-bodies`, fastest
    of three; debug frame by `swiftc -Onone -c` and decision 31's sum of `sub sp` in `objdump -d`:

    | elements (cards) | type check | frame | elements (sections) | type check | frame |
    |---|---|---|---|---|---|
    | 18 | 8 ms | 2,464 | 41 | 8 ms | 3,056 |
    | 34 | 15 ms | 4,240 | 81 | 15 ms | 5,200 |
    | 50 | 20 ms | 5,728 | 161 | 34 ms | 9,488 |
    | 66 | 28 ms | 7,200 | 241 | 70 ms | 13,776 |
    | 98 | 43 ms | 10,160 | 321 | 102 ms | 18,064 |
    | 130 | 93 ms | 13,120 | 481 | 211 ms | 26,640 |
    | 194 | 154 ms | 19,056 | 641 | 299 ms | 35,216 |
    | 258 | 312 ms | 24,976 | | | |
    | 386 | 476 ms | 36,816 | | | |

    The frame grows about 93 bytes an element with the cards' arguments and 54 with the sections', so decision
    31's 64,000 bytes is reached near 690 elements; the type check passes 100 ms near 130 cards' elements, where
    its curve bends. So the type check sets the limit: 100 elements cost at most about 45 ms and 10 KB of frame
    with the heaviest arguments measured, half the time and a sixth of the frame budget, leaving room for heavier
    elements than the suite has. A closure is its own frame but not its own type check: Swift solves a closure in
    an expression with that expression (SE-0326), so 12 cards each in a closure of their own took 120 ms against
    140 ms as one expression (decision 37: 24 cards as functions, 87 ms in all). So a part is a function, as the
    fix says, and a page of closures each under the limit is left to the backstop below. `LargePageTests.swift`, whose
    pages are 322 to 393 elements on purpose (decisions 31 and 37 measure them), is the one exclusion of the gate.

    The backstop: the targets no product holds (the tests and `generate`) build with `-Xfrontend
    -warn-long-expression-type-checking=2000`, an error as every warning is: seen refusing `LargePageTests`' pages
    at 100 ms, each 105 to 640 ms there. A time depends on the machine's load (the interactive page took 421 to 441
    ms alone and 628 to 640 ms in the gate's parallel build), so it is no rule, only a catch for an expression
    some ten times over the limit's that the count misses (closures, or no elements at all). It is in
    `Package.swift`, so every build of the gate's scripts has one set of flags and none rebuilds the others'; a
    consumer adds it the same way to its own targets no product holds, as a package used by URL refuses unsafe
    flags in what it builds.

41. **A `String` is text.** `String` conforms to `Phrasing`, writing itself escaped, so a child that is text is the
    string: `P(children: ["Read ", A(href: "/x", children: ["the note"]), "."])`, and an optional `String` writes
    nothing when `nil` (8). Until stage 10 text was `Text("…")`, a type wrapping a `String`, a shape whose only
    reason is a language whose string type cannot satisfy the library's interface; Swift lets the library conform the
    standard library's type to its own protocol (not a retroactive conformance: the protocol is TypedHTML's). So
    `Text` is gone, one way less, and kept as an unavailable type, itself phrasing so the compiler reports it before
    any conversion: `Text("x")` written from habit says "a String is text: write "x" where Text("x") stood"
    (`Tests/CompileFail/text-type.swift`). A `Substring`, a number or a `Character` is no text, so it does not compile
    (`P(children: [3])`), as `Text(3)` did not. Measured against the commit before (Swift 6.4.2, 2026-12-10, runs
    alternated with a worktree of it, fastest of fifteen; decision 37's command): `LargePageTests`' large and
    structured pages, mostly text, typecheck in 71 and 66 ms from 111 and 107, the interactive page in 403 from 460;
    92,815 constraint scopes to 92,761; the debug frames unchanged, 37,568, 20,160 and 18,784 bytes (a `String` and
    `Text` are both 16 bytes, inside an existential's inline buffer).

42. **Text a name requires is `Words`; a link or button with no name is refused.** `Words` is text that names or
    stands for something: made from a literal, interpolated or not, as `ID` is (`Words(text)` is unavailable, naming
    `"\(text)"`), and trapping where an element or `ARIA` takes it, naming that line (32), when it is empty or ASCII
    whitespace alone. It is the type of each parameter whose specification gives the text no meaning empty:
    `ARIA(label:)` (accname-1.2.html skips an aria-label that is empty "when trimmed of whitespace") and
    `roledescription:` (wai-aria-1.2.html: not exposed when "empty or contains only whitespace characters"), `Alt.text`
    (`alt=""` is `.decorative`, so an empty `.text` was its second spelling), `Head(title:)` (semantics.html: "Text
    that is not inter-element whitespace"), `SVGTitle(text:)`, `input`'s `alt` ("must contain a non-empty string"),
    `track`'s `label` ("must not be the empty string"), `optgroup`'s `label` (the group's name), and every element's
    `title`. dom.html gives `title=""` a meaning, "no advisory information", hiding an ancestor's; it is not written,
    as decision 19 does not write `lang=""`: no site needs it. `Words` is `Phrasing` too, written escaped as a
    `String` is, so a kit's label stands as a child (`Button(children: [label])`), and every element's init checks
    the `Words` among its children; a `String` child stays text that may be empty. The rest of the strings stay
    `String`: their empty value is no name (`aria-placeholder`, `aria-valuetext`, `value`, `placeholder`).

    Its need: swift-ciderui built its own `Words` (its decision 18), as `ARIA(label: "")`, an empty title and
    `.text("")` compiled and wrote a nameless control; with TypedHTML's, its `Words` and the one function that read
    it (`CallSite.text(of:_:)`) go. Not checked: `Words` standing bare in a part's content, outside any element, as no
    init takes it there and a part has no line; the page check below catches its usual harm.

    A name can also come out empty from parts that are each fine: a link of an icon alone. So the page check refuses
    an `a` with `href` and a `button` whose accessible name computes empty: wai-aria-1.2.html gives the link and
    button roles "Accessible Name Required: True", and html-aam-1.0.html computes their name from `aria-label` or
    `aria-labelledby`, a button's associated `label`s, the subtree (accname-1.2.html's Name From Content: text, an
    `img`'s alt, a descendant's aria-label, aria-labelledby or title, an SVG's `title`; nothing hidden), then
    `title`. Under decision 36, what it cannot read passes: a `Raw` or a site's own node in the subtree, the text an
    `aria-labelledby` names (not computed), CSS generated content (a name only there fails WCAG 2's F87 anyway). Not
    judged: an element not rendered when the page loads, which a script may fill before it is shown (in or under
    `hidden`, `inert`, `aria-hidden="true"` or `popover`, in a `dialog` without `open`, in a closed `details`
    outside its `summary`, in a `template`), as swift-ciderui's `ConsoleButton(action:id:)` is written empty for the
    page's script to name before its dialog opens; an `input` button, whose `value` names it; other roles that require a name. The pinned
    pages: `accname-1.2.html` and `html-aam-1.0.html`, W3C Working Drafts of 4 November and 4 December 2026.

    Measured (Swift 6.4.2, 2026-12-10, decision 37's command, alternated with the commit before, fastest of five):
    `LargePageTests`' large, structured and interactive pages typecheck in 72, 67 and 374 ms against 71, 65 and 397;
    the debug frames unchanged (37,568, 20,160, 18,784 bytes).

43. **A form control's name is a `FormName`, one value with its id.** `name` on `button`, `fieldset`, `input`,
    `output`, `select` and `textarea` (the index's row "Name of the element to use for form submission", which the
    generator reads) is a `FormName`: a literal, interpolated or not, or `FormName(id)`, the name an `ID` spells;
    `FormName(text)` is unavailable, naming both. It traps where the element takes it, naming that line (32), on the
    empty string and `isindex`, which form-control-infrastructure.html refuses. A name may hold what an id may not
    (`user[first name]`), so the conversion runs one way, `ID` to `FormName`; `ID` still has no getter (39). Its
    need: swift-ciderui's `TextField`, `OptionGroup`, `ConsoleField` and `ConsoleCheckbox` take a `String` name, from
    which `TextField` and `OptionGroup` make their id (`"\(name)"`), so the page cannot give the `ID` its `Label(for:)`
    and references spell; with this a part takes the page's `ID` and writes `Input(name: FormName(id), id: id)`. Not
    taken: `ID.formName`, a property on the id for one consumer of it (the API guidelines make a value-preserving
    conversion the target's unlabeled init); an `Input(nameAndID:)`, a second way to write `id`. The other `name`s
    (a `form`'s, a `details` group's, an `iframe`'s, `meta`'s) mean other things and stay `String`, no site having
    needed more.

44. **A kit's rule is its part's init, not the page check's.** swift-ciderui asked whether `check()` should take a
    kit's rules (two tabs of one `href`) and report them in its `file:line: path: problem: fix` line. It does not:
    a rule over what one part is given belongs in that part's init, which sees all of it (the tabs are one call's
    arguments), runs at every render rather than when a test calls `check()`, and traps naming the caller's line
    (32), the same place a refusal names. Rules passed to `check()` would be a check that runs only when a test
    remembers to pass them, and a protocol a kit conforms to would make the walk's internal tree public API. The
    rules only a whole page shows are the specifications', which `check()` judges. What a kit cannot hold this way
    is a rule over the site's own markup (ciderui's `CheckMarkup`: a kit's `cui-` class on an element the site
    builds itself); the walked tree cannot tell a kit's element from a site's, as a part passes the site's line to
    the elements it builds, so such a rule is a source rule, `typedhtml-lint`'s kind (40), built when a site needs it.

## Built so far

TypedHTML is complete for its scope: writing a page's HTML, htmx and ARIA from typed Swift values, refusing at compile
time what a type can hold, at the first render what an init can check (32), and in a page's test what only the whole
page shows (33, 36), with the standard library alone, on macOS and on Linux (34). Decisions 1–44 hold it; stage 8
answered the six lacks its first consumer, swift-ciderui, recorded (its decision 16): a part's content a list (9), an
`SVGLength` (30), `DlDiv` (20), `ARIA.joined(with:)` (deleted at stage 11) and `Class.name` (39), `LanguageTag`
(19); stage 9 the lacks of
its console set: `SVG(preserveAspectRatio:)` and a `Line`'s ends as `SVGLength`, `.percent` among them (30), the
SVG case of `attributes:` (28), `ID.extended(by:)` (39), and `typedhtml-lint`, the body size rule (40); stage 10 audited every shape for one taken from the Go libraries
beside it rather than from Swift (`docs/go-audit.md`): a `String` is text (41), and decision 1 records why children
are arrays, not a result builder; stage 11 answered the gaps of swift-ciderui's redesign (its decisions 18–23):
`Words` and the accessible name rule (42), `FormName` (43), no kit rules in the page check (44), `DataAttribute`
unread (39):

- The categories, `String` as text (41), parts (their content a list, 9), `Optional` and `Array` as nodes, `HTMLWriter`, and 108
  elements of the index in 114 generated types (`ABlock`, `InsBlock`, `DelBlock`; `source` as `ImageSource` and
  `MediaSource`; `script` as `Script` and `InlineScript`; `div` as `Div` and `DlDiv`; `html` as `Document`), with 19 keyword enums, each element and attribute gomponents' or an
  addition with its need (38); `ol`'s `type` keywords are named for the states
  grouping-content.html gives them (`OlType.upperRoman` is `I`). Every element takes the global attributes of
  decision 24, `dataset:` and `attributes:` (28), and where ARIA in HTML allows them `role:`, `aria:` and `hx:` (25,
  27); `ARIA.generated.swift` holds `Role` (80 roles), `ARIA` (46 states and properties) and its 9 value enums; `Hx`
  and its types, `Raw`, `Attribute`, `DataAttribute`, `LanguageTag`, `Words`, `FormName` and the SVG subset (30) are
  hand-written. `swift run generate`
  prints the elements and attributes it leaves out.
- Each element holds its values in one `Storage` (31): the three large pages' debug frames stay under half of musl's
  128 KB thread stack, and they render and check on such a thread; each keeps where it was written, and a trap
  names that line (32).
- The page check (11, 33, 36): `check()` on any node, 41 refusals hand-written in `PageRules.swift` over the tables
  `Check.generated.swift` holds (139 rows of ARIA in HTML, 81 roles' states and properties, the index's content
  categories), 75 tests of it, 12 of them on markup it once refused wrongly.
- Values never change and a render reads nothing but its node (35); an absent optional parameter defaults to `nil`,
  whose cost to a one-expression page's type check decision 37 measures, with parts as the remedy, which
  `typedhtml-lint` holds for a consumer's sources: at most 100 elements in one body (40).

Out of scope, each by a decision or as not built: MathML (`math`) and the customizable `select` (`selectedcontent`, a
`select`'s `button`, an `option`'s content beyond text); custom elements and shadow trees (`slot`, `is`,
`customelementregistry`); event handler attributes and `accesskey`, microdata, `style`, `autocorrect`,
`headingoffset`, `headingreset`, `writingsuggestions` (24, through `attributes:` where a site needs one); SVG beyond
the icon subset (30); the elements and attributes decision 38 does not emit (`bdi`, `bdo`, `map` through `Raw`,
the attributes through `attributes:`) until a site's need adds one; decisions 17's and 22's simplifications (the
transparent `canvas`, `object`, `slot`,
`video` and `audio` as phrasing, `link` and `meta` in the body, `hidden="until-found"`, floating-point numbers as
`String`, script-supporting elements in lists, tables and `select`, `noscript` in `head`, a
nested ruby); in the page check, what decision 33 does not judge and decision 36 leaves approximate, and the markup of
`Raw`, `InlineScript` and `Style` but `Raw`'s ids; a test run as a musl binary (the Static Linux SDK has no Swift
Testing) and on `x86_64` (compiled only).

Decision 14's suffix falls on `DataElement` and `ProgressElement`, the names Foundation declares, found by
typechecking each public name's bare use beside `import Foundation` (Swift 6.4.2); the names stage 4 added (`Attribute`,
`Role`, `Path`, `Rect`, `Line`, `Use`, `Style`, `Template`, …) were checked the same way and collide with none. A
standard-library name takes none: TypedHTML's `Span` shadows the standard library's `Span` in a file importing
TypedHTML, with no ambiguity (seen on Swift 6.4.2, with Foundation imported too); that file names the standard
library's as `Swift.Span`. `InputType`'s 22 keywords are read from the pinned input.html's keyword table. `form`'s
`rel` has no row of the attributes table and is `String`; `script`'s `type` is an open list ("a valid MIME type string
that is not a JavaScript MIME type essence"), so `String` (decision 16).

Measured on this Mac (Swift 6.4.2, 2026-12-10), each the fastest of three runs after a first, beside the commit
before stage 4 measured the same way in a worktree. `swift build --product TypedHTML` into an empty scratch path:
2.75 s, from 2.16 s (the generated files are 11,543 lines, from 5,221); 2.59 s after decision 31's `Storage`
(13,809 lines in `Elements.generated.swift`; 15,194 with decision 32's call sites, not timed again). The page
functions of `LargePageTests.swift`, each one expression, timed by `xcrun swiftc -swift-version 6 -typecheck -I <the
build's Modules> -F <the platform's Developer/Library/Frameworks> -plugin-path <the toolchain's
lib/swift/host/plugins/testing> -Xfrontend -debug-time-function-bodies`: at stage 4, the 613-node page of category
elements 107 ms, from 78 ms; the 490-node page of decision 3's elements 104 ms, from 72 ms; the 540-node page with
htmx, ARIA and SVG on most elements 428 ms (113, 106 and 455 ms at stage 6, in runs alternated with a worktree);
decision 37 says why the last takes four times the others. Stage 3 recorded 19 ms and 6 ms for the first two by a method it did not write
down; this command gives 78 ms and 72 ms for that same commit.
