# Pinned sources

What `swift run generate` reads and what the hand-written code cites; nothing is fetched when it runs. Each page's
`.date` file says when it was downloaded and the date the page or its server gives (the thirteen WHATWG pages
downloaded 2026-12-10, of the 9 December 2026 build).

- `indices.html` (https://html.spec.whatwg.org/multipage/indices.html): the elements table and the attributes table.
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
  (decision 25).
- `wai-aria-1.2.html` (https://www.w3.org/TR/wai-aria-1.2/, the W3C Recommendation of 6 June 2023): the roles and
  the states and properties, with their value types and values, which the generator reads for `Role` and `ARIA`
  (decision 23).
- `htmx/` with `htmx.date`: htmx's reference and the pages of the attributes `Hx` types (decision 27), the first
  seven copied from thtml's `spec/htmx/`. They name no version; npm's latest `htmx.org` was 2.0.11.

The WHATWG HTML Living Standard, © WHATWG (Apple, Google, Mozilla, Microsoft), is licensed under the Creative Commons
Attribution 4.0 International License (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/). The W3C pages are
Copyright © World Wide Web Consortium, under the W3C Software and Document Notice and License
(https://www.w3.org/copyright/software-license-2023/). htmx's documentation is licensed with htmx under the
Zero-Clause BSD license (0BSD). These copies are unmodified.
