#!/usr/bin/env python3
"""Check docs prose: spike names and sections, meta-commentary, effect-hiding verbs, and style warnings.
Blocking rules exit non-zero, WARN rules print and exit zero. Modes: files (whole), --staged, --base REF, --self-test.
"""

import bisect
import contextlib
import io
import os
import re
import subprocess
import sys
import tempfile

DOCS_ROOT = "docs/"
PRIVATE_ROOT = "docs/private/"
SPIKES_ROOT = "docs/spikes/"
SPIKE_NAME = re.compile(r"^(\d{4}-\d{2}-\d{2})-[a-z0-9]+(-[a-z0-9]+)*\.md$")
SECTION_RULE_FROM = "2026-12-07"
REQUIRED_SECTIONS = ["TL;DR", "Problem", "Answer", "Why"]
OPTIONAL_SECTIONS = ["Alternatives", "Open Questions", "Terms"]
MAX_SENTENCE_WORDS = 25
MAX_PARAGRAPH_SENTENCES = 6
MAX_PARAGRAPH_SEMICOLONS = 1

FENCE = re.compile(r"^\s{0,3}(`{3,}|~{3,})")
HEADING = re.compile(r"^\s{0,3}#{1,6}(\s|$)")
TABLE_ROW = re.compile(r"^\s*\|")
LINK_DEFINITION = re.compile(r"^\s{0,3}\[[^\]]+\]:\s")
LIST_MARKER = re.compile(r"^\s*([-*+]|\d+[.)])\s+")
BLOCKQUOTE = re.compile(r"^\s*>\s?")
INLINE_CODE = re.compile(r"`+[^`]*`+")
LINK_TARGET = re.compile(r"(\[[^\]]*\])\([^)]*\)")
AUTOLINK = re.compile(r"<https?://[^>]*>|https?://\S+")
WORD = re.compile(r"[A-Za-z]+")
DEMONSTRATIVES = {"that", "this", "those", "these"}
MIN_REPEAT_LETTERS = 5
CANON_NOUNS = set(
    "rally rallies player players ball balls court autoplay feeder dog soul tier tiers session sessions pool upgrade upgrades paddle kit shop item items".split()
)
STOPWORDS = set(
    "about above after again against along also among another around because before behind being below between both could does doing "
    "during each either every first from further given having here into just least less like made make many might more most much "
    "must never next once only other over rather same should since still such than their them then there these they this those "
    "through under until upon very were what when where which while whose will with within without would your".split()
)
HTML_ENTITY = re.compile(r"&#?\w+;")
SENTENCE_BREAK = re.compile(r"(?<!\be\.g)(?<!\bi\.e)(?<!\bvs)(?<!\betc)(?<!\bno)[.!?][)\]}\"'*_]*\s+(?=[A-Z(\"'\[])")

BLOCKING_PHRASES = [
    ("meta-commentary", re.compile(r"\b(this spike|this section|this document|this doc|explores|works out)\b", re.IGNORECASE)),
    ("hidden-effect-verb", re.compile(r"\b(handles|handled|manages|managed|deals with|takes care of)\b", re.IGNORECASE)),
]
WARNING_PHRASES = [
    ("vague-quantifier", re.compile(r"\b(some|several|various|a few)\b", re.IGNORECASE)),
    ("phrasal-verb", re.compile(r"\b(set up|sets up|take over|takes over|deal with|carry out|find out|come up with)\b", re.IGNORECASE)),
]


def in_scope(path):
    return path.startswith(DOCS_ROOT) and path.endswith(".md") and not path.startswith(PRIVATE_ROOT)


def check_name(path):
    if not path.startswith(SPIKES_ROOT) or path == SPIKES_ROOT + "INDEX.md":
        return []

    if SPIKE_NAME.match(path[len(SPIKES_ROOT) :]):
        return []

    return [("block", 1, "spike-name", "spike file is not named YYYY-MM-DD-<kebab-name>.md")]


def spike_date(path):
    match = SPIKE_NAME.match(path[len(SPIKES_ROOT) :]) if path.startswith(SPIKES_ROOT) else None

    return match.group(1) if match else None


