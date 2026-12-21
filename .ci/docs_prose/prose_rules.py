"""Check the sentences of a docs paragraph for meta-commentary, vague words and run-ons."""

import re

from docs_prose.markdown import TABLE_ROW, joined, line_at, prose_blocks

MAX_SENTENCE_WORDS = 25
MAX_PARAGRAPH_SENTENCES = 6
MAX_PARAGRAPH_SEMICOLONS = 1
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
