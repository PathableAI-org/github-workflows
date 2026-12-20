#!/usr/bin/env bash
# Local checks for this repository: actionlint on every workflow, which also runs ShellCheck on their `run:`
# scripts, and ShellCheck on every shell script in the repository.
#
# Usage: bash scripts/check.sh [--base <commit>]
#
# --base is accepted so the orchestrate loop can pass its base commit; every check runs on the whole repository,
# because the repository is small. When actionlint or shellcheck is not on PATH, the pinned release below is
# downloaded once into .cache/tools/ and verified against its SHA-256 before use.
set -euo pipefail

ACTIONLINT_VERSION=1.7.9
SHELLCHECK_VERSION=0.12.0

root=$(git rev-parse --show-toplevel)
cd "$root"

while [ $# -gt 0 ]; do
  case "$1" in
    --base)
      shift
      [ $# -gt 0 ] || { echo "check.sh: --base needs a commit" >&2; exit 2; }
      shift
      ;;
    *)
      echo "check.sh: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

tools="$root/.cache/tools"
mkdir -p "$tools"

platform() {
  local os arch
  os=$(uname -s)
  arch=$(uname -m)
  case "$os/$arch" in
    Linux/x86_64) echo linux-amd64 ;;
    Linux/aarch64 | Linux/arm64) echo linux-arm64 ;;
    Darwin/x86_64) echo darwin-amd64 ;;
    Darwin/arm64) echo darwin-arm64 ;;
    *)
      echo "check.sh: no pinned tool download for $os/$arch; install actionlint and shellcheck yourself" >&2
      exit 2
      ;;
  esac
}

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

# fetch <url> <sha256> <file>
fetch() {
  curl -fsSL --retry 3 -o "$3" "$1"
  local got
  got=$(sha256 "$3")
  if [ "$got" != "$2" ]; then
    rm -f "$3"
    echo "check.sh: checksum mismatch for $1 (got $got)" >&2
    exit 1
  fi
}

ensure_shellcheck() {
  if command -v shellcheck >/dev/null 2>&1; then
    command -v shellcheck
    return
  fi
  local dir="$tools/shellcheck-v$SHELLCHECK_VERSION"
  if [ ! -x "$dir/shellcheck" ]; then
    local asset sum
    # Checksums: SHA-256 of the koalaman/shellcheck v0.12.0 release assets, which publish none of their own.
    case "$(platform)" in
      linux-amd64) asset=linux.x86_64 sum=28827970d4166f58329182a0593f506ea54b40e34f18414ff43392baff9dc754 ;;
      linux-arm64) asset=linux.aarch64 sum=ce1d8583a588c1065afc6808ee2d80746d463228323281e625300b3c5df35491 ;;
      darwin-amd64) asset=darwin.x86_64 sum=31b90f7479ff233e612e5a30b8120bd16194bc7453e9dfdbec40328ad791850a ;;
      darwin-arm64) asset=darwin.aarch64 sum=4ea9ce683eb2a3350fb87940161b0c2c15e5d98dff3f410860401c9c9664c11a ;;
    esac
    local archive="$tools/shellcheck.tar.xz"
    fetch "https://github.com/koalaman/shellcheck/releases/download/v$SHELLCHECK_VERSION/shellcheck-v$SHELLCHECK_VERSION.$asset.tar.xz" \
      "$sum" "$archive"
    tar -xJf "$archive" -C "$tools"
    rm -f "$archive"
  fi
  echo "$dir/shellcheck"
}

ensure_actionlint() {
  if command -v actionlint >/dev/null 2>&1; then
    command -v actionlint
    return
  fi
  local dir="$tools/actionlint-v$ACTIONLINT_VERSION"
  if [ ! -x "$dir/actionlint" ]; then
    local asset sum
    # Checksums: rhysd/actionlint v1.7.9 actionlint_1.7.9_checksums.txt.
    case "$(platform)" in
      linux-amd64) asset=linux_amd64 sum=233b280d05e100837f4af1433c7b40a5dcb306e3aa68fb4f17f8a7f45a7df7b4 ;;
      linux-arm64) asset=linux_arm64 sum=6b82a3b8c808bf1bcd39a95aced22fc1a026eef08ede410f81e274af8deadbbc ;;
      darwin-amd64) asset=darwin_amd64 sum=f89a910e90e536f60df7c504160247db01dd67cab6f08c064c1c397b76c91a79 ;;
      darwin-arm64) asset=darwin_arm64 sum=855e49e823fc68c6371fd6967e359cde11912d8d44fed343283c8e6e943bd789 ;;
    esac
    local archive="$tools/actionlint.tar.gz"
    fetch "https://github.com/rhysd/actionlint/releases/download/v$ACTIONLINT_VERSION/actionlint_${ACTIONLINT_VERSION}_$asset.tar.gz" \
      "$sum" "$archive"
    mkdir -p "$dir"
    tar -xzf "$archive" -C "$dir" actionlint
    rm -f "$archive"
  fi
  echo "$dir/actionlint"
}

shellcheck_bin=$(ensure_shellcheck)
actionlint_bin=$(ensure_actionlint)

status=0

echo "== actionlint"
if ! "$actionlint_bin" -shellcheck "$shellcheck_bin"; then
  status=1
fi

echo "== shellcheck"
scripts=()
while IFS= read -r -d '' file; do
  scripts+=("$file")
done < <(git ls-files -z --cached --others --exclude-standard -- '*.sh')
if [ "${#scripts[@]}" -gt 0 ] && ! "$shellcheck_bin" "${scripts[@]}"; then
  status=1
fi

if [ "$status" -eq 0 ]; then
  echo "All checks passed."
fi
exit "$status"
