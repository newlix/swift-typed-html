# Pinned sources

What `swift run generate` reads and what the hand-written code cites; nothing is fetched when it runs. Each page's
`.date` file says when it was downloaded and the date the page or its server gives (the thirteen WHATWG pages
downloaded 2026-12-10, of the 9 December 2026 build; `forms.html` and `dom.html` later that day, of the 10 December
build).

- `indices.html` (https://html.spec.whatwg.org/multipage/indices.html): the elements table, the attributes table,
  and the element content categories table, which the generator reads for the page check's interactive (with its
  conditions), sectioning, heading and labelable elements (decision 33).
- `forms.html` (https://html.spec.whatwg.org/multipage/forms.html): the `form` and `label` elements' content models,
  which the page check holds (decision 33).
- `dom.html` (https://html.spec.whatwg.org/multipage/dom.html): the `id` attribute (unique in its tree) and custom
  data attributes' names, which `DataAttribute` and the page check hold (decisions 28 and 33).
- `input.html` (https://html.spec.whatwg.org/multipage/input.html): the `input` element's `type` keyword table.
- `form-elements.html` (https://html.spec.whatwg.org/multipage/form-elements.html) and
  `form-control-infrastructure.html` (https://html.spec.whatwg.org/multipage/form-control-infrastructure.html): the
  form elements' sections, for what an attribute requires (the `meter`'s `value`) and the `input` types they link to;
  form-elements.html also for the content models of `select`, `datalist`, `optgroup`, `option`, `fieldset` and
  `legend`.
- `grouping-content.html`: the `ol` element's `type` keyword table, which the generator reads for the keywords' state
  names, and the content models of the lists, `dl` and `figure`.
- `tables.html`, `embedded-content.html` (`picture`, `source`), `media.html` (`video`, `audio`, `track`),
  `semantics.html` (`html`, `head`), `interactive-elements.html` (`details`, `summary`), `text-level-semantics.html`
  (`ruby`), `sections.html` (`hgroup`): the content models and required attributes `Sources/generate/Structure.swift`
  follows (DESIGN.md decision 18).
- `scripting.html` (https://html.spec.whatwg.org/multipage/scripting.html): `script`, `noscript` and `template`, and
  the restrictions for contents of `script` elements that `InlineScript` holds (decision 29).
- `html-aria.html` (https://www.w3.org/TR/html-aria/, the W3C Recommendation of 11 August 2026): ARIA in HTML's
  "Rules of ARIA attribute usage by HTML element", which the generator reads for each element's `role:` and `aria:`
  (decision 25) and for the roles and `aria-*` the page check allows on each element (decision 33).
- `wai-aria-1.2.html` (https://www.w3.org/TR/wai-aria-1.2/, the W3C Recommendation of 6 June 2023): the roles and
  the states and properties, with their value types and values, which the generator reads for `Role` and `ARIA`
  (decision 23), and each role's supported and prohibited states and properties, for the page check (decision 33).
- `accname-1.2.html` (https://www.w3.org/TR/accname-1.2/, the W3C Working Draft of 4 November 2026) and
  `html-aam-1.0.html` (https://www.w3.org/TR/html-aam-1.0/, the W3C Working Draft of 4 December 2026): how a link's
  and a button's accessible name is computed, which the page check's name rule follows (decision 42).
- `syntax.html` and `parsing.html` (https://html.spec.whatwg.org/multipage/syntax.html, …/parsing.html): the raw
  text elements and the tokenizer, which the page check's reading of `Raw`'s ids approximates (decision 36).
- `browsing-the-web.html` (https://html.spec.whatwg.org/multipage/browsing-the-web.html): a URL's indicated part,
  for an `href` of `#id` (decision 36); `url.html` (https://url.spec.whatwg.org/), percent-decoding.
- `interaction.html` (https://html.spec.whatwg.org/multipage/interaction.html): `hidden` and inert subtrees, which
  take no focus (decision 36).
- `htmx/` with `htmx.date`: htmx's reference and the pages of the attributes `Hx` types (decision 27), the first
  seven copied from thtml's `spec/htmx/`. They name no version; npm's latest `htmx.org` was 2.0.11.
- `gomponents/`: maragu.dev/gomponents' `html` package (`html-elements.go`, `html-attributes.go`) and
  maragu.dev/gomponents-htmx's `htmx.go`, as text, at the versions `versions` names, with gomponents' MIT `LICENSE`;
  copied from thtml's `spec/gomponents/`. The generator reads the element and attribute names it emits from them
  (DESIGN.md decision 38).

The WHATWG HTML Living Standard, © WHATWG (Apple, Google, Mozilla, Microsoft), is licensed under the Creative Commons
Attribution 4.0 International License (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/). The W3C pages are
Copyright © World Wide Web Consortium, under the W3C Software and Document Notice and License
(https://www.w3.org/copyright/software-license-2023/). htmx's documentation is licensed with htmx under the
Zero-Clause BSD license (0BSD). gomponents' source is Copyright (c) Maragu ApS, under the MIT License in `gomponents/LICENSE`. These copies are unmodified.
