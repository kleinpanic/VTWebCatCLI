#!/usr/bin/env bash
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WEBCAT="$ROOT/bin/webcat"
tmp=""
JAVAC_BIN="${JAVAC_BIN:-}"
JAR_BIN="${JAR_BIN:-}"

if [ -z "$JAVAC_BIN" ]; then
  if [ -x /opt/homebrew/opt/openjdk@21/bin/javac ]; then
    JAVAC_BIN=/opt/homebrew/opt/openjdk@21/bin/javac
  else
    JAVAC_BIN="$(command -v javac || true)"
  fi
fi

if [ -z "$JAR_BIN" ]; then
  if [ -x /opt/homebrew/opt/openjdk@21/bin/jar ]; then
    JAR_BIN=/opt/homebrew/opt/openjdk@21/bin/jar
  else
    JAR_BIN="$(command -v jar || true)"
  fi
fi

cleanup() {
  if [ -n "$tmp" ]; then
    rm -rf "$tmp"
  fi
  rm -f /tmp/webcat-missing-profile.out
}
trap cleanup EXIT

pass() {
  printf 'PASS %s\n' "$1"
}

fail() {
  printf 'FAIL %s\n' "$1" >&2
  exit 1
}

[ -n "$JAVAC_BIN" ] && [ -x "$JAVAC_BIN" ] || fail "javac is required for cs3114 fixture"
[ -n "$JAR_BIN" ] && [ -x "$JAR_BIN" ] || fail "jar is required for cs3114 fixture"

contains() {
  haystack="$1"
  needle="$2"
  printf '%s' "$haystack" | grep -F "$needle" >/dev/null 2>&1
}

valid_json() {
  printf '%s' "$1" | python3 -m json.tool >/dev/null 2>&1 || fail "$2"
}

make_fake_pit_fixture() {
  fixture_dir="$1"

  mkdir -p "$fixture_dir/fake-pit/org/pitest/mutationtest/commandline" \
    "$fixture_dir/pit" "$fixture_dir/fake-junit/org/junit/runner" \
    "$fixture_dir/fake-junit/org/junit" "$fixture_dir/empty-student" \
    "$fixture_dir/empty-hamcrest" "$fixture_dir/src"

  cat > "$fixture_dir/fake-pit/org/pitest/mutationtest/commandline/MutationCoverageReport.java" <<'EOF'
package org.pitest.mutationtest.commandline;

import java.io.File;
import java.io.FileWriter;
import java.io.IOException;
import java.io.PrintWriter;

public class MutationCoverageReport {
    private static String value(String[] args, String key) {
        for (int i = 0; i < args.length - 1; i++) {
            if (key.equals(args[i])) {
                return args[i + 1];
            }
        }
        return "";
    }

    public static void main(String[] args) throws IOException {
        String reportDir = value(args, "--reportDir");
        String targetClasses = value(args, "--targetClasses");
        String targetTests = value(args, "--targetTests");
        String mutators = value(args, "--mutators");
        File dir = new File(reportDir);
        dir.mkdirs();
        File csv = new File(dir, "mutations.csv");
        if (targetClasses.contains("EmptyCsv")) {
            csv.createNewFile();
            return;
        }
        String mutatorMarker = "REMOVE_CONDITIONALS,AOD1,AOD2".equals(mutators)
            ? "exact-mutators"
            : "wrong-mutators";
        PrintWriter out = new PrintWriter(new FileWriter(csv));
        out.println("Alpha.java,Alpha,RemoveConditionalMutator_EQUAL_ELSE,score,7,KILLED," + targetTests);
        out.println("Alpha.java,Alpha,AOD1Mutator,score,8,SURVIVED,none");
        out.println("Alpha.java,Alpha,AOD2Mutator,score,9,NO_COVERAGE," + mutatorMarker);
        out.close();
    }
}
EOF

  cat > "$fixture_dir/fake-junit/org/junit/Test.java" <<'EOF'
package org.junit;
public @interface Test {}
EOF
  cat > "$fixture_dir/fake-junit/org/junit/Assert.java" <<'EOF'
package org.junit;
public class Assert {
    public static void assertTrue(boolean value) {
        if (!value) {
            throw new AssertionError();
        }
    }
}
EOF
  cat > "$fixture_dir/fake-junit/org/junit/runner/JUnitCore.java" <<'EOF'
package org.junit.runner;
public class JUnitCore {
    public static void main(String[] args) {
        System.out.println("OK (" + args.length + " tests)");
    }
}
EOF
  cat > "$fixture_dir/src/Alpha.java" <<'EOF'
public class Alpha {
    public int score(int value) {
        return value > 0 ? value : -value;
    }
}
EOF
  cat > "$fixture_dir/src/EmptyCsv.java" <<'EOF'
public class EmptyCsv {
    public int score(int value) {
        return value;
    }
}
EOF
  cat > "$fixture_dir/src/AlphaTest.java" <<'EOF'
import org.junit.Test;
import static org.junit.Assert.*;
public class AlphaTest {
    @Test
    public void passes() {
        assertTrue(true);
    }
}
EOF
  "$JAVAC_BIN" -d "$fixture_dir/fake-pit-classes" $(find "$fixture_dir/fake-pit" -name '*.java' -type f)
  "$JAVAC_BIN" -d "$fixture_dir/fake-junit-classes" $(find "$fixture_dir/fake-junit" -name '*.java' -type f)
  "$JAR_BIN" cf "$fixture_dir/pit/pitest-command-line.jar" -C "$fixture_dir/fake-pit-classes" .
  "$JAR_BIN" cf "$fixture_dir/pit/pitest.jar" -C "$fixture_dir/empty-student" .
  "$JAR_BIN" cf "$fixture_dir/pit/pitest-entry.jar" -C "$fixture_dir/empty-student" .
  "$JAR_BIN" cf "$fixture_dir/pit/pitest-html-report.jar" -C "$fixture_dir/empty-student" .
  "$JAR_BIN" cf "$fixture_dir/junit.jar" -C "$fixture_dir/fake-junit-classes" .
  "$JAR_BIN" cf "$fixture_dir/student.jar" -C "$fixture_dir/empty-student" .
  "$JAR_BIN" cf "$fixture_dir/hamcrest.jar" -C "$fixture_dir/empty-hamcrest" .
}

