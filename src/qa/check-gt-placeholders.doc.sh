#!/usr/bin/env bash
set -euo pipefail
shopt -s inherit_errexit || { echo >&2 "ERROR: inherit_errexit requires bash version >=4.4" && exit 1; }
scriptsDir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null && pwd 2>/dev/null)"
# Assumes gt scripts were fetched with gt - adjust location accordingly
dir_of_gt="$scriptsDir/../lib/gt/src"
# Assumes tegonal's scripts were fetched with gt - adjust location accordingly
dir_of_tegonal_scripts="$scriptsDir/../lib/tegonal-scripts/src"
source "$dir_of_tegonal_scripts/setup_tegonal_scripts.sh" "$dir_of_tegonal_scripts"
sourceOnce "$dir_of_gt/qa/check-gt-placeholders.sh"

function findScripts() {
	find "$scriptsDir/../src" -name "*.sh" -not -name "*.doc.sh" "$@"
}

# uses the function findScripts which determines which files shall be checked for placeholders
checkGtPlaceholders findScripts
