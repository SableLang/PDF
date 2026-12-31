# PDF

Compose PDF documents in code, in [Sable](https://github.com/Rikarin/Sable).
You describe pages, columns, rows, tables and text; the library lays them out,
breaks them over pages and writes the file. It also merges, splits, stamps and
encrypts PDF files you already have.

Everything is written in Sable: there is no native library to install or ship.

```sable
import Pdf
import Pdf.Layout
import Pdf.Text

let document = Document.create { container in
    container.page { page in
        page.size(PageSizes.a4)
        page.margin(2.cm())
        page.defaultTextStyle { $0.fontSize(20) }

        page.header().text("Hello PDF!").semiBold().fontSize(36)

        page.content().paddingVertical(1.cm()).column { column in
            column.spacing(20)
            column.item().text(Placeholders.loremIpsum())
            column.item().image(Placeholders.image(200, 100))
        }

        page.footer().alignCenter().text { text in
            text.span("Page ")
            text.currentPageNumber()
        }
    }
}
try document.generatePdf(to: "hello.pdf")
```

## What it does

- **Layout:** columns, rows, tables with spanning cells and repeated headers,
  layers, multi-column flow, padding, alignment, rotation, scaling, and control
  over what may break across pages.
- **Text:** styled spans, page numbers, links, right-to-left and mixed
  directions, justification, font fallback and OpenType features. The Lato
  fonts are included; register your own with `FontManager`.
- **Graphics:** JPEG, PNG, WebP and other images, SVG, borders, rounded
  corners, gradients and shadows.
- **Output:** PDF, PNG, JPEG or WebP pictures of the pages, and SVG.
- **Accessible and archival files:** tagged PDF, PDF/UA-1, and PDF/A-2 and -3.
- **Existing files:** select and merge pages, overlay and underlay, attach
  files, encrypt and decrypt, and optimise for the web.
- **Repeatable:** the same document, with its dates set, gives the same bytes
  every time.

## Adding it to your project

You need Sable 0.30.0 or later. There is no release yet, so depend on a commit
of this repository in your `package.sb`:

```sable
dependencies: [
    .git("pdf", "https://github.com/SableLang/PDF", rev: "<commit>"),
],
```

The library is at version 0.1.0, and its API may still change between commits.

## A table

The header is repeated on every page the table runs over.

```sable
page.content().table { table in
    table.columns { columns in
        columns.flex(3)
        columns.fixed(80)
    }

    table.header { header in
        header.cell().borderBottom(1).padding(5).text("Product").semiBold()
        header.cell().borderBottom(1).padding(5).alignRight().text("Price").semiBold()
    }

    for (name, price) in [("Notebook", "4.50"), ("Fountain pen", "32.00")] {
        table.cell().padding(5).text(name)
        table.cell().padding(5).alignRight().text(price)
    }
}
```

## Pictures and SVG

```sable
let settings = ImageGenerationSettings()
settings.imageFormat = .Png
settings.rasterDpi = 144
try document.generateImages(path: { index in "page-\(index).png" }, settings: settings)

let pages = try document.generateSvg()
```

While you are working on a document, `generatePdfAndShow()` writes it to a
temporary file and opens it in your PDF viewer.

## Archiving and accessibility

Ask for a standard in the document's settings. A document that cannot meet it
is an error, not a file that quietly fails validation.

```sable
let settings = DocumentSettings()
settings.pdfAConformance = .PdfA3A
settings.pdfUaConformance = .PdfUa1

let metadata = DocumentMetadata()
metadata.title = "Annual report"
metadata.language = "en-US"

try document.withSettings(settings).withMetadata(metadata).generatePdf(to: "report.pdf")
```

Mark headings, lists, figures and the rest with the `semantic…` methods, such
as `semanticHeading1()`, so that a screen reader can follow the document.

## Working with existing files

```sable
import Pdf.Operations

try DocumentOperation.loadFile("report.pdf")
    .takePages("1-3")
    .mergeFile("appendix.pdf")
    .encrypt(Encryption256Bit(userPassword: "reader", ownerPassword: "owner"))
    .save("final.pdf")
```

## When content does not fit

Content that can never fit its page stops generation with a layout error. Turn
on the details to see which element is at fault and where it was composed:

```sable
Settings.enableDetailedLayoutErrors = true
```

## Examples

Whole programs are in [examples/](examples/README.md): an invoice, a long
report with a table of contents, an electronic invoice (Factur-X / ZUGFeRD),
and a page with a barcode and a chart. To run one:

```bash
cd examples/invoice && sable run
```

## Help and contributing

Report a problem or ask for a feature in the
[issues](https://github.com/SableLang/PDF/issues). To build the library or
change it, start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

Apache-2.0. The Lato fonts are under the SIL Open Font License.