write_fake_pit_config() {
  fixture_dir="$1"
  target_classes="$2"
  cat > "$fixture_dir/.webcat.toml" <<EOF
profile = "cs3114"
src = "src"
student_jar = "$fixture_dir/student.jar"
junit_jar = "$fixture_dir/junit.jar"
hamcrest_jar = "$fixture_dir/hamcrest.jar"
pit_dir = "$fixture_dir/pit"
javac_bin = "$JAVAC_BIN"
target_classes = "$target_classes"
target_tests = "AlphaTest"
EOF
}

out="$("$WEBCAT" doctor)"
contains "$out" '"schema":1' || fail "doctor emits schema"
contains "$out" '"command":"doctor"' || fail "doctor emits command"
contains "$out" '"profile":"cs3114"' || fail "doctor defaults to cs3114"
pass "doctor default profile"

out="$("$WEBCAT" --profile cs2505 doctor)"
contains "$out" '"profile":"cs2505"' || fail "doctor honors profile override"
contains "$out" 'CS2505 VTWebCatCLI profile' || fail "doctor loads cs2505 profile"
contains "$out" '"test":"classic_maven_jacoco"' || fail "cs2505 uses classic Maven/Jacoco backend"
contains "$out" '"mutation":"none"' || fail "cs2505 has no mutation backend"
contains "$out" '"commands":["test","doctor"]' || fail "cs2505 command capabilities"
pass "doctor cs2505 profile"

out="$("$WEBCAT" --profile cs3114 doctor)"
contains "$out" '"profile":"cs3114"' || fail "doctor honors cs3114 override"
contains "$out" '"test":"direct_junit"' || fail "cs3114 uses direct JUnit backend"
contains "$out" '"mutation":"pit168"' || fail "cs3114 uses PIT backend"
contains "$out" '"commands":["test","style","coverage","mutate","doctor","report"]' || fail "cs3114 command capabilities"
pass "doctor cs3114 profile"