def next_fence(line, open_fence):
    """Return the open fence as (character, length) after this line, or None when no fence is open."""

    if open_fence is None:
        match = FENCE.match(line)

        return (match.group(1)[0], len(match.group(1))) if match else None

    character, length = open_fence
    closing = re.match(r"^\s{0,3}(" + re.escape(character) + "{" + str(length) + r",})\s*$", line)

    return None if closing else open_fence


def prose_blocks(lines):
    """Yield (line numbers, text) paragraphs of prose, with code, tables, headings and link targets removed."""
    open_fence = None
    current = []

    def flush():
        if current:
            yield list(current)
            current.clear()

    for number, line in enumerate(lines, start=1):
        was_fenced = open_fence is not None
        open_fence = next_fence(line, open_fence)

        if was_fenced or open_fence is not None:
            yield from flush()
            continue

        if HEADING.match(line) or TABLE_ROW.match(line) or LINK_DEFINITION.match(line) or not line.strip():
            yield from flush()
            continue

        if LIST_MARKER.match(line):
            yield from flush()

        text = LIST_MARKER.sub("", BLOCKQUOTE.sub("", line))
        text = INLINE_CODE.sub(" ", text)
        text = LINK_TARGET.sub(r"\1", text)
        text = AUTOLINK.sub(" ", text)
        current.append((number, text.strip()))

    yield from flush()


def joined(block):
    """Join a paragraph into one string and return it with the start offset of each line."""
    text = ""
    starts = []

    for number, piece in block:
        if text:
            text += " "

        starts.append(len(text))
        text += piece

    return text, starts


def line_at(block, starts, offset):
    return block[bisect.bisect_right(starts, offset) - 1][0]


def stem(word):
    for suffix in ("ing", "ed", "es", "s"):
        if word.endswith(suffix) and len(word) - len(suffix) >= 3:
            return word[: -len(suffix)]

    return word


CANON_STEMS = {stem(noun) for noun in CANON_NOUNS}


def term_stems(lines):
    """Stems of the words in the first column of the table under a ## Terms heading."""
    stems = set()
    in_terms = False

    for line in lines:
        if line.startswith("## "):
            in_terms = line[3:].strip() == "Terms"
        elif in_terms and TABLE_ROW.match(line):
            first = line.strip().strip("|").split("|")[0]
            stems.update(stem(word.lower()) for word in WORD.findall(first))

    return stems


def content_stems(sentence, terms, after_demonstrative_only):
    """Return the stems of repeatable content words, skipping names, stopwords, terms and demonstrated words."""
    stems = {}
    previous = None

    for index, match in enumerate(WORD.finditer(sentence)):
        word = match.group(0)
        lowered = word.lower()
        skip = (
            len(word) < MIN_REPEAT_LETTERS
            or lowered in STOPWORDS
            or (word[0].isupper() and index > 0)
            or stem(lowered) in CANON_STEMS
            or stem(lowered) in terms
            or (after_demonstrative_only and previous in DEMONSTRATIVES)
        )
        previous = lowered

        if not skip:
            stems.setdefault(stem(lowered), lowered)

    return stems


