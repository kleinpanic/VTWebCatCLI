# Jar Provenance

Every binary jar committed to this repository is recorded below with its source,
version, SHA-256, and license. Do not add a jar without adding its row here and
its license text under `licenses/` in the same commit.

## CS3114 profile — PIT / JUnit (`jar/`)

Downloaded from Maven Central over HTTPS on 2026-07-26. Each SHA-256 was computed
from the downloaded bytes, and each artifact was independently verified against the
`.sha1` checksum Maven Central publishes alongside it — so these hashes attest to
the upstream artifact, not merely to whatever arrived locally.

| Jar | Version | Source | SHA-256 | License | Profile |
|-----|---------|--------|---------|---------|---------|
| `jar/pitest-1.6.8.jar` | 1.6.8 | Maven Central `org/pitest/pitest/1.6.8` | `ad97e3ba60a1790f926a952ed428ad438589b3be1e7705f9ce41794b672f33f0` | Apache-2.0 — `licenses/LICENSE-apache-2.0.txt` | cs3114 |
| `jar/pitest-command-line-1.6.8.jar` | 1.6.8 | Maven Central `org/pitest/pitest-command-line/1.6.8` | `3b1c98ffe8de0fa3dd6808ac055e0519c7e4aff3f64772a66c91f0c4e4c36b83` | Apache-2.0 — `licenses/LICENSE-apache-2.0.txt` | cs3114 |
| `jar/pitest-entry-1.6.8.jar` | 1.6.8 | Maven Central `org/pitest/pitest-entry/1.6.8` | `5e5ce44443584dc1533a984a8a7c99fa19a77da5501c43d62fb9f3037acb676f` | Apache-2.0 — `licenses/LICENSE-apache-2.0.txt` | cs3114 |
| `jar/junit-4.13.2.jar` | 4.13.2 | Maven Central `junit/junit/4.13.2` | `8e495b634469d64fb8acfa3495a065cbacc8a0fff55ce1e31007be4c16dc57d3` | EPL-1.0 — `licenses/LICENSE-junit.txt` | cs3114 |
| `jar/hamcrest-core-1.3.jar` | 1.3 | Maven Central `org/hamcrest/hamcrest-core/1.3` | `66fdef91e9739348df7a096aa384a5685f4e875584cce89386a7a47251c4d8e9` | BSD-3-Clause — `licenses/LICENSE-hamcrest.txt` | cs3114 |

Maven-published SHA-1, verified byte-for-byte against the local files:

| Jar | SHA-1 (published == local) |
|-----|----------------------------|
| `jar/pitest-1.6.8.jar` | `a6bc3e6e6e37dc17abcab82a5c71bafdf76a05dd` |
| `jar/pitest-command-line-1.6.8.jar` | `625f3eccfcbd192ab699fb80475d5d342d02fd5a` |
| `jar/pitest-entry-1.6.8.jar` | `ab556c5bfc72ed8e04293836c99c71d19cd0c1cf` |
| `jar/junit-4.13.2.jar` | `8ac9e16d933b6fb43bc7f576336b8f4d7eb5ba12` |
| `jar/hamcrest-core-1.3.jar` | `42a25dc3219429f0e5d060061f71acb49bf010a0` |

**Version pinning is load-bearing, not incidental.** PIT is pinned to 1.6.8 because
that is the version Web-CAT runs for CS3114; a different PIT version changes which
mutants are generated and therefore changes the reported score. `hamcrest-core` 1.3
is JUnit 4.13.2's own declared dependency version.

### License determination

Determined from primary artifacts, not from recollection:

- **PIT (all three jars)** — the Maven POM for each artifact declares
  `The Apache Software License, Version 2.0`. The jars ship no embedded
  `META-INF/LICENSE`, so the canonical Apache-2.0 text is vendored to
  `licenses/LICENSE-apache-2.0.txt` to satisfy Apache-2.0 §4(a). No upstream
  `NOTICE` file exists in any of the three, so there is none to propagate.
- **JUnit 4.13.2** — POM declares `Eclipse Public License 1.0`. The jar ships
  `LICENSE-junit.txt`, which is byte-identical to the copy already at
  `licenses/LICENSE-junit.txt`; that file is reused rather than duplicated.
- **hamcrest-core 1.3** — its own POM carries no `<licenses>` block (it inherits
  from `hamcrest-parent`), so the license was read from `LICENSE.txt` inside the
  jar itself: the 3-clause BSD License, © 2000-2006 www.hamcrest.org. Extracted
  verbatim to `licenses/LICENSE-hamcrest.txt`.

All four licenses permit redistribution of the unmodified binaries in a public
repository. Apache-2.0 and BSD-3-Clause require the license text and copyright
notice to accompany the distribution; both are satisfied by the files in
`licenses/`.

## CS2505 / classic profile (`templates/`)

Preserved from the existing public `kleinpanic/VTWebCatCLI` `main` branch so the
upgrade does not break the classic command surface for existing users.

| Jar | Version | Source | SHA-256 | License | Profile |
|-----|---------|--------|---------|---------|---------|
| `templates/student.jar` | 4.04 (build 20161116) | `kleinpanic/VTWebCatCLI` `main` at `fd72a54` | `32fdf05d9b51e243d7638803e59bb6b2182b5e09a8f26279adeec78cfac80079` | **LGPL-3.0** — `licenses/COPYING.LESSER` + `licenses/COPYING` | classic / cs2505 |
| `templates/CarranoDataStructures.jar` | existing VTWebCatCLI bundle | `kleinpanic/VTWebCatCLI` `main` at `fd72a54` | `92d125b5ed17eceec5a505298848a6681c653bba7aa660eeed5526fc7d8e2dc7` | See `licenses/` and upstream jar contents | classic / cs2505 |
| `templates/CS2-GraphWindowLib.jar` | existing VTWebCatCLI bundle | `kleinpanic/VTWebCatCLI` `main` at `fd72a54` | `4115fd8757eeb5d052f24ddf1e84ceb639c9994aa529e363f39c5eb68739319a` | See `licenses/` and upstream jar contents | classic / cs2505 |

### `student.jar` is LGPL-3.0 — redistribution is legally clear

The Web-CAT Student Library states its own license inside the jar. `student.jar`
carries `LICENSE` at its root, reading verbatim:

> The Student-Library is licensed under the GNU Lesser General Public
> License (LGPL). Please read the files COPYING and COPYING.LESSER for
> details.
>
> Source code for the Student-Library is available from <http://web-cat.org>

The jar also ships `COPYING` (GNU GPL v3) and `COPYING.LESSER` (GNU LGPL v3),
which fixes the version at **LGPL-3.0**. Those four files in `licenses/` are the
verbatim extraction of that root — identical byte lengths (35147 / 7643 / 953 /
11376) — so the repository's license directory is the library's own statement of
terms, not a third-party reconstruction.

LGPL-3.0 §4 permits conveying the unmodified library in object form provided the
recipient receives a copy of the licenses and is told where to obtain the source.
The jar is redistributed here **unmodified**, both license texts are present in
`licenses/`, and the upstream source location (<http://web-cat.org>) is recorded
above. Redistribution in this public repository is therefore permitted.

`CarranoDataStructures.jar` and `CS2-GraphWindowLib.jar` are course-supplied
libraries inherited from the upstream repository; their terms have not been
independently established here beyond what the upstream bundle carried. They are
CS2505/classic-only and are not used by the CS3114 profile.