grep -q '^line_length=80$' "$ROOT/profiles/cs3114/profile.conf" || fail "cs3114 profile records line_length=80 as a bare integer"
grep -q 'PROVEN' "$ROOT/profiles/cs3114/profile.conf" || fail "cs3114 line length evidence grades 81-is-flagged PROVEN"
grep -q 'INFERRED' "$ROOT/profiles/cs3114/profile.conf" || fail "cs3114 line length evidence grades 80-passes INFERRED"
grep -q 'NO EVIDENCE' "$ROOT/profiles/cs3114/profile.conf" || fail "cs3114 line length evidence grades tab handling NO EVIDENCE"
out="$("$WEBCAT" --profile cs3114 doctor)"
valid_json "$out" "cs3114 doctor emits valid JSON with line_length"
contains "$out" '"line_length":"80"' || fail "cs3114 doctor surfaces the configured line length"
out="$("$WEBCAT" --profile cs2505 doctor)"
contains "$out" '"line_length":null' || fail "cs2505 doctor reports null line length instead of a hardcoded shell default"
pass "cs3114 line length limit is configured and inspectable"

tmp="${TMPDIR:-/tmp}/webcat-test-$$"
cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp/sub/dir"
tmp="$(cd "$tmp" && pwd -P)"
cat > "$tmp/.webcat.toml" <<'EOF'
profile = "cs2505"
src = "source"
EOF

out="$(cd "$tmp/sub/dir" && "$WEBCAT" doctor)"
contains "$out" "$tmp/.webcat.toml" || fail "doctor finds walk-up config"
contains "$out" '"profile":"cs2505"' || fail "doctor uses config profile"
pass "config walk-up"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp/src"
cat > "$tmp/.webcat.toml" <<'EOF'
profile = "cs2505"
src = "src"
EOF
cat > "$tmp/src/Good.java" <<'EOF'
/**
 * @author Tester
 * @version 1.0
 */
public class Good {
    /**
     * Example method.
     */
    public void foo() {
        System.out.println("ok");
    }
}
EOF
out="$(cd "$tmp" && WEBCAT_CLASSIC_TIMEOUT=1 "$WEBCAT" test)"
contains "$out" '"profile":"cs2505"' || fail "cs2505 classic test emits profile"
contains "$out" '"backend":"classic_vtwebcatcli"' || fail "cs2505 test uses classic backend"
pass "cs2505 classic wrapper"

if "$WEBCAT" --profile cs2505 mutate >/tmp/webcat-cs2505-mutate.out 2>/dev/null; then
  fail "cs2505 mutate should be unsupported"
