# PDF

PDF documents composed in code and laid out page by page, written in
[Sable](https://github.com/Rikarin/Sable), with nothing but the Sable
toolchain and [Anbu](https://github.com/SableLang/Anbu): no Skia, no qpdf, no
C. Anbu's paragraph layout and draw list are this library's too (#2).

The composing API follows [QuestPDF](https://github.com/QuestPDF/QuestPDF)'s:
a document is pages, a page is slots, and a slot is filled through a chain of
descriptor calls that reads like the layout it makes.

```sable
let document = Document.create { container in
    container.page { page in
        page.size(PageSizes.a4)
        page.margin(2.cm())
        page.defaultTextStyle { $0.fontSize(20) }

        page.header().text("Hello PDF!").semiBold().fontSize(36)

        page.content().paddingVertical(1.cm()).column { column in
            column.spacing(20)
            column.item().text(Placeholders.loremIpsum())
            column.item().image(Placeholders.image(width: 200, height: 100))
        }

        page.footer().alignCenter().text { text in
            text.span("Page ")
            text.currentPageNumber()
        }
    }
}
try document.generatePdf(to: "hello.pdf")
```

(What it is to look like. None of it is written yet: see Status.)

Beneath the composing API, the PDF format is written, read and edited here
too: the object model, content streams, font embedding and subsetting,
images, tagged PDF, links and outlines, XMP, PDF/A and PDF/UA, encryption,
and the operations QuestPDF ran through qpdf (merging, page selection,
overlays, attachments).

## Status

Bootstrapped: the modules exist, each with its index comment and nothing
else. [#1](https://github.com/SableLang/PDF/issues/1) tracks the work module
by module, in the order it has to happen, and lists what is waiting on Sable.

## The modules

The core is the library; an extension is built on it, and no core module
imports one (the compiler reports S3239 if one does).

| Module | Tier | What it is | After |
|---|---|---|---|
| `Pdf` | core | the composing API: documents, pages, containers, settings, metadata, generation, colours, page sizes, units, placeholders | QuestPDF's `Fluent/`, `Infrastructure/`, `Helpers/` |
| `Pdf.Layout` | core | the element protocol, the page loop, and every element, the table included | QuestPDF's `Elements/`, `Drawing/` |
| `Pdf.Text` | core | fonts, text styles, the paragraph engine, the text element | QuestPDF's `Elements/Text/`, and what it handed SkParagraph |
| `Pdf.Canvas` | core | the drawing canvas, Z-index layers, and the PDF, raster and SVG back ends | QuestPDF's canvases, and what it handed Skia |
| `Pdf.Svg` | core | SVG images in a document | Skia's SVG module |
| `Pdf.Cos` | core | the object model, the serialiser, cross-reference and object streams, filters, the parser | SkPDF's writer and qpdf's reader |
| `Pdf.Security` | core | the standard security handler: RC4 and AES, revisions 2–6 | qpdf |
| `Pdf.Content` | core | content streams, the graphics state, shadings, patterns, soft masks, form XObjects | SkPDF |
| `Pdf.Fonts` | core | font embedding: Type0 and CIDFonts, widths, ToUnicode, ActualText | SkPDF |
| `Pdf.Images` | core | image XObjects and the image pipeline | SkPDF, Skia's codecs |
| `Pdf.Tagging` | core | the structure tree, marked content, artifacts | SkPDF's tagging |
| `Pdf.Interactive` | core | links, named destinations, outlines, embedded files | SkPDF, qpdf |
| `Pdf.Metadata` | core | the Info dictionary and XMP | SkPDF, QuestPDF's XMP extension |
| `Pdf.Conformance` | core | PDF/A-2 and -3 (a, b, u), PDF/UA-1 | SkPDF |
| `Pdf.Operations` | core | operations on existing files: select, merge, overlay, attach, encrypt, decrypt, linearise | QuestPDF's `DocumentOperation`, qpdf |
| `Pdf.Testing` | extension | layout tests, golden images, PDF inspection | QuestPDF's test engines |
| `Pdf.Companion` | extension | a live previewer | QuestPDF's Companion |

## QuestPDF

QuestPDF's public API — its names, its shapes, its documented behaviour — is
what this library follows, spelled as Sable spells things (`PaddingVertical`
is `paddingVertical`), with its current names only. Its implementation is not
translated: QuestPDF after 2022.12.15 is under its own licence, and much of
what it does was never in its C# anyway, but in Skia and qpdf. Here it is
written from the behaviour, the PDF standards and the tests.

## Building

The toolchain version is pinned in `sable-toolchain`.

```bash
sable check
```

```bash
sable test
```

```bash
sable test --doc
```

```bash
sable fmt --check
```

A library module is run in three modes, which CI does: the default,
`SABLE_GENERICS=unspecialised`, and `SABLE_CHECK_SHARED=1` for anything that
stores a reference.

## What is waiting on Sable

Some of the library cannot be finished until the standard library catches
up: font subsetting, an SVG renderer, a few image-codec and font details,
complex-script shaping and colour fonts, and a handful of codecs. Each is an
issue here, noting the workaround and where it is used, so it can be taken
out when the gap closes. See the `blocked: sable` label.

## Licence

Apache-2.0.
