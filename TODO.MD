# TODO

## DONE 2026-08-13: local 80-char line-length checkstyle check (cs3114)

Shipped as `webcat style`. `profiles/cs3114/profile.conf` moved from
`style_backend=none` to `style_backend=linelength`; the scan lives in
`lib/style.sh` and emits the row contract `json_style_result` already defined.

Validated line-for-line against the Project 3 report that scored Style 0/10:
**22 of 22 remarks matched on the same line numbers across the five files whose
listings could be reconstructed from the PDF.** See `docs/style-check-validation.md`
for the method, and for what is explicitly NOT validated.

Settled along the way:

- The limit is strictly `> 80`; exactly 80 passes. This was recorded as
  INFERRED in `profile.conf`; it is now consistent with 22 observed remarks,
  though still not proven by an exactly-80 line in the graded corpus.
- The rule applies to comment and Javadoc lines too. `classic.py` skips lines
  starting with `*` or `//` for its own rules; line length must not.
- Test files are scanned like any other source (`RadixTest.java` drew 29 of
  the 51 remarks).
- `tab` and `trailing_whitespace` are implemented but OFF for cs3114, because
  `json_style_result` folds every row into `capped_deduction` and neither rule
  has been observed firing. Enabling them would overstate the predicted loss.
  Toggle via the new `style_rules` profile key.

Still open from the original item:

- `--fix` to reflow an over-length trailing `// comment` onto its own line.
- Confirm the limit against the live checkstyle config, which is server-side at
  VT and still unreachable locally. The exactly-80/exactly-81 probe pair
  described in `profile.conf` remains the cheapest way to settle it.

## CS3114 Web-CAT Parity

Goal: make `bin/webcat --profile cs3114` a serious replacement path for the
parts of Web-CAT that can be reproduced locally, and be explicit about the
parts that require Web-CAT or instructor-owned artifacts.

- Add source listing/report generation:
    - render every submitted source file with line numbers;
    - include per-file mutation summaries;
    - include warnings for files outside the flat `src` submission shape.
- Add local score modeling:
    - show local JUnit pass percentage;
    - show local mutation percentage;
    - show threshold/gate status;
    - keep official hidden/reference/problem coverage marked as unsupported
      unless authenticated Web-CAT report data is available.
- Identify or reproduce CS3114 style/readability checks:
    - find the exact Web-CAT/checkstyle rule set if installed locally;
    - otherwise add conservative local checks for Java 11, forbidden data
      structures, source line limits, flat `src`, and required pledge text.
- Add authenticated `targets`, `submit`, and report retrieval if the CLI is
  meant to replace the Eclipse/Web-CAT submission flow.
- Calibrate local PIT target selection and jars against official reports:
    - compare local mutation totals/percentages to Web-CAT PDFs;
    - document known differences instead of treating local and official numbers
      as interchangeable.

## CS2505 Logical Coverage Improvements

The original checker can overreport branch/test issues because it cannot prove
that some paths are logically unreachable.

- Investigate SFP/JPF for advanced logical reachability analysis on branches.
- Consider alternatives like JBSE or Z3/SMT-based path feasibility checks.
- Only suppress branch issues when the path is proven infeasible, not merely
  hard to test.
- Keep this behind a profile/config flag so the classic CS2505 behavior stays
  available for users who want the original checks.

## Config file levels:
- Have class config file level for overarching requirements and flag configurations
- Have overarching config file:
    - Allow users to specify defaults, like which class config, external jar (overlap - decide), coverage thresholds, module-info settings, etc)
    - Allow users to specify mvn stuff

## Add Plugin Architecture
- Define hooks so users can drop in custom checks without modify core. 
  
## Add Parallel File Processing
- Speed up large codebase analysis. Style check is pretty fast though

## Add --fix flag
- Fix trivial style issues. 
  
## Fix Internal Test Coverage