def check_prose(lines, changed):
    findings = []

    def wanted(first, last):
        return changed is None or any(number in changed for number in range(first, last + 1))

    terms = term_stems(lines)

    for block in prose_blocks(lines):
        text, starts = joined(block)
        first, last = block[0][0], block[-1][0]

        for severity, phrases in (("block", BLOCKING_PHRASES), ("warn", WARNING_PHRASES)):
            for rule, pattern in phrases:
                for match in pattern.finditer(text):
                    line = line_at(block, starts, match.start())

                    if wanted(line, line):
                        findings.append((severity, line, rule, f'"{match.group(0)}"'))

        boundaries = [0] + [match.end() for match in SENTENCE_BREAK.finditer(text)] + [len(text) + 1]
        sentences = [(boundaries[index], boundaries[index + 1]) for index in range(len(boundaries) - 1)]

        for begin, end in sentences:
            words = [word for word in text[begin:end].split() if re.search(r"\w", word)]
            start_line = line_at(block, starts, begin)
            end_line = line_at(block, starts, min(max(end - 2, begin), len(text) - 1))

            if len(words) > MAX_SENTENCE_WORDS and wanted(start_line, end_line):
                findings.append(("warn", start_line, "long-sentence", f"{len(words)} words, keep it to {MAX_SENTENCE_WORDS}"))

        for index in range(len(sentences) - 1):
            first_begin, first_end = sentences[index]
            second_begin, second_end = sentences[index + 1]
            earlier = content_stems(text[first_begin:first_end], terms, False)
            later = content_stems(text[second_begin:second_end], terms, True)
            shared = [later[key] for key in earlier if key in later]
            first_line = line_at(block, starts, first_begin)
            second_line = line_at(block, starts, min(max(second_end - 2, second_begin), len(text) - 1))

            if shared and wanted(first_line, second_line):
                findings.append(("warn", line_at(block, starts, second_begin), "repeated-word", f'"{shared[0]}" repeats in adjacent sentences'))

        semicolons = HTML_ENTITY.sub(" ", text).count(";")

        if semicolons > MAX_PARAGRAPH_SEMICOLONS and wanted(first, last):
            findings.append(("warn", first, "semicolons", f"{semicolons} semicolons, keep it to {MAX_PARAGRAPH_SEMICOLONS}"))

        if len(sentences) > MAX_PARAGRAPH_SENTENCES and wanted(first, last):
            findings.append(("warn", first, "long-paragraph", f"{len(sentences)} sentences, keep it to {MAX_PARAGRAPH_SENTENCES}"))

    return findings


def check_sections(path, lines):
    date = spike_date(path)

    if date is None or date < SECTION_RULE_FROM:
        return []

    open_fence = None
    sections = []

    for number, line in enumerate(lines, start=1):
        was_fenced = open_fence is not None
        open_fence = next_fence(line, open_fence)

        if not was_fenced and open_fence is None and line.startswith("## "):
            sections.append((number, line[3:].strip()))

    names = [name for _, name in sections]
    expected = "## " + ", ## ".join(REQUIRED_SECTIONS) + ", then optional ## Alternatives, then optional ## Open Questions, then optional ## Terms last"

    for index, wanted_name in enumerate(REQUIRED_SECTIONS):
        if index >= len(names):
            return [("block", sections[-1][0] if sections else 1, "spike-sections", f"missing ## {wanted_name}, expected {expected}")]

        if names[index] != wanted_name:
            return [("block", sections[index][0], "spike-sections", f"found ## {names[index]} where ## {wanted_name} belongs, expected {expected}")]

    position = 0

    for offset, name in enumerate(names[len(REQUIRED_SECTIONS) :]):
        if name not in OPTIONAL_SECTIONS or OPTIONAL_SECTIONS.index(name) < position:
            return [("block", sections[len(REQUIRED_SECTIONS) + offset][0], "spike-sections", f"## {name} is extra or out of order, expected {expected}")]

        position = OPTIONAL_SECTIONS.index(name) + 1

    return []


def check_file(path, lines, changed=None):
    findings = check_name(path) + check_sections(path, lines) + check_prose(lines, changed)

    return sorted(findings, key=lambda finding: (finding[1], finding[2]))


def parse_changed_lines(diff_text):
    """Map each path in a zero-context diff to the set of added line numbers."""
    changed = {}
    path = None
    in_header = False

    for line in diff_text.splitlines():
        if line.startswith("diff --git "):
            in_header = True
            path = None
        elif in_header and line.startswith("+++ "):
            path = line[6:].split("\t")[0] if line.startswith("+++ b/") else None
            in_header = False

            if path is not None:
                changed.setdefault(path, set())
        elif line.startswith("@@") and path is not None:
            in_header = False
            match = re.match(r"@@ -\S+ \+(\d+)(?:,(\d+))? @@", line)
            count = int(match.group(2)) if match.group(2) is not None else 1
            changed[path].update(range(int(match.group(1)), int(match.group(1)) + count))
        elif line.startswith("@@"):
            in_header = False

    return changed


def git_output(arguments):
    return subprocess.run(["git", "-c", "core.quotepath=false", *arguments], capture_output=True, text=True, check=True).stdout