fi
contains "$(cat /tmp/webcat-cs2505-mutate.out)" '"kind":"unsupported_profile_command"' || fail "cs2505 mutate emits unsupported JSON"
rm -f /tmp/webcat-cs2505-mutate.out
pass "cs2505 mutation unsupported"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp"
cat > "$tmp/mutations.csv" <<'EOF'
SparseMatrix.java,SparseMatrix,Mutator,rowScore,10,KILLED,MovieRaterTest
SparseMatrix.java,SparseMatrix,Mutator,rowScore,11,SURVIVED,none
SparseMatrix.java,SparseMatrix,Mutator,rowScore,12,LINES_NEEDING_BETTER_TESTING,none
SparseMatrix.java,SparseMatrix,Mutator,rowScore,13,NO_COVERAGE,none
SparseMatrix.java,SparseMatrix,Mutator,rowScore,14,TIMED_OUT,MovieRaterTest
SparseMatrix.java,SparseMatrix,Mutator,rowScore,15,RUN_ERROR,none
SparseMatrix.java,SparseMatrix,Mutator,rowScore,16,NON_VIABLE,none
SparseMatrix.java,SparseMatrix,Mutator,rowScore,17,STRANGE_STATUS,none
EOF
out="$(ROOT_DIR="$ROOT" CSV_FILE="$tmp/mutations.csv" sh -c '. "$ROOT_DIR/lib/json.sh"; json_mutation_result_from_csv cs3114 "$CSV_FILE" "SparseMatrix,MovieRaterDB" false "MovieRaterTest" false')"
contains "$out" '"killed":1' || fail "mutation parser counts killed"
contains "$out" '"survived":2' || fail "mutation parser counts survived and lines needing testing"
contains "$out" '"no_coverage":1' || fail "mutation parser counts no coverage"
contains "$out" '"timed_out":1' || fail "mutation parser counts timeouts"
contains "$out" '"run_error":1' || fail "mutation parser counts run errors"
contains "$out" '"non_viable":1' || fail "mutation parser counts non-viable mutations"
contains "$out" '"other":1' || fail "mutation parser preserves unknown PIT statuses"
contains "$out" '"undetected":7' || fail "mutation parser counts every non-killed mutation"
contains "$out" '"total":8' || fail "mutation parser counts total rows"
contains "$out" '"pct":12.5' || fail "mutation parser reports killed over total"
contains "$out" '"formula":"killed / total"' || fail "mutation parser documents percentage formula"
contains "$out" '"target_classes":["SparseMatrix","MovieRaterDB"]' || fail "mutation parser reports target classes"
contains "$out" '"target_classes_inferred":false' || fail "mutation parser reports explicit target classes"
contains "$out" '"LINES_NEEDING_BETTER_TESTING":1' || fail "mutation parser includes exact PIT status counts"
contains "$out" '"STRANGE_STATUS":1' || fail "mutation parser includes unknown status counts"
pass "cs3114 mutation CSV status parser"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp"
cat > "$tmp/style-rows.tsv" <<'EOF'
/abs/src/Alpha.java	41	length	(81): // a trailing comment that runs one past the limit
/abs/src/Alpha.java	42	length	(84): // another dense trailing comment
/abs/src/Alpha.java	43	length	(92): // yet another dense trailing comment
/abs/src/Alpha.java	44	length	(81): // fourth over-length source text
/abs/src/Alpha.java	45	length	(82): // fifth over-length source text
/abs/src/Alpha.java	46	length	(83): // sixth over-length source text
/abs/src/Alpha.java	47	length	(85): // seventh over-length source text
/abs/src/sub/BetaTest.java	8	length	(88): // nested test source is scanned too
/abs/src/Alpha.java	48	length	(95): // says "quoted" and has a back\slash
/abs/src/Alpha.java	49	tab	tab character in leading indentation
/abs/src/Alpha.java	50	trailing_whitespace	trailing whitespace
EOF
# The heredoc cannot carry a raw BEL, so the control-character row is appended
# separately. This row is the D-05 regression guard: before json_escape handled the
# C0 range, it made the envelope unparseable.
printf '/abs/src/Alpha.java\t51\tlength\t(81): // bel\007byte in the source text\n' >> "$tmp/style-rows.tsv"
: > "$tmp/style-empty.tsv"

out="$(ROOT_DIR="$ROOT" ROW_FILE="$tmp/style-rows.tsv" sh -c '. "$ROOT_DIR/lib/json.sh"; json_style_result cs3114 80 "$ROW_FILE" 2')"
valid_json "$out" "cs3114 style envelope stays valid JSON with a control character in the text"
contains "$out" '"schema":1' || fail "cs3114 style emits a schema:1 envelope"
contains "$out" '"command":"style"' || fail "cs3114 style emits the style command"
contains "$out" '"limit":80' || fail "cs3114 style reports the configured limit"
contains "$out" '"style":[' || fail "cs3114 style findings live on their own top-level array"
bel_escape="$(printf '\\u0007')"
contains "$out" "$bel_escape" || fail "cs3114 style escapes control characters as \\uXXXX"
printf '%s' "$out" | python3 -c '
import json, sys
doc = json.load(sys.stdin)
rows = doc["style"]
assert any("\x07" in r["message"] for r in rows), "no row decoded back to a raw BEL byte"
' >/dev/null || fail "cs3114 style control-character escape round-trips to the original byte"
printf '%s' "$out" | python3 -c '
import json, sys
rows = json.load(sys.stdin)["style"]
for r in rows:
    assert set(r) == {"file", "line", "message"}, "unexpected row keys: %r" % sorted(r)
    assert isinstance(r["line"], int) and not isinstance(r["line"], bool), "line is not a JSON number: %r" % (r["line"],)
