# Benchmarks

Each directory holds a `@bench` program; `sable bench` finds them here and
builds them against the library.

```bash
sable bench
```

```bash
sable bench --counters --metric processor
```

One of them, by a part of its name:

```bash
sable bench TablesBench
```

| Benchmark | What it measures |
|---|---|
| `canvas-record` | recording a page of 331 commands, and that it allocates nothing |
| `text-massive` | a book of 170 KB as one text: breaking its paragraphs into lines, and paging it |
| `text-many` | the same book with a text for each of its lines, in a column: what an element costs |
| `images` | three photographs of 1500 × 2000 pixels at three sizes: decoding, resampling, encoding; and one of 4000 × 3000 drawn 5 × 4 cm large |
| `object-streams` | writing a tagged document of 100 pages with object streams |
| `back-end` | the PDF back end on one shadow and twenty equal ones, and on runs of 10,000 and 40,000 glyphs |
| `linearized` | writing 1,000 pages that share 1,000 fonts linearised, and 4,000 that share 4,000 |
| `tables` | 1,000 rows of 8 columns with a header on every page and cells over two rows; 200 rows of 50 columns |
| `long-documents` | 2,000 items and then 4,000 in two columns, as many rows of a table, and one text of 8,000 lines and of 16,000: twice the content is to take twice the time |
| `page-operations` | taking 1,000 pages of a file and then 2,000 with a call for each |

`book/` is not a benchmark but what they share: the book, the settings and
fixed dates. Each uses the library's own fonts alone, and generates to
memory. A benchmark's check is its page count and its length in bytes, so a
document that differs from one iteration or process to the next fails it.

The book is placeholder text from a fixed seed, and the photographs are
made as the program starts: nothing is downloaded. Its words are few
and repeat more than a real book's do, which favours whatever is cached by
word. The photographs are baseline JPEGs, so progressive decoding is not
measured (#8).

## First measurements

2026-12-28, Apple M1 Max, Sable 0.28.0, processor time (median):

| Benchmark | Time | Pages |
|---|---|---|
| `TextMassiveBench.oneText` | 251 ms | 58 |
| `TextManyBench.aTextALine` | 278 ms | 81 |
| `ImagesBench.threePhotographs` | 163 ms | 3 |
| `TablesBench.aThousandRows` | 592 ms | 34 |
| `TablesBench.fiftyColumns` | 323 ms | 4 |

2026-12-29, the same machine, Sable 0.29.0:

| Benchmark | Time | Pages |
|---|---|---|
| `ObjectStreamsBench.aHundredTaggedPages` | 2.8 ms | 100 |
| `ImagesBench.aLargePhotographDrawnSmall` | 197 ms | 1 |

2027-01-01, the same machine, Sable 0.30.0:

| Benchmark | Time | Pages |
|---|---|---|
| `LinearizedBench.aThousandPagesOfAThousandFonts` | 12 ms | 1,000 |
| `LinearizedBench.fourThousandPagesOfFourThousandFonts` | 182 ms | 4,000 |

Long documents, where twice the content takes twice the time (#172, #173, #191, #198):

| Benchmark | Time |
|---|---|
| `LongDocumentsBench.twoThousandItemsInTwoColumns` | 5.1 ms |
| `LongDocumentsBench.fourThousandItemsInTwoColumns` | 10.2 ms |
| `LongDocumentsBench.twoThousandRows` | 4.9 ms |
| `LongDocumentsBench.fourThousandRows` | 9.8 ms |
| `LongDocumentsBench.eightThousandLines` | 159 ms |
| `LongDocumentsBench.sixteenThousandLines` | 319 ms |

A call for each page of a file (#206):

| Benchmark | Time |
|---|---|
| `PageOperationsBench.aThousandCalls` | 6.1 ms |
| `PageOperationsBench.twoThousandCalls` | 12 ms |

What the PDF back end does for one page (#161, #162):

| Benchmark | Time |
|---|---|
| `BackEndBench.oneShadow` | 4.1 ms |
| `BackEndBench.twentyEqualShadows` | 4.2 ms |
| `BackEndBench.tenThousandGlyphs` | 1.3 ms |
| `BackEndBench.fortyThousandGlyphs` | 5.5 ms |

## Sizes

What these two are for is the size of a file, which their checks give
beside that of the file made the other way (`--json` prints them), measured
the same day:

| Document | Bytes | The other way | Share |
|---|---|---|---|
| 100 tagged pages, with object streams, against a table and none (#12) | 94,539 | 324,716 | 29% |
| A 4000 × 3000 JPEG at 5 × 4 cm and 288 dots an inch, against `useOriginalImage()` (#20) | 15,648 | 1,032,639 | 1.5% |

Both documents of each pair are compressed.

## Comparing

A change against another commit, with the significance of each difference:

```bash
sable bench --compare origin/master
```

## In CI, and the targets

`.github/workflows/benchmarks.yml` runs them nightly at 04:00 UTC on master,
on a pull request that changes the workflow, its script or the targets, and
on a branch when asked:

```bash
gh workflow run benchmarks.yml --ref <branch>
```

Its summary compares each count with the last successful master run's. What
fails it is a missed target, or a benchmark that fails its check. To add a
target, give [targets.toml](targets.toml) a `[[target]]` with the
benchmark's name and what it may use at most; that file says how the present
ones were come to.
