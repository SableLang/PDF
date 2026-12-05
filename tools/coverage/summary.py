"""Writes, as Markdown, the coverage of this package's own code.

    sable test --coverage
    python3 -I tools/coverage/summary.py target/coverage/lcov.info

`sable test --coverage` writes target/coverage/lcov.info for everything it
built: Anbu and the code generated for it too. This keeps the files under
src/, and measures each against what every type is held to (AGENTS.md):
85% of its lines and 70% of its branches. It prints the package's totals,
then the files below either bar, then every file, for the summary of a CI
run ($GITHUB_STEP_SUMMARY).

It reports and does not judge: the exit status is 0 whatever the numbers,
because a module that is only its seed has nothing to cover yet. The
standard library alone; run it with -I.
"""

import sys

LINES = 85.0
BRANCHES = 70.0


def read(path):
    files = {}
    name = None
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.strip()
        if line.startswith("SF:"):
            name = line[3:]
            files[name] = [0, 0, 0, 0]
        elif name is None:
            continue
        elif line.startswith("LF:"):
            files[name][0] = int(line[3:])
        elif line.startswith("LH:"):
            files[name][1] = int(line[3:])
        elif line.startswith("BRF:"):
            files[name][2] = int(line[4:])
        elif line.startswith("BRH:"):
            files[name][3] = int(line[4:])
        elif line == "end_of_record":
            name = None
    return {name: counts for name, counts in files.items() if name.startswith("src/")}


def share(hit, found):
    return 100.0 * hit / found if found else 100.0


def row(name, counts):
    lines_found, lines_hit, branches_found, branches_hit = counts
    lines = share(lines_hit, lines_found)
    branches = share(branches_hit, branches_found)
    mark = "" if lines >= LINES and branches >= BRANCHES else " ⚠"
    return "| `%s`%s | %.1f%% (%d of %d) | %.1f%% (%d of %d) |" % (
        name, mark, lines, lines_hit, lines_found, branches, branches_hit, branches_found)


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "target/coverage/lcov.info"
    files = read(path)
    print("## Coverage")
    print()
    if not files:
        print("No file under `src/` in `%s`." % path)
        return
    total = [sum(counts[i] for counts in files.values()) for i in range(4)]
    print("This package's `src/`: %.1f%% of lines (%d of %d), %.1f%% of branches (%d of %d); "
          "each type is held to %d%% of lines and %d%% of branches." % (
              share(total[1], total[0]), total[1], total[0],
              share(total[3], total[2]), total[3], total[2], LINES, BRANCHES))
    print()
    header = ["| File | Lines | Branches |", "|---|---|---|"]
    below = [name for name, counts in sorted(files.items())
             if counts[0] and (share(counts[1], counts[0]) < LINES or share(counts[3], counts[2]) < BRANCHES)]
    if below:
        print("### Below %d%% of lines or %d%% of branches" % (LINES, BRANCHES))
        print()
        print("\n".join(header + [row(name, files[name]) for name in below]))
        print()
    print("<details><summary>Every file under src/</summary>")
    print()
    print("\n".join(header + [row(name, counts) for name, counts in sorted(files.items()) if counts[0]]))
    print()
    print("</details>")


if __name__ == "__main__":
    main()