assert any(r["file"].startswith("/") for r in rows), "no absolute path in the file field"
' >/dev/null || fail "cs3114 style rows are exactly {file, line, message} with an integer line"
row_count="$(printf '%s' "$out" | grep -o '"line":' | wc -l | tr -d ' ')"
[ "$row_count" = "12" ] || fail "cs3114 style emits every finding uncapped (got $row_count of 12)"
contains "$out" '"total":12' || fail "cs3114 style counts every finding"
contains "$out" '"over_limit":10' || fail "cs3114 style counts length findings"
contains "$out" '"tabs":1' || fail "cs3114 style counts tab findings"
contains "$out" '"trailing_whitespace":1' || fail "cs3114 style counts trailing-whitespace findings"
contains "$out" '"capped_deduction":10' || fail "cs3114 style caps the deduction at the 10-point budget"
contains "$out" '"ok":false' || fail "cs3114 style reports not-ok when findings exist"

out="$(ROOT_DIR="$ROOT" ROW_FILE="$tmp/style-empty.tsv" sh -c '. "$ROOT_DIR/lib/json.sh"; json_style_result cs3114 80 "$ROW_FILE" 2')"
valid_json "$out" "cs3114 clean style envelope is valid JSON"
contains "$out" '"ok":true' || fail "cs3114 style reports ok when there are no findings"
contains "$out" '"total":0' || fail "cs3114 style reports a zero total when there are no findings"
contains "$out" '"style":[]' || fail "cs3114 style emits an empty array when there are no findings"
pass "cs3114 style row contract"

# --- style producer: the scan itself, not just the JSON envelope -------------
# Boundary cases are the point. The rule is strictly length > limit, so an
# exactly-80 line must pass and an exactly-81 line must fail; docs/style-check-
# validation.md pins that boundary to 22 real Web-CAT remarks.
styledir="$tmp/styleproj"
mkdir -p "$styledir/src"
{
  printf '%s\n' "$(printf 'a%.0s' $(seq 1 80))"
  printf '%s\n' "$(printf 'b%.0s' $(seq 1 81))"
  printf '%s\n' "$(printf 'c%.0s' $(seq 1 79))"
  printf '\tint x = 1;\n'
  printf 'int y = 2;   \n'
} > "$styledir/src/Sample.java"
cat > "$styledir/.webcat.toml" <<'TOML'
profile = "cs3114"
src = "src"
TOML

out="$(cd "$styledir" && "$ROOT/bin/webcat" style 2>&1)"
valid_json "$out" "style producer emits valid JSON"
contains "$out" '"command":"style"' || fail "style producer emits the style command"
contains "$out" '"files_scanned":1' || fail "style producer scans the source tree"
# Only the 81-char line: 80 passes, 79 passes, and cs3114 ships style_rules=length
# so the tab and trailing-whitespace lines must NOT become rows.
contains "$out" '"over_limit":1' || fail "style producer flags exactly the over-length line"
contains "$out" '"total":1' || fail "style producer emits no rows for disabled rules"
contains "$out" '"tabs":0' || fail "style producer leaves tab findings off for cs3114"
contains "$out" '"trailing_whitespace":0' || fail "style producer leaves trailing-whitespace off for cs3114"
printf '%s' "$out" | python3 -c '
import json,sys
rows=json.load(sys.stdin)["style"]
assert len(rows)==1, rows
assert rows[0]["line"]==2, rows[0]
assert rows[0]["message"].startswith("(81): "), rows[0]
' >/dev/null || fail "style producer reports the right line with its length"
pass "cs3114 style producer boundary"

# Enabling the unevidenced rules is opt-in, and turning them on must actually
# surface them -- otherwise style_rules would be a silent no-op.
sed -i.bak 's/^style_rules=length$/style_rules=length,tab,trailing_whitespace/' "$ROOT/profiles/cs3114/profile.conf"
# `|| true` is load-bearing: the script runs under `set -e`, so without it a
# nonzero exit here would abort before the restore below and leave a TRACKED
# profile.conf permanently modified in the working tree.
out="$(cd "$styledir" && "$ROOT/bin/webcat" style 2>&1)" || true
mv "$ROOT/profiles/cs3114/profile.conf.bak" "$ROOT/profiles/cs3114/profile.conf"
contains "$out" '"tabs":1' || fail "style_rules can enable the tab rule"
contains "$out" '"trailing_whitespace":1' || fail "style_rules can enable the trailing-whitespace rule"
pass "cs3114 style_rules toggles optional rules"

