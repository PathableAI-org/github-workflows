#!/usr/bin/env bash
# Print the current scheme version an action uses, failing loudly when it can't be read as a number.
#
# Usage: scheme.sh <decide|record>
set -euo pipefail

case ${1:-} in
  decide) file=actions/reuse-decide/action.yml ;;
  record) file=actions/reuse-record/action.yml ;;
  *) echo "usage: scheme.sh <decide|record>" >&2; exit 1 ;;
esac
id=$1
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
v=$(yq ".runs.steps[] | select(.id == \"$id\") | .env.SCHEME" "$here/$file")
if ! [[ $v =~ ^[0-9]+$ ]]; then
  echo "::error::could not read the SCHEME of step '$id' in $file (got '$v')" >&2
  exit 1
fi
echo "$v"
