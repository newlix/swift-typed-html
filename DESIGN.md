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
2. **Content categories are protocols**: `Metadata`, `Flow`, `Phrasing: Flow`. An element's children are typed by the
   category its specification allows (`P(children: [any Phrasing])`), so a `div` in a `p` does not compile.
3. **Structure is fields, not children.** An element whose children are fixed kinds takes them by name: `Ul(items:
   [Li])`, `Table(caption:head:bodies:foot:)`, `Picture(sources:img:)`, `Document(lang:head:body:)`.
4. **A transparent element is two types**: `A` takes and is `Phrasing`; `ABlock` takes `Flow` and is `Flow` alone; so
   for `Ins` and `Del`. One generic `A<Child>` conforming to `Phrasing` when `Child == any Phrasing` and to `Flow`
   when `Child == any Flow` does not compile (Swift 6.4.2: "'Phrasing' requires the types 'any Phrasing' and 'any
   Flow' be equivalent"), and with `Flow` unconditional, a block child in an inline `A` is reported at the `A`'s
   initializer ("requires the types 'any Phrasing' and 'any Flow' be equivalent"), not at the child. With two types
   the error points at the child ("cannot convert value of type 'Div' to expected element type … 'any Phrasing'").
5. **A refusal names its fix.** Where the compiler's own words do not, an `@available(*, unavailable, message:)`
   overload says it: `P(children:)` given flow content reports "P takes Phrasing children: put a Flow element beside
   the P, or use Span" (seen on Swift 6.4.2, with the valid calls unaffected).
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
    is optional, as only embedded-content.html, which is not pinned, requires it.

## Built so far

Decisions 1, 2, 4–9, 12–17: the categories, `Text`, parts, `Optional` and `Array` as nodes, `HTMLWriter`, and the 69
elements of the index whose children are a category, text or nothing (72 types with `ABlock`, `InsBlock`,
`DelBlock`), with 18 keyword enums. `swift run generate` prints the elements it leaves out. Not built: the elements
of decision 3 (those of no category, as `li` and `td`, and those whose children are named kinds, as `ul`, `table`,
`select`, `audio`, `html`); `script` and `style` (raw text, needing a writer of their own), `template`, `noscript`,
`math` and `svg`; `Raw` (10); the page check (11); the ARIA attributes (6, 14); the global attributes beyond `id`,
`class`, `hidden`, `lang`, `title`, `tabindex` and `dir`.

Decision 14's suffix falls on `DataElement` and `ProgressElement`, the names Foundation declares, found by
typechecking each generated name's bare use beside `import Foundation` (Swift 6.4.2). A standard-library name takes
none: TypedHTML's `Span` shadows the standard library's `Span` in a file importing TypedHTML, with no ambiguity (seen
on Swift 6.4.2, with Foundation imported too); that file names the standard library's as `Swift.Span`. `InputType`'s
22 keywords are read from the pinned input.html's keyword table. `form`'s `rel` has no row of
the attributes table and is `String`.

Measured on this Mac (Swift 6.4.2, 2026-12-10): `swift build --product TypedHTML` from an empty `.build` takes 3.0 s
(the generated file is 3,635 lines); the 613-node page of `LargePageTests.swift`, one expression, typechecks in 75 ms
(`-debug-time-function-bodies`).