# A scaffold profile must say so in doctor, or its output reads as authoritative.
out="$(cd "$styledir" && "$ROOT/bin/webcat" --profile cs1114 doctor 2>&1)"
valid_json "$out" "cs1114 doctor emits valid JSON"
contains "$out" '"evidence":"none"' || fail "cs1114 is marked as unverified scaffolding"
contains "$out" 'have NOT been verified' || fail "cs1114 doctor warns that its rules are unverified"
out="$(cd "$styledir" && "$ROOT/bin/webcat" doctor 2>&1)"
contains "$out" '"evidence":"graded-reports"' || fail "cs3114 is marked as evidence-backed"
contains "$out" '"evidence_warning":null' || fail "an evidenced profile carries no scaffold warning"
pass "profile evidence is surfaced in doctor"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp"
make_fake_pit_fixture "$tmp"
write_fake_pit_config "$tmp" "Alpha"
out="$(cd "$tmp" && "$WEBCAT" mutate)"
valid_json "$out" "cs3114 fake PIT mutate emits valid JSON"
contains "$out" '"command":"mutate"' || fail "cs3114 fake PIT emits mutate command"
contains "$out" '"engine":"pit"' || fail "cs3114 fake PIT reports PIT engine"
contains "$out" '"pct":' || fail "cs3114 fake PIT reports mutation percentage"
contains "$out" '"status_counts"' || fail "cs3114 fake PIT reports status counts"
contains "$out" '"target_classes":["Alpha"]' || fail "cs3114 fake PIT reports target classes"
contains "$out" '"target_tests":["AlphaTest"]' || fail "cs3114 fake PIT reports target tests"
contains "$out" '"killing_test":"exact-mutators"' || fail "cs3114 fake PIT receives exact mutators"
contains "$out" '"survivors":' || fail "cs3114 fake PIT reports survivors"
contains "$out" '"undetected":' || fail "cs3114 fake PIT reports undetected rows"
pass "cs3114 fake PIT mutation success"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp"
make_fake_pit_fixture "$tmp"
write_fake_pit_config "$tmp" "Alpha"
bad_root="$tmp/bad-root"
mkdir -p "$bad_root"
cp -R "$ROOT/bin" "$ROOT/lib" "$ROOT/profiles" "$bad_root/"
awk '
  /^pit_mutators=/ { print "pit_mutators=DEFAULTS"; next }
  { print }
' "$ROOT/profiles/cs3114/profile.conf" > "$bad_root/profiles/cs3114/profile.conf"
if (cd "$tmp" && "$bad_root/bin/webcat" mutate > "$tmp/mutator-drift.json" 2>/dev/null); then
  fail "cs3114 mutator drift should exit non-zero"
fi
out="$(cat "$tmp/mutator-drift.json")"
valid_json "$out" "cs3114 mutator drift emits valid JSON"
contains "$out" '"kind":"mutator_drift"' || fail "cs3114 mutator drift is classified"
pass "cs3114 mutator drift guard"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp"
make_fake_pit_fixture "$tmp"
write_fake_pit_config "$tmp" "EmptyCsv"
if (cd "$tmp" && "$WEBCAT" mutate > "$tmp/empty-mutations.json" 2>/dev/null); then
  fail "cs3114 empty mutation CSV should exit non-zero"