def run(paths, changed_by_path):
    blocked = False

    for path in paths:
        if not in_scope(path):
            continue

        try:
            with open(path, encoding="utf-8") as handle:
                lines = handle.read().splitlines()
        except FileNotFoundError:
            continue

        for severity, line, rule, detail in check_file(path, lines, changed_by_path.get(path, set()) if changed_by_path is not None else None):
            if severity == "block":
                blocked = True
                print(f"{path}:{line}: {rule}: {detail}")
            else:
                print(f"WARN {path}:{line}: {rule}: {detail}")

    return 1 if blocked else 0


def rules(path, lines, changed=None):
    return {(severity, rule) for severity, _, rule, _ in check_file(path, lines, changed)}


def git_glue_failures():
    """Run the staged and base modes against a throwaway repository and return what went wrong."""
    failures = []
    quiet = ["-c", "core.hooksPath=/dev/null", "-c", "commit.gpgsign=false", "-c", "user.name=test", "-c", "user.email=test@example.com"]
    saved_environment = dict(os.environ)
    saved_directory = os.getcwd()

    def git(*arguments):
        subprocess.run(["git", *quiet, *arguments], check=True, capture_output=True)

    def captured(arguments):
        output = io.StringIO()

        with contextlib.redirect_stdout(output):
            code = main(arguments)

        return code, output.getvalue()

    for key in [key for key in os.environ if key.startswith("GIT_")]:
        del os.environ[key]

    try:
        with tempfile.TemporaryDirectory() as directory:
            os.chdir(directory)
            os.makedirs("docs/spikes")
            git("init", "-q")
            spike = "docs/spikes/2026-12-09-café.md"

            with open("docs/a.md", "w", encoding="utf-8") as handle:
                handle.write("Old text handles it.\n")

            git("add", "docs/a.md")
            git("commit", "-q", "-m", "base")

            with open("docs/a.md", "a", encoding="utf-8") as handle:
                handle.write("New text manages it.\n")

            with open(spike, "w", encoding="utf-8") as handle:
                handle.write("Fine.\nThis spike is meta.\n")

            git("add", "docs/a.md", spike)
            code, staged_output = captured(["--staged", "docs/a.md", spike])
            git("commit", "-q", "-m", "change")
            base_code, base_output = captured(["--base", "HEAD^1"])

            for mode, mode_code, text in (("staged", code, staged_output), ("base", base_code, base_output)):
                if mode_code != 1:
                    failures.append(f"{mode} mode exit code")

                if "docs/a.md:2: hidden-effect-verb" not in text or "docs/a.md:1" in text:
                    failures.append(f"{mode} mode changed lines only")

                if f"{spike}:1: spike-name" not in text or f"{spike}:2: meta-commentary" not in text:
                    failures.append(f"{mode} mode non-ASCII path")
    finally:
        os.chdir(saved_directory)
        os.environ.clear()
        os.environ.update(saved_environment)

    return failures


