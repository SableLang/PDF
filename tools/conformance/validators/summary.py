"""Writes, as Markdown, every report a rejected file left beside it.

    python3 -I tools/conformance/validators/summary.py target/conformance

A test that is not satisfied with a validator's verdict leaves
<file>.failed.txt beside the file (Pdf.Testing's ValidatorReport, or
run.sh): the reason, the command, then what the validator wrote. This
collects them into the summary of the conformance workflow's run
($GITHUB_STEP_SUMMARY), one section per file. For veraPDF's JSON report it
lists every rule that failed, by its clause and test number; for anything
else (qpdf's warnings, Mustang's XML) it shows the validator's own lines.

The reports are read as text and nothing in them is run. The standard
library alone; run it with -I.
"""

import json
import os
import sys

MAXIMUM_LINES = 60


def reports(directory):
    found = []
    for parent, _, names in os.walk(directory):
        for name in names:
            if name.endswith(".failed.txt"):
                found.append(os.path.join(parent, name))
    return sorted(found)


def failed_rules(text):
    """The failed rules of a veraPDF JSON report in the text, or None."""
    start = text.find("{")
    if start < 0:
        return None
    try:
        document = json.loads(text[start:])
    except ValueError:
        return None
    rules = []
    for job in document.get("report", {}).get("jobs", []):
        results = job.get("validationResult", [])
        if isinstance(results, dict):
            results = [results]
        for result in results:
            profile = result.get("profileName", "")
            for rule in result.get("details", {}).get("ruleSummaries", []):
                if rule.get("status") == "failed":
                    rules.append((profile, rule.get("specification", ""), rule.get("clause", ""),
                                  rule.get("testNumber", ""), rule.get("failedChecks", 0),
                                  " ".join(rule.get("description", "").split())))
    return rules


def cell(text):
    return str(text).replace("|", "\\|")


def section(path, root):
    with open(path, encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    lines = text.splitlines()
    reason = lines[0] if lines else "rejected"
    command = lines[1] if len(lines) > 1 else ""
    body = "\n".join(lines[2:])
    out = ["### %s" % os.path.relpath(path[: -len(".failed.txt")], root), "", cell(reason), ""]
    if command:
        out += ["`%s`" % command.lstrip("$ "), ""]
    rules = failed_rules(body)
    if rules:
        out += ["| profile | clause | test | failed checks | rule |", "|---|---|---|---|---|"]
        for profile, specification, clause, number, checks, description in rules:
            out.append("| %s | %s %s | %s | %s | %s |" % (cell(profile), cell(specification), cell(clause),
                                                       cell(number), cell(checks), cell(description)))
        out.append("")
    else:
        shown = body.splitlines()
        cut = len(shown) > MAXIMUM_LINES
        out += ["```", "\n".join(shown[:MAXIMUM_LINES]).replace("```", "'''")]
        if cut:
            out.append("... %d more lines in the report" % (len(shown) - MAXIMUM_LINES))
        out += ["```", ""]
    return out


def main():
    directory = sys.argv[1] if len(sys.argv) > 1 else "target/conformance"
    found = reports(directory) if os.path.isdir(directory) else []
    print("## The external validators")
    print()
    if not os.path.isdir(directory):
        print("No test wrote a file to validate: `%s` is not there." % directory)
        return
    files = sum(1 for _, _, names in os.walk(directory) for name in names if name.endswith(".pdf"))
    if not found:
        print("%d files under `%s`; no validator's verdict was refused." % (files, directory))
        return
    print("%d files under `%s`; %d refused:" % (files, directory, len(found)))
    print()
    for path in found:
        print("\n".join(section(path, directory)))


if __name__ == "__main__":
    main()
