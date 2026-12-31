# The external validators and the conformance data

A file this library writes and then reads back proves only that its writer
and its reader agree. The validators here are the judges that are not
itself (#4). Each is installed at a pinned version by a script of its own,
into `target/validators/` (or `$PDF_VALIDATORS`), never into the system, and
none is ever a dependency of the library: a test that needs one asks for it
through `Pdf.Testing`'s `ExternalValidator`, which skips the test, saying
which script installs what it needs, when the validator is not there — and
fails it instead with `PDF_REQUIRE_VALIDATORS=1`, as the conformance workflow
sets.

Everything downloaded is untrusted: each download is checked against the
SHA-256 its script pins before it is unpacked, and unpacked into a fresh
directory of its own. Conformance data (official test suites) goes to
`tools/conformance/data`, which `.gitignore` leaves out; it is read, never
executed, and never committed.

## What each script installs, at which version, and why

| Script | Installs | Version | Why |
|---|---|---|---|
| `validators/qpdf.sh` | qpdf, the release's own build for Linux or macOS (x86-64 or ARM) | 12.4.2 (each archive by the SHA-256 the release's signed `qpdf-12.4.2.sha256` lists) | `qpdf --check` reads the cross-reference sections, every object and every stream (ISO 32000-2 7.5), and says what is wrong: the judge of the structure of every file Pdf.Cos writes, and of what an operation (#27–#31) writes; `--check-linearization` for linearised files (#31) |
| `validators/verapdf.sh` | veraPDF, the greenfield build, its command line (the installer's two packs, run unattended) | 1.30.4 (`verapdf-greenfield-1.30.4-installer.zip`, SHA-256 `04415ef3…dcc23`) | The PDF Association's reference validator: PDF/A-2a, 2b, 2u, 3a, 3b, 3u (ISO 19005-2, -3) and PDF/UA-1 (ISO 14289-1), `--flavour 2a` ... `--flavour ua1`, `--format json`. Its subjects are #25 and #26, and the Factur-X example (#57). Java 11 or later |
| `validators/mustang.sh` | Mustang's command line, `Mustang-CLI-2.26.0.jar` | 2.26.0 (SHA-256 `42d7868c…d9736`) | The ZUGFeRD / Factur-X validator: the PDF/A-3 file and the XML invoice inside it, `--action validate --source <file>`. Its subject is the invoice example (#57). Java 17 or later |
| `validators/mutool.sh` | MuPDF's `mutool`, built from the release's source without X11, OpenGL or a viewer | 1.28.7 (`mupdf-1.28.7-source.tar.gz`, SHA-256 `4052527c…d9ea`) | The second renderer: `mutool draw` renders a golden document's PDF, compared with what our own raster back end draws, within a tolerance (#34). MuPDF rather than Poppler's `pdftoppm` because its source carries every library it needs, so one pinned release builds the same on Linux and macOS with only a C compiler and make; Poppler takes its libraries from the system, at whatever versions the system has. The build takes a few minutes, and CI caches it |
| `validators/all.sh` | all four | as above | what the conformance workflow runs |

The full SHA-256 of each download is in its script, and the script is the
source of truth; this table is what they said on 2026-12-05.

Each script is repeatable: a download already there with the right SHA-256 is
not fetched again. Each writes a wrapper of the validator's name into
`target/validators/bin/` (`ExternalValidator` looks there before the `PATH`)
and, in GitHub Actions, puts that directory on the `PATH` of the steps after
it. Locally:

```bash
tools/conformance/validators/qpdf.sh
```

```bash
tools/conformance/validators/all.sh
```

## Running a validator over a directory

`validators/run.sh <validator> <directory> [<argument>...]` runs an installed
validator over every PDF under a directory, the arguments first and the
file last, and leaves a report, `<file>.failed.txt`, beside each file it
rejects:

```bash
tools/conformance/validators/run.sh qpdf target/conformance/qpdf --check
```

A file passes when the validator exits with 0: qpdf exits with 2 for errors
and 3 for warnings, veraPDF with 1 for a file that does not conform, Mustang
with 255.

## How tests reach them

A test that writes a file to be judged writes it under
`target/conformance/<suite>/` (`ExternalValidator.file(_:named:suite:)`) and
validates it itself:

```sable
try ExternalValidator.qpdf.require()
let path = try ExternalValidator.file(bytes, named: "table.pdf", suite: "qpdf")
try ExternalValidator.qpdf.validate(path, ["--check"]).expectPassed()
```

A verdict the test refuses fails it and leaves `<file>.failed.txt` beside
the file (`ValidatorReport`). `validators/summary.py` gathers every report
under a directory into Markdown — for veraPDF's JSON, a table of every rule
that failed, by clause and test number — and the conformance workflow writes
it to the run's summary:

```bash
python3 -I tools/conformance/validators/summary.py target/conformance
```

What each validator judges today:

| Validator | Subject | Tests |
|---|---|---|
| qpdf | every file Pdf.Cos writes, in every combination of `CosWriteOptions` (table or stream, object streams or not, compressed or not, PDF 1.4 and 2.0), and each again after Pdf.Cos parses it and writes it back | `QpdfConformanceTests`, `CosWriterTests` |
| qpdf | the parser's hand-made fixtures, qpdf's verdict compared with the parser's warnings: a clean file for qpdf is one the parser reads without a warning, and the other way round | `CosParserTests.qpdfAgreesWithTheWarnings` |
| qpdf | pages whose content streams Pdf.Content's `ContentWriter` wrote | `QpdfConformanceTests`, `ContentWriterTests` |
| qpdf | what the operations write, linearised files included (`--check-linearization`), and the examples' files | `DocumentOperationTests`, `LinearizedLayoutTests`, the examples' tests |
| qpdf | encryption both ways: every choice of permissions of each class, with `--show-encryption`; and files qpdf encrypts at revisions 2 to 6, opened and decrypted here | `QpdfEncryptionTests` |
| qpdf | files it encrypted at every revision, committed (`security/fixtures.sh`), with the key it finds and the steps to it worked out apart from this library (`security/steps.py`) | `DocumentSecurityTests` |
| qpdf and mutool | overlays and underlays beside qpdf's of the same job: which page is where, in what order, in every combination of boxes and `/Rotate`; mutool draws both. The page's own content is expected to stay in place, which qpdf 12.4.2 moves where a page's TrimBox or CropBox and its MediaBox have different middles | `QpdfLayerTests` |
| veraPDF | every document of `tests/ConformanceCase.sb` (one for each thing that is tagged or marked, and one of everything) at PDF/A-2a, 2b, 2u, 3a, 3b, 3u, PDF/UA-1, and PDF/A-3a with PDF/UA-1; and the Factur-X example, with PDF/UA-1 too | `VeraPdfConformanceTests`, `examples/factur-x` |
| Mustang | the Factur-X example, made in one pass, with PDF/UA-1 too, and in steps | `examples/factur-x` |
| mutool | the same document of everything, each page's picture within a mean of 2 of 255 of our raster back end's | `SecondRendererTests` |
| mutool | the visual cases, whose pictures are kept in `tests/golden`, within a mean of 3 | `SecondRendererTests`, `VisualCases` |
| mutool | gradients of 2, 3 and 5 colours at every fifteen degrees, as fills and strokes, opaque and not; images in each EXIF orientation, with alpha and without; every drawing command at every height of the Z order: each within the same tolerance | `SecondRendererTests`, `PdfDocumentCanvasTests` |
| mutool | the colours shown of JPEGs passed through: grey, YCbCr, RGB, CMYK and YCCK | `ImageEmbedderTests` |
| mutool | the text read back: of each kind of face, of one that may not be embedded, of ligatures, and of a line with soft hyphens and zero-width characters | `EmbeddedFontsTests` |
| veraPDF | each kind of face (TrueType, CFF by name and by CID, a collection) at PDF/A-2b, 2u and PDF/UA-1; images with alpha, ICC profiles and CMYK at PDF/A-2b and 3b | `EmbeddedFontsTests`, `ImageEmbedderTests` |

`PdfARulesTests` checks the rules PDF/A has for bytes and objects on the same
documents, with no validator.

## The workflows

- `.github/workflows/ci.yml`, every push and pull request: installs qpdf with
  `validators/qpdf.sh`, so the qpdf tests run on Linux and macOS; the others
  skip, saying so. Its coverage job writes `tools/coverage/summary.py`'s
  report of `sable test --coverage` to the run's summary.
- `.github/workflows/conformance.yml`, nightly, on demand, and on a pull
  request that changes what the validators judge: installs all four with
  `validators/all.sh`, runs the whole suite with `PDF_REQUIRE_VALIDATORS=1`,
  and writes every failed rule to the run's summary.
- `.github/workflows/fuzz.yml`, nightly and on demand: every `@fuzz` target
  `sable fuzz --list` finds, for a bounded time each (`tools/fuzz/run.sh`).
  A failing input is uploaded laid out as `fuzz/<target>/crash-<name>`;
  committed there, `sable test` runs it as the target's corpus test.