def self_test():
    spike = "docs/spikes/2026-12-08-demo.md"
    good = ["# Demo", "", "## TL;DR", "", "Ship it.", "", "## Problem", "", "## Answer", "", "## Why", "", "## Alternatives", "", "## Open Questions"]
    cases = [
        ("bad spike name", rules("docs/spikes/Demo.md", ["x"]), ("block", "spike-name")),
        ("section order", rules(spike, [line.replace("Problem", "Answer", 1) if line == "## Problem" else line for line in good]), ("block", "spike-sections")),
        ("missing section", rules(spike, [line for line in good if line != "## Why"]), ("block", "spike-sections")),
        ("open questions not last", rules(spike, good + ["## Extra"]), ("block", "spike-sections")),
        ("meta-commentary", rules("docs/a.md", ["This spike covers it."]), ("block", "meta-commentary")),
        ("meta across lines", rules("docs/a.md", ["It works", "out well."]), ("block", "meta-commentary")),
        ("hidden verb", rules("docs/a.md", ["The shop takes care of it."]), ("block", "hidden-effect-verb")),
        ("long sentence", rules("docs/a.md", ["word " * 26 + "end."]), ("warn", "long-sentence")),
        ("long paragraph", rules("docs/a.md", ["One. Two. Three. Four. Five. Six. Seven."]), ("warn", "long-paragraph")),
        ("vague quantifier", rules("docs/a.md", ["A few balls fall."]), ("warn", "vague-quantifier")),
        ("phrasal verb", rules("docs/a.md", ["We come up with a plan."]), ("warn", "phrasal-verb")),
        ("two semicolons", rules("docs/a.md", ["One; two; three."]), ("warn", "semicolons")),
        ("two semicolons changed", rules("docs/a.md", ["One; two", "and three; four."], {2}), ("warn", "semicolons")),
        ("one semicolon passes", rules("docs/a.md", ["One; two &amp; `a;b;c`", "", "| x;y;z |", "", "## a;b;c"]), None),
        ("repeated word", rules("docs/a.md", ["The freeze ends. The freeze adds nothing."]), ("warn", "repeated-word")),
        ("repeated stem", rules("docs/a.md", ["The shop closed early. Closing again hurts."]), ("warn", "repeated-word")),
        ("demonstrative chain", rules("docs/a.md", ["The pool fills. That pool waits."]), None),
        ("term repeated", rules("docs/a.md", ["## Terms", "", "| Term | Meaning |", "| --- | --- |", "| Freeze | A pause |", "", "The freeze ends. The freeze adds nothing."]), None),
        ("name repeated", rules("docs/a.md", ["We met Hearthian folk. Then Hearthian folk left."]), None),
        ("terms last", rules(spike, good + ["## Terms"]), None),
        ("terms before open questions", rules(spike, good[:-1] + ["## Terms", "## Open Questions"]), ("block", "spike-sections")),
        ("canon noun repeated", rules("docs/a.md", ["The rally ends. The rally restarts."]), None),
        ("non-ASCII spike name", rules("docs/spikes/2026-12-09-café.md", ["x"]), ("block", "spike-name")),
        ("changed line flagged", rules("docs/a.md", ["Old text handles it.", "New text is fine."], {1}), ("block", "hidden-effect-verb")),
        ("text after a short fence", rules("docs/a.md", ["````", "```", "inner", "```", "This spike is meta.", "````"]), None),
        ("text after a long fence", rules("docs/a.md", ["````", "```", "```", "````", "This spike is meta."]), ("block", "meta-commentary")),
    ]
    failures = [name for name, found, expected in cases if (expected not in found if expected else found)]
    clean = ["`handles` and `explores` stay in code.", "", "```", "This spike handles it.", "```", "", "| handles | some |", "", "## This section", "", "[ok](https://x/handles)"]
    legacy = ["Old text handles it.", "New text is fine."]
    old_spike = ["# Old", "## Whatever"]

    if rules(spike, good) or rules("docs/a.md", clean) or rules("docs/spikes/2026-12-06-old.md", old_spike) or rules("docs/spikes/INDEX.md", ["x"]):
        failures.append("allowed files must pass")

    if rules("docs/a.md", legacy, {2}):
        failures.append("unchanged lines must be skipped")

    diff = "diff --git a/docs/a.md b/docs/a.md\n--- a/docs/a.md\n+++ b/docs/a.md\n@@ -1,0 +2,2 @@\n+++ x\n+b\n@@ -5 +9 @@\n"

    if parse_changed_lines(diff) != {"docs/a.md": {2, 3, 9}}:
        failures.append("diff parsing")

    failures += git_glue_failures()

    if in_scope("docs/private/x.md") or not in_scope("docs/ball/x.md"):
        failures.append("scope")

    for name in failures:
        print(f"self-test failed: {name}")

    print("self-test passed" if not failures else f"self-test: {len(failures)} failed")

    return 1 if failures else 0


def main(arguments):
    if arguments[:1] == ["--self-test"]:
        return self_test()

    if arguments[:1] == ["--staged"]:
        paths = arguments[1:]
        diff = git_output(["diff", "--cached", "-U0", "--no-color", "--no-ext-diff", "--", *paths]) if paths else ""

        return run(paths, parse_changed_lines(diff))

    if arguments[:1] == ["--base"] and len(arguments) == 2:
        names = git_output(["diff", "-z", "--name-only", "--diff-filter=ACMR", f"{arguments[1]}..HEAD", "--", "docs"])
        diff = git_output(["diff", "-U0", "--no-color", "--no-ext-diff", f"{arguments[1]}..HEAD", "--", "docs"])

        return run([name for name in names.split("\0") if name], parse_changed_lines(diff))

    return run(arguments, None)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