fi
out="$(cat "$tmp/empty-mutations.json")"
valid_json "$out" "cs3114 empty mutation CSV emits valid JSON"
contains "$out" '"kind":"empty_mutations"' || fail "cs3114 empty mutation CSV is classified"
pass "cs3114 empty mutation CSV guard"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp/fake-junit/org/junit/runner" "$tmp/fake-junit/org/junit" "$tmp/empty-student" "$tmp/empty-hamcrest" "$tmp/src"
cat > "$tmp/fake-junit/org/junit/Test.java" <<'EOF'
package org.junit;
public @interface Test {}
EOF
cat > "$tmp/fake-junit/org/junit/Assert.java" <<'EOF'
package org.junit;
public class Assert {
    public static void assertTrue(boolean value) {
        if (!value) {
            throw new AssertionError();
        }
    }
}
EOF
cat > "$tmp/fake-junit/org/junit/runner/JUnitCore.java" <<'EOF'
package org.junit.runner;
public class JUnitCore {
    public static void main(String[] args) {
        System.out.println("OK (" + args.length + " tests)");
    }
}
EOF
"$JAVAC_BIN" -d "$tmp/fake-junit-classes" $(find "$tmp/fake-junit" -name '*.java' -type f)
"$JAR_BIN" cf "$tmp/junit.jar" -C "$tmp/fake-junit-classes" .
"$JAR_BIN" cf "$tmp/student.jar" -C "$tmp/empty-student" .
"$JAR_BIN" cf "$tmp/hamcrest.jar" -C "$tmp/empty-hamcrest" .
cat > "$tmp/src/AlphaTest.java" <<'EOF'
import org.junit.Test;
import static org.junit.Assert.*;
public class AlphaTest {
    @Test
    public void passes() {
        assertTrue(true);
    }
}
EOF
cat > "$tmp/src/BetaTest.java" <<'EOF'
import org.junit.Test;
public class BetaTest {
    @Test
    public void alsoPasses() {
    }
}
EOF
cat > "$tmp/.webcat.toml" <<EOF
profile = "cs3114"
src = "src"
student_jar = "$tmp/student.jar"
junit_jar = "$tmp/junit.jar"
hamcrest_jar = "$tmp/hamcrest.jar"
javac_bin = "$JAVAC_BIN"
target_tests = "AlphaTest,BetaTest"
EOF
out="$(cd "$tmp" && "$WEBCAT" test)"
valid_json "$out" "cs3114 fixture emits valid JSON"
contains "$out" '"command":"test"' || fail "cs3114 fixture emits test command"
contains "$out" '"schema":1' || fail "cs3114 fixture emits schema"
contains "$out" '"profile":"cs3114"' || fail "cs3114 fixture emits profile"
contains "$out" '"ok":true' || fail "cs3114 fixture passes"
contains "$out" '"total":2' || fail "cs3114 fixture runs comma-separated test classes"
contains "$out" '"failed":0' || fail "cs3114 fixture has no failures"
pass "cs3114 direct junit fixture"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp/empty-student" "$tmp/src"
"$JAR_BIN" cf "$tmp/student.jar" -C "$tmp/empty-student" .
cat > "$tmp/src/GammaTest.java" <<'EOF'
public class GammaTest {
    public void passes() {
    }
}
EOF
cat > "$tmp/.webcat.toml" <<EOF
profile = "cs3114"
src = "src"
student_jar = "$tmp/student.jar"
javac_bin = "$JAVAC_BIN"
target_tests = "GammaTest"
EOF
if (cd "$tmp" && "$WEBCAT" test > "$tmp/junit-failed.json" 2>/dev/null); then
  fail "cs3114 launcher failure should exit non-zero"
fi
out="$(cat "$tmp/junit-failed.json")"
valid_json "$out" "cs3114 launcher failure emits valid JSON"
contains "$out" '"kind":"junit_failed"' || fail "cs3114 launcher failure is classified as junit_failed"
if contains "$out" '"kind":"zero_tests"'; then
  fail "cs3114 launcher failure must not be zero_tests"
fi
pass "cs3114 launcher failure classification"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp/fake-junit/org/junit/runner" "$tmp/empty-student" "$tmp/empty-hamcrest" "$tmp/src"
cat > "$tmp/fake-junit/org/junit/runner/JUnitCore.java" <<'EOF'
package org.junit.runner;
public class JUnitCore {
    public static void main(String[] args) {
        System.out.println("OK (0 tests)");
    }
}
EOF
"$JAVAC_BIN" -d "$tmp/fake-junit-classes" $(find "$tmp/fake-junit" -name '*.java' -type f)
"$JAR_BIN" cf "$tmp/junit.jar" -C "$tmp/fake-junit-classes" .
"$JAR_BIN" cf "$tmp/student.jar" -C "$tmp/empty-student" .
"$JAR_BIN" cf "$tmp/hamcrest.jar" -C "$tmp/empty-hamcrest" .
cat > "$tmp/src/NoTests.java" <<'EOF'
public class NoTests {
}
EOF
cat > "$tmp/.webcat.toml" <<EOF
profile = "cs3114"
src = "src"
student_jar = "$tmp/student.jar"
junit_jar = "$tmp/junit.jar"
hamcrest_jar = "$tmp/hamcrest.jar"
javac_bin = "$JAVAC_BIN"
target_tests = "NoTests"
EOF
if (cd "$tmp" && "$WEBCAT" test > "$tmp/zero-tests.json" 2>/dev/null); then
  fail "cs3114 zero tests should exit non-zero"
