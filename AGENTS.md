# Working on PDF: notes for coding agents

PDF is a library written in Sable for composing documents in code and laying
them out page by page, after QuestPDF's API, and for writing, reading and
editing the PDF format beneath them. It depends on nothing but the Sable
toolchain. [README.md](README.md) has the modules and their tiers;
[CONTRIBUTING.md](CONTRIBUTING.md) has the layout and the commands; this file
is what to hold to while changing things.

## Ground rules

- **Nothing but the toolchain, and Anbu.** No other packages, no C, no
  bindings: no Skia, no qpdf, no FreeType, no HarfBuzz. Where something is
  missing, it is written here or in Sable's standard library — never pulled
  in. The one dependency is SableLang/Anbu, pinned by `rev` in
  `package.sb` (#2): its paragraph layout (`Anbu.Text` and `Anbu.Layout`'s
  inline formatting context) and its draw list (`Anbu.Draw`) are this
  library's, and what documents need of them is added there, through an issue
  in SableLang/Anbu linked from the issue here — not worked around here.
  Paging, the PDF format and QuestPDF's API stay here, and Anbu never learns
  of PDF.
- **A gap in Sable is fixed in Sable.** Font subsetting, an SVG renderer,
  codec details and complex-script shaping belong in Sable.Drawing, not
  here. Where the fix is too big for the change at hand, a workaround may
  stay only with an issue here that shows the gap, links the Sable issue,
  and names every place the workaround is used (file, line, what to undo),
  so it can be taken out when the gap closes. Label it `blocked: sable`.
- **QuestPDF's API, not its code.** Follow QuestPDF's public API and its
  documented behaviour closely — names, shapes, defaults, error conditions —
  spelled as Sable spells things, and only its current names (no obsolete
  aliases). Do not translate its implementation: QuestPDF after 2022.12.15
  is under its own licence. Write from the behaviour, the PDF standards and
  the tests. The MIT-licensed 2022.12.15 release may be read as code. Do not
  copy its golden images or its bundled font archive; Lato is OFL and comes
  from its upstream.
- **The standards are the reference for the format.** ISO 32000-2 for PDF,
  ISO 19005-2 and -3 for PDF/A, ISO 14289-1 for PDF/UA, ISO 16684-1 for XMP.
  A comment that depends on a rule cites its clause.
- **Output is deterministic.** The same document gives the same bytes, on
  every run, in every mode, in parallel: no clock, no random number and no
  hash-map order reaches a file unless the caller asked for one (a creation
  date, a random `/ID`).
- **Input is untrusted.** The parser, the image and font readers and the SVG
  reader take files from anywhere: every read is bounded, every count is
  checked, nothing recurses without a limit, and the readers are fuzzed.
- **Breaking changes are fine:** there are no users. No deprecation shims.
- **One spelling for each thing.** Before adding API, look for what exists
  (here, in Sable's library, and in Anbu); extend it rather than add a rival.
- **One public type per file, named after it.** A private type that exists
  only to serve the public one in the same file may stay with it; the moment
  it is used elsewhere it gets its own file.
- **Each module has an index file,** `src/<Module>/<Module>.sb` (`src/lib.sb`
  for `Pdf` itself), holding the module's own comment — what belongs in it,
  what it follows, what it is waiting on — and declaring nothing at all.
  Where the module has a type named like its last segment, the type keeps
  `<Type>.sb` and the index is `src/<Module>/<Segment>Module.sb`.
- **Every module is core or an extension,** listed in `package.sb`. A core
  module never imports an extension one, even through another (S3239); a new
  module gets a tier. `tests/PackageLayoutTests.sb` checks the listing and
  the index files.

## Building and testing

```bash
sable check
sable test --affected origin/master
sable test --doc --affected origin/master
sable fmt --check
```

- Run from the repository root: tests find their data from there.
- **Run only the tests your change reaches, never the whole suite.**
  `sable test --affected origin/master` selects the test modules of the
  units your branch changed (commits, staged and unstaged edits, new files)
  and of every unit depending on them; `--list` says which and why. A pull
  request's CI runs the same selection, and master's CI runs everything after
  the merge. While developing, a filter (`sable test <TestModule>`) is
  enough.
- A change to `package.sb`, `sable.lock` or `sable-toolchain` selects every
  test. That is the one case where the whole suite runs, and it does so
  through `--affected` too.
- A changed file `--affected` lists as unmapped (a fixture, a golden file, a
  script) reaches no test: declare it in the manifest's `[tests]` inputs or
  data, or run the tests that read it by name.
- The toolchain is pinned in `sable-toolchain`. Raising it is a change of its
  own, with the reason in the commit message.
- Before calling a change done, run what `--affected` selects, and every
  test whose expected text or messages it changed.

## Tests

- `expect`, `require`, `expectThrows`, cases with `@test(arguments:)`,
  fixtures, `forAll`. One test file per type, named `<Type>Tests.sb` in
  `tests/`, its module `<Type>Tests`.
- **No test may depend on the clock, the network or scheduling.** A document
  test fixes its dates and its `/ID`.
- A file is checked by what it contains, not by its bytes alone: written
  uncompressed and compared as text where that is what matters, parsed back
  with `Pdf.Cos` where structure is, and drawn to an image where appearance
  is (`Pdf.Testing`).
- External validators (veraPDF, `qpdf --check`, Mustang) run in CI where
  they are installed, and are a `skip(if:)` with the reason elsewhere, not a
  silent pass.
- Conformance data from official sources may be downloaded into
  `tools/conformance/data`, treated as untrusted and never executed. It is
  not committed: a repeatable script goes under `tools/conformance/<area>/`
  and small cases under `tests/`.
- Each type has tests, doc comments with ```sable examples, and coverage of
  at least 85% of lines and 70% of branches.

## Language habits

- `_ = expr` discards a value; `let _ = expr` is a lint warning.
- An `if let`/`while let` binding ends with the statement or the loop turn.
- A computed property is `var x: T => expr`, or `var x: T { get { ... } }`.
- `module` is a keyword: a variable cannot be named so.
- A number in a content stream or a dictionary is never written with an
  exponent: `"\(x)"` switches to one outside 1e-4…1e16, and PDF has none.

## Commits and issues

- No `Co-Authored-By` lines in commit messages.
- `Fixes #N` only when every "Done when" item of the issue is truly met;
  otherwise `Part of #N`.
- A report or issue says what was not run or not verified, plainly.
