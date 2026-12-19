#!/usr/bin/env bash
# Make the deterministic local commits one self-test scenario needs, on top of the current checkout.
#
# Usage: scenario.sh <scenario> <seed|check>
#   seed   the edit that the earlier, recorded pass saw (a no-op for scenarios with no seed fixture)
#   check  everything the later run sees: the seed edit plus the scenario's own edits
#
# Fixtures: scenarios/<scenario>/{subject,seed,check}/ - seed/ and check/ files overwrite the same names in subject/.
set -euo pipefail

scenario=${1:?scenario}
step=${2:?step}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
dir="$here/scenarios/$scenario"
[ -d "$dir/subject" ] || { echo "unknown scenario '$scenario'" >&2; exit 1; }

git config user.name "self-test"
git config user.email "self-test@example.invalid"
export GIT_AUTHOR_DATE="2000-01-01T00:00:00Z" GIT_COMMITTER_DATE="2000-01-01T00:00:00Z"

overlay() { # overlay <fixture-subdir> <message>
  [ -d "$dir/$1" ] || return 0
  cp -R "$dir/$1/." "$dir/subject/"
  git add -A -- "$dir/subject"
  git commit -q -m "self-test: $scenario $2"
}

case $step in
  seed) overlay seed "seed" ;;
  check)
    case $scenario in
      unchanged | force) ;;
      touch)
        overlay seed "seed"
        # Same bytes again: a new file mtime and a new commit, but no content change.
        cp "$dir/subject/subject.txt" "$dir/subject/subject.txt.tmp" && mv "$dir/subject/subject.txt.tmp" "$dir/subject/subject.txt"
        touch "$dir/subject/subject.txt"
        git add -A -- "$dir/subject"
        git commit -q --allow-empty -m "self-test: $scenario rewrite with identical content"
        ;;
      comment)
        overlay seed "seed"
        printf '# comment added after the pass\n' >>"$dir/subject/subject.txt"
        git add -A -- "$dir/subject"
        git commit -q -m "self-test: $scenario comment only"
        ;;
      *)
        overlay seed "seed"
        overlay check "check"
        ;;
    esac
    ;;
  *) echo "unknown step '$step'" >&2; exit 1 ;;
esac
