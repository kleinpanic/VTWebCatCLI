# Web-CAT Grading Model (CS 3114, Summer 2026)

Derived from actual submission reports, not from documentation or inference.

**Evidence base** — six Web-CAT PDF reports across three projects:

| Report | Project | Try | Date |
|---|---|---|---|
| `Web-CAT.pdf`, `Web-CAT-2.pdf`, `Web-CAT-3.pdf` | Project 1 (Movie Rater) | up to #6 | 2026-06-19 |
| `Web-CAT-Project2.pdf`, `Web-CAT-Project2-2.pdf`, `Web-CAT Project 2 2 .pdf` | Project 2 (GIS) | up to #4 | 2026-06-26 → 07-01 |
| `Web-CAT-P3-submission-report-2026-07-17.pdf` | Project 3 (Sorting) | #1 | 2026-07-17 |

## 1. Score anatomy

Every report carries the same four-part structure, out of 110:

| Component | Points | Reproducible locally? |
|---|---|---|
| Design/Readability | 50.0 | **No** — always `<Awaiting Staff>`, human-graded after the deadline |
| Style/Coding | 10.0 | Yes — checkstyle |
| Correctness/Testing | 50.0 | Partly — see §3 |
| Early bonus | +10.0 | Yes — trivially, from the deadline |

Observed:

| Project | Style/Coding | Correctness/Testing | Final |
|---|---|---|---|
| P1 try #6 | 10.0/10.0 | 50.0/50.0 | 60.0/110.0 |
| P2 try #4 | 10.0/10.0 | 42.6/50.0 | 62.6/110.0 |
| P3 try #1 | **0.0/10.0** | 50.0/50.0 | 60.0/110.0 |

**45% of the total grade (Design/Readability) is never machine-scored.** Any local tool that presents a "score" without saying so is misleading by construction. The reports show `/50.0 <Awaiting Staff>` — the field is not merely pending, it is not computed by Web-CAT at all.

## 2. Style/Coding — 10 points

Flat `-1.0` per checkstyle remark, **capped at the 10-point budget**.

Verbatim message from the P3 report:

```
Error [Checkstyle]: -1
This line is longer than 80 characters. Break it into multiple lines so that
it is easier to read.
```

P3's per-file table shows how the cap behaves:

| File | Remarks | Deductions |
|---|---|---|
| src/MemoryPool.java | 6 | −6.0 |
| src/RadixProj.java | 4 | −4.0 |
| src/RadixSort.java | **8** | **0.0** |
| src/RadixTest.java | **29** | **0.0** |
| src/RecordFile.java | 1 | 0.0 |
| src/SortStatistics.java | 3 | 0.0 |

51 remarks total; only the first 10 carried a deduction. Once the budget is exhausted, remaining remarks are reported with `0.0` — **they are still real style violations, they just cost nothing more**. A local checker must count all of them, not stop at 10, or a student fixing "the 10 that mattered" will resubmit and find 10 more.

Every deduction across all three projects came from the line-length rule. Tabs and trailing whitespace are in the same checkstyle family but were not observed firing — worth checking, not worth assuming.

## 3. Correctness/Testing — 50 points

**The metric changes per assignment.** This is the single most important finding, and it invalidates an assumption currently baked into `profiles/cs3114/profile.conf`.

The per-file table's third column is not fixed:

| Project | Column header | Meaning |
|---|---|---|
| P1 | `Mutants Detected` | PIT mutation coverage |
| P2 | `Mutants Detected` | PIT mutation coverage |
| P3 | `Lines Executed` | Line/statement coverage |

P3 was graded on **line coverage, not mutation**. Running mutation analysis against P3 and reporting the result as "your correctness score" would be answering a question the grader did not ask.

### 3a. Mutation is scored per file, and only on selected files

P1 try #6:

| File | Mutants Detected | Deduction |
|---|---|---|
| src/MovieRater.java | *(blank)* | 0.0 |
| src/MovieRaterDB.java | 100.0% | 0.0 |
| src/MovieRaterProj.java | *(blank)* | 0.0 |
| src/MovieRaterTest.java | *(blank)* | 0.0 |
| src/SparseMatrix.java | 98.7% | 0.0 |

P2 try #4:

| File | Mutants Detected | Deduction |
|---|---|---|
| src/BST.java | 84.8% | −1.7 |
| src/City.java | 83.3% | −0.5 |
| src/GIS.java | *(blank)* | 0.0 |
| src/GISDB.java | 100.0% | 0.0 |
| src/GISProj.java | *(blank)* | 0.0 |
| src/GISTest.java | *(blank)* | 0.0 |
| src/KDTree.java | 83.3% | −5.2 |

Blank rows are consistent across both projects: the **interface** (`MovieRater`, `GIS`), the **main/driver class** (`*Proj`), and the **test class** (`*Test`) are not mutated. Only implementation classes are.

Note that in P3 — the coverage-graded project — `src/RadixProj.java` *does* carry a percentage (87.0%). So the file-selection rule differs between the mutation metric and the coverage metric. They are not the same target set.

### 3b. The deduction tracks absolute undetected mutants, not percentage

P2 is decisive. `City.java` and `KDTree.java` both scored **83.3%**, but cost `−0.5` and `−5.2` respectively — a 10× difference at an identical percentage. The deduction therefore scales with the *number* of undetected mutants (a function of file size), not the ratio.

Deductions sum exactly: `−1.7 + −0.5 + −5.2 = −7.4`, and `50.0 − 7.4 = 42.6` = the reported Correctness/Testing score. The arithmetic is confirmed; only the per-mutant constant remains to be fitted.

**Consequence for the tool:** a project-wide mutation percentage is the wrong output. A student needs to know *which file* has *how many* undetected mutants, ranked by cost. "98.7% overall" hides that one large class is bleeding points.

### 3c. There is tolerance above some threshold

P1's `SparseMatrix.java` scored 98.7% and was deducted **0.0**. Mutation coverage does not have to be perfect. Where the tolerance boundary sits is not derivable from three data points — but it is derivable from the six reports on disk, which is exactly what MUT-04 should do.

## 4. Calibration: the local number was never wrong

`docs/mutation-accuracy-audit.md` records a fresh Project 1 local PIT run at **156/158 killed = 98.7%**.

The Web-CAT P1 report gives `src/SparseMatrix.java` = **98.7%**.

These match exactly. The long-standing note in `STATE.md` — "Project1 local PIT reports 155/160 killed, but Web-CAT reported different mutation stats" — compared a **project-wide local aggregate** against a **per-file official number**. That is a units mismatch, not a fidelity failure. The mutators, the engine version, and the resulting percentage all line up.

The real gap was never accuracy. It was **shape**: Web-CAT reports per-file, the CLI reports per-project.

## 5. What the tool must change

Ordered by how many points each is worth.

1. **Add the style check** (10 pts, currently 0 coverage). `profiles/cs3114/profile.conf` sets `style_backend=none`. Flag every line >80 chars as `file:line (length): text`. Count all violations, not just the first 10.
2. **Report mutation per file with absolute undetected counts** (up to ~7 pts observed), ranked by cost. Replace the project-wide percentage as the headline number.
3. **Make the correctness metric per-assignment configurable** — mutation for P1/P2-style assignments, line coverage for P3-style. Do not hardcode mutation.
4. **Exclude interface / `*Proj` / `*Test` classes from mutation targets**, matching the observed grader behavior.
5. **Fit the deduction formula** against the six reports on disk and report predicted point loss, not just percentages.
6. **State plainly that Design/Readability (50 pts) is unscorable locally.** The report already has an `unsupported` block — this belongs at the top of human-facing output, not buried in JSON.

---
*Compiled 2026-07-25 from submission reports in `Project3/` and `~/Downloads/RandomBullshit/`.*
