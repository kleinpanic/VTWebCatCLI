# Style Check Validation (CS 3114)

What `webcat style` was checked against, and how far the check actually goes.

## Why this document exists

The line-length rule is the only Web-CAT style rule with graded evidence behind
it (`profiles/cs3114/profile.conf`, `style_rules`). "It flags lines over 80
characters" is easy to assert and easy to get subtly wrong — off-by-one on the
limit, counting bytes instead of characters, skipping comment lines the way
`classic.py` does for its own rules. So the rule was validated against real
Web-CAT output rather than against its own reading of the spec.

## Ground truth

`Project3/Web-CAT-P3-submission-report-2026-07-17.pdf` — the submission that
scored **Style/Coding 0.0/10.0** on 51 checkstyle remarks. That report is
unusually good evidence because it carries two independent records of the same
finding:

1. a per-file remark table, and
2. **the remark rendered inline against each offending source line**, e.g.
   `Error [Checkstyle]: 0 (limit exceeded)This line is longer than 80
   characters. Break it into multiple lines so that it is easier to read.`

(2) means the report is not just a count — it names exactly which lines Web-CAT
flagged, so the check can be compared line number for line number rather than
in aggregate.

| File | Remarks | Deduction |
|---|---|---|
| src/MemoryPool.java | 6 | −6.0 |
| src/RadixProj.java | 4 | −4.0 |
| src/RadixSort.java | 8 | 0.0 |
| src/RadixTest.java | 29 | 0.0 |
| src/RecordFile.java | 1 | 0.0 |
| src/SortStatistics.java | 3 | 0.0 |

51 remarks, 10 points of deduction — the cap lands mid-file, and everything past
it is logged at `0.0`. This is the behaviour `json_style_result` reproduces by
reporting the uncapped total alongside the capped cost.

## Method

The submitted source cannot be read from the working tree: those lines were
fixed after the 0/10, and `webcat style` now reports 0 findings for Project 3.
So the graded source was reconstructed out of the PDF's own listing, the inline
remarks were stripped back off, and the rule was run over the result.

## Result

Line-number-exact agreement on five of the six files:

| File | Web-CAT flagged | rule flagged | agreement |
|---|---|---|---|
| src/MemoryPool.java | 6 | 6 | exact, same line numbers |
| src/RadixProj.java | 4 | 4 | exact, same line numbers |
| src/RadixSort.java | 8 | 8 | exact, same line numbers |
| src/RecordFile.java | 1 | 1 | exact, same line numbers |
| src/SortStatistics.java | 3 | 3 | exact, same line numbers |
| src/RadixTest.java | 29 | — | **not comparable**, see below |

**22 of 22 remarks matched, on the same lines, across the five comparable
files.** No line was flagged that Web-CAT passed, and none was missed.

`RadixTest.java` is excluded rather than counted as a pass or a failure. Its
listing could not be reconstructed intact: the PDF's line-number markers desync
partway through and the extraction stops at line 156 of the submitted file. That
is a defect in the throwaway extractor, not in the rule — but an untrustworthy
reconstruction cannot support a claim either way, so it is reported as excluded.

## What this validates, and what it does not

Validated:

- The comparison is strictly `length > 80`, and lines of exactly 80 pass. Every
  one of the 22 matched lines is consistent with that boundary.
- The rule applies to **every** line, including comment-only and Javadoc lines.
  `classic.py:516-517` skips lines beginning with `*` or `//` for its indentation
  and tab rules; the line-length rule must not, and the matched set includes
  trailing `//` comments and Javadoc continuation lines.
- Test files are scanned like any other source. `RadixTest.java` drew 29 remarks,
  the most of any file in the submission.
- Length is measured on the raw line, so leading indentation counts.

Not validated:

- The `tab` and `trailing_whitespace` rules. Neither has ever been observed
  firing in a graded report; both stay off for cs3114 for that reason.
- Non-ASCII source. Every matched line is ASCII, so character-versus-byte
  counting is untested — `awk`'s `length()` counts characters under a UTF-8
  locale and bytes otherwise, and no graded evidence distinguishes them.
- Whether Web-CAT counts a tab as one column or expands it. No graded submission
  on file contains a tab character.

## Reproducing

The extractor is deliberately not vendored — it is single-use scaffolding whose
own bugs are documented above, and shipping it would imply a reliability it does
not have. The method is written out fully enough to rebuild in ~40 lines of
Python against `pypdf`: locate each `src/*.java` header that is followed by a
line-1 marker, split the segment on `\xa0<n>\xa0\xa0\xa0` while requiring `<n>`
to be exactly the previous line number plus one, strip the inline
`Error [Checkstyle]:` annotation and page furniture, then compare `len(line) > 80`
against the set of lines that carried an annotation.

---
*Compiled 2026-08-13 against the Project 3 report. Supersedes nothing; extends
`docs/webcat-grading-model.md` §2 with a line-level check of the one rule that
document identified as carrying every observed deduction.*
