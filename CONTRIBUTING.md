# Contributing to PDF

## The layout

| Where | What |
|---|---|
| `package.sb` | the manifest: the modules and their tiers |
| `sable-toolchain` | the toolchain version this repository is built with |
| `src/lib.sb` | the `Pdf` module's index: its comment, and no declarations |
| `src/<Type>.sb` | one file per type of `Pdf` itself |
| `src/<Module>/<Module>.sb` | that module's index: its comment, and no declarations |
| `src/<Module>/<Type>.sb` | one file per type, named after it |
| `tests/<Type>Tests.sb` | one per type, its module `<Type>Tests` |
| `tools/conformance/` | the scripts that fetch and run the external validators and corpora (#4) |
| `tools/fuzz/` | the nightly fuzzing of the `@fuzz` targets, and what turns a crash into a test (#4) |
| `tools/coverage/` | the coverage summary of CI (#4) |
| `fuzz/<Module.function>/` | inputs `sable test` runs once through that `@fuzz` target: a crash the nightly fuzzing found, committed, is a test |
| `benches/` | `@bench` programs, where `sable bench` finds them (#58) |
| `examples/` | programs built on the library (#57) |

A module's directory name is the part of its name after `Pdf.`, dots and
all: `Pdf.Cos` is `src/Cos/`, whose index file is `Cos.sb`.

**One public type per file, named after it**, and nothing else in it — see
[AGENTS.md](AGENTS.md). A file holds a type, or it holds a module's comment
and no declarations.

## The modules

The core is the library; an extension is built on it, and no core module
imports one (the compiler reports S3239 if one does).

| Module | Tier | What it is |
|---|---|---|
| `Pdf` | core | the composing API: documents, pages, containers, settings, metadata, generation, colours, page sizes, units, placeholders |
| `Pdf.Layout` | core | the element protocol, the page loop, and every element, the table included |
| `Pdf.Text` | core | fonts, text styles, the paragraph engine, the text element |
| `Pdf.Canvas` | core | the drawing canvas, Z-index layers, and the PDF, raster and SVG back ends |
| `Pdf.Svg` | core | SVG images in a document |
| `Pdf.Cos` | core | the object model, the serialiser, cross-reference and object streams, filters, the parser |
| `Pdf.Security` | core | the standard security handler: RC4 and AES, revisions 2–6 |
| `Pdf.Content` | core | content streams, the graphics state, shadings, patterns, soft masks, form XObjects |
| `Pdf.Fonts` | core | font embedding: Type0 and CIDFonts, widths, ToUnicode, ActualText |
| `Pdf.Images` | core | image XObjects and the image pipeline |
| `Pdf.Tagging` | core | the structure tree, marked content, artifacts |
| `Pdf.Interactive` | core | links, named destinations, outlines, embedded files |
| `Pdf.Metadata` | core | the Info dictionary and XMP |
| `Pdf.Conformance` | core | PDF/A-2 and -3 (a, b, u), PDF/UA-1 |
| `Pdf.Operations` | core | operations on existing files: select, merge, overlay, attach, encrypt, decrypt, linearise |
| `Pdf.Testing` | extension | layout tests, golden images, PDF inspection |

[#1](https://github.com/SableLang/PDF/issues/1) tracks the work module by
module. Some of it waits on Sable's standard library: each gap is an issue
here, labelled `blocked: sable`, noting the workaround and where it is used,
so it can be taken out when the gap closes.

## The commands

```bash
sable check
```

```bash
sable test --affected origin/master
```

```bash
sable test --doc --affected origin/master
```

```bash
sable fmt
```

```bash
sable test --coverage
```

The external validators (#4), each at the version its script pins, into
`target/validators/`; without them the tests that need them skip, saying
so ([tools/conformance/README.md](tools/conformance/README.md)):

```bash
tools/conformance/validators/all.sh
```

An example, each a package of its own that `--affected` does not reach
([examples/README.md](examples/README.md)):

```bash
cd examples/invoice && sable test
```

The benchmarks ([benches/README.md](benches/README.md)):

```bash
sable bench
```

A fuzz target for a bounded time, as the nightly job runs it:

```bash
tools/fuzz/run.sh CosParserTests.parseAnyBytes 10m
```

## Adding a module

1. Make `src/<Name>/` with an index file `src/<Name>/<Name>.sb` holding the
   module's comment and no declarations.
2. Give each type its own file beside it, named after the type.
3. Add the module to `modules:` in `package.sb` with its tier, `.core` or
   `.extension`. A core module may not import an extension one.
4. Add a `tests/<Type>Tests.sb` per type, and a row to the table of
   modules above.

## Before opening a pull request

- `sable fmt --check`, `sable check`, and `sable test` and `sable test --doc`
  with `--affected origin/master` all pass; CI runs the same selection, and
  master runs every test after the merge.
- Anything not run or not verified is said plainly in the description.