fi
out="$(cat "$tmp/zero-tests.json")"
valid_json "$out" "cs3114 zero-test failure emits valid JSON"
contains "$out" '"kind":"zero_tests"' || fail "cs3114 zero-test failure is classified as zero_tests"
pass "cs3114 zero-test guard"

cleanup
tmp="${TMPDIR:-/tmp}/webcat-test-$$"
mkdir -p "$tmp/fake-junit/org/junit/runner" "$tmp/fake-junit/org/junit" "$tmp/empty-student" "$tmp/empty-hamcrest" "$tmp/src"
cat > "$tmp/fake-junit/org/junit/Test.java" <<'EOF'
package org.junit;
public @interface Test {}
EOF
cat > "$tmp/fake-junit/org/junit/Assert.java" <<'EOF'
package org.junit;
public class Assert {
    public static void assertTrue(boolean value) {
        if (!value) {
            throw new AssertionError();
        }
    }
}
EOF
cat > "$tmp/fake-junit/org/junit/runner/JUnitCore.java" <<'EOF'
package org.junit.runner;
public class JUnitCore {
    public static void main(String[] args) {
        System.out.println("OK (" + args.length + " tests)");
    }
}
EOF
"$JAVAC_BIN" -d "$tmp/fake-junit-classes" $(find "$tmp/fake-junit" -name '*.java' -type f)
"$JAR_BIN" cf "$tmp/junit.jar" -C "$tmp/fake-junit-classes" .
"$JAR_BIN" cf "$tmp/student.jar" -C "$tmp/empty-student" .
"$JAR_BIN" cf "$tmp/hamcrest.jar" -C "$tmp/empty-hamcrest" .
cat > "$tmp/src/AlphaTest.java" <<'EOF'
import org.junit.Test;
import static org.junit.Assert.*;
public class AlphaTest {
    @Test
    public void passes() {
        assertTrue(true);
    }
}
EOF
cat > "$tmp/.webcat.toml" <<EOF
profile = "cs3114"
src = "src"
student_jar = "$tmp/student.jar"
junit_jar = "$tmp/junit.jar"
hamcrest_jar = "$tmp/hamcrest.jar"
javac_bin = "$JAVAC_BIN"
target_tests = "AlphaTest"
pit_dir = "$tmp/missing-pit"
EOF
out="$(cd "$tmp" && "$WEBCAT" report)"
valid_json "$out" "cs3114 report emits valid JSON"
contains "$out" '"command":"report"' || fail "cs3114 report emits report command"
contains "$out" '"local":{"test":' || fail "cs3114 report embeds local test result"
contains "$out" '"coverage":{"schema":1,"command":"coverage","ok":false' || fail "cs3114 report embeds coverage result"
contains "$out" '"mutation":{"schema":1,"command":"mutate","ok":false' || fail "cs3114 report embeds mutation error"
contains "$out" '"submission":{"root":' || fail "cs3114 report embeds submission summary"
contains "$out" '"source_files":[' || fail "cs3114 report lists source files"
contains "$out" '"local_jacoco_coverage_uncalibrated"' || fail "cs3114 report labels JaCoCo as uncalibrated"
contains "$out" '"local_pit_mutation_uncalibrated"' || fail "cs3114 report labels PIT as uncalibrated"
contains "$out" '"unsupported":["assignment_metadata","official_style_score","design_readability_score","hidden_reference_correctness","problem_coverage","valid_test_percentage","official_final_score","early_bonus","authenticated_submit"]' || fail "cs3114 report labels Web-CAT-only fields"
pass "cs3114 report parity labels"

if "$WEBCAT" --profile missing doctor >/tmp/webcat-missing-profile.out 2>/dev/null; then
  fail "unknown profile should fail"
fi
contains "$(cat /tmp/webcat-missing-profile.out)" '"kind":"unknown_profile"' || fail "unknown profile emits JSON error"
pass "unknown profile failure"
