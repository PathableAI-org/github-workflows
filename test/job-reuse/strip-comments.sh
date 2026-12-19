#!/usr/bin/env bash
# Fingerprint command used by the comment scenario: print the selected files without their `#` comment lines.
set -euo pipefail
while IFS= read -r file; do
  grep -v '^#' "$file" || true
done <"$REUSE_FILES"
