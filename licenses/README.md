# Licenses

License texts for every binary jar redistributed by this repository. `PROVENANCE.md`
at the repo root records the source, version, SHA-256, and license of each jar and
is the authoritative index; this directory holds the texts those rows point at.

| File | License | Applies to |
|------|---------|------------|
| `COPYING` | GNU GPL v3 | referenced by `COPYING.LESSER` |
| `COPYING.LESSER` | GNU LGPL v3 | `templates/student.jar` |
| `LICENSE` | Web-CAT Student Library's own LGPL statement | `templates/student.jar` |
| `LICENSE-junit.txt` | Eclipse Public License 1.0 | `jar/junit-4.13.2.jar` |
| `LICENSE-apache-2.0.txt` | Apache License 2.0 | `jar/pitest-1.6.8.jar`, `jar/pitest-command-line-1.6.8.jar`, `jar/pitest-entry-1.6.8.jar` |
| `LICENSE-hamcrest.txt` | BSD 3-Clause | `jar/hamcrest-core-1.3.jar` |

`COPYING`, `COPYING.LESSER`, `LICENSE`, and `LICENSE-junit.txt` are the verbatim
root of `templates/student.jar` — the library's own statement of terms, preserved
from the original public repository. `LICENSE-junit.txt` is byte-identical to the
copy JUnit 4.13.2 itself ships, so it serves both.

`LICENSE-apache-2.0.txt` is vendored because the PIT jars carry no embedded
`META-INF/LICENSE`, and Apache-2.0 §4(a) requires recipients to receive a copy of
the license. `LICENSE-hamcrest.txt` is extracted verbatim from `LICENSE.txt`
inside `hamcrest-core-1.3.jar`, whose POM declares no license of its own.

Update `PROVENANCE.md` and this table in the same commit as any new binary jar.
