# Pinned sources

What `swift run generate` reads and what the hand-written structure cites; nothing is fetched when it runs. Each
page's `.date` file says when it was downloaded and the date the page or its server gives (all twelve downloaded
2026-12-10, of the 9 December 2026 build).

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

The WHATWG HTML Living Standard, © WHATWG (Apple, Google, Mozilla, Microsoft), is licensed under the Creative Commons
Attribution 4.0 International License (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/). These copies are
unmodified.
