#!/usr/bin/env bash

# Produces the style rows that json_style_result folds into a score estimate.
#
# The scan is textual and never compiles. That is deliberate: style deductions do
# not depend on the code building, and a broken build is exactly when a student
# is iterating hardest, so this still answers there.
#
# Which rules may emit rows is profile-controlled via style_rules. cs3114 ships
# `length` alone: tabs and trailing whitespace belong to the same checkstyle
# family but never fired across the nine graded reports on file, and
# json_style_result folds *every* row into capped_deduction -- so enabling an
# unevidenced rule would overstate the predicted point loss rather than just
# adding a note. See profiles/cs3114/profile.conf for the evidence.
style_linelength() {
  root="$(project_root)"
  src_dir="$(abs_path "$WEBCAT_SRC" "$root")"
  limit="$PROFILE_LINE_LENGTH"
  [ -n "$limit" ] || limit=80
  rules="$PROFILE_STYLE_RULES"
  [ -n "$rules" ] || rules="length"

  if [ ! -d "$src_dir" ]; then
    json_error "style" "missing_src" "source directory not found: $src_dir" "Set src in .webcat.toml."
    return 1
  fi

  row_file="$root/.webcat-build/style-rows.tsv"
  mkdir -p "$root/.webcat-build"
  : > "$row_file"

  files_scanned="$(find "$src_dir" -name '*.java' -type f | wc -l | tr -d ' ')"
  if [ "$files_scanned" -eq 0 ]; then
    json_error "style" "no_sources" "no .java files under $src_dir" "Check src in .webcat.toml; Web-CAT grades a flat src directory."
    return 1
  fi

  # Newline-delimited rather than -print0: that flag is not POSIX, and a source
  # path containing a newline could not compile into a class Web-CAT would grade.
  # Sorted so a rerun with no edits produces a byte-identical row file.
  find "$src_dir" -name '*.java' -type f | sort | while IFS= read -r java_file; do
    # Only \n is stripped, never \r -- classic.py:530-534 measures the same way,
    # so on a CRLF file the carriage return counts toward the length in both.
    awk -v file="$java_file" -v limit="$limit" -v rules=",$rules," '
      {
        n = length($0)
        if (rules ~ /,length,/ && n > limit) {
          printf "%s\t%d\tlength\t(%d): %s\n", file, NR, n, $0
        }
        if (rules ~ /,tab,/ && index($0, "\t") > 0) {
          printf "%s\t%d\ttab\ttab character in the line\n", file, NR
        }
        if (rules ~ /,trailing_whitespace,/ && $0 ~ /[ \t]$/) {
          printf "%s\t%d\ttrailing_whitespace\ttrailing whitespace\n", file, NR
        }
      }
    ' "$java_file"
  done >> "$row_file"

  json_style_result "$WEBCAT_PROFILE" "$limit" "$row_file" "$files_scanned"
}
