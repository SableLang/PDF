# Examples

Each is a package of its own that depends on this one by path. Its program
writes one file, to the path given or into the current directory, and prints
nothing. The data is fixed, so the file is the same each time.

| Example | What it shows | Writes |
|---|---|---|
| [`invoice`](invoice) | the tutorial's invoice: models, data and document apart, a component used twice, a table over two pages | `invoice.pdf` |
| [`report`](report) | a long report: contents with page ranges and links, a section's title on each of its pages, photos, roman page numbers; with `--images` its pages as PNG, with `--svg` as SVG | `report.pdf` |
| [`factur-x`](factur-x) | the invoice as Factur-X / ZUGFeRD: a PDF/A-3 with the invoice's XML in it, made in one pass and by adding to a finished file | `factur-x.pdf` |
| [`graphics`](graphics) | a Code 128 barcode and a chart of `Anbu.Charts`, both as SVG | `graphics.pdf` |

```bash
cd examples/invoice && sable run
```

```bash
cd examples/invoice && sable test
```

The pages of `invoice`, `report` and `graphics` are compared with the pictures
in their `tests/golden`; `sable test --bless` writes those again, to be looked
at before they are committed. `factur-x` has the invoice's pages.

CI runs each program and its tests (`.github/workflows/ci.yml`). veraPDF and
Mustang judge `factur-x` in `.github/workflows/conformance.yml`; without them
those tests skip, saying so.
