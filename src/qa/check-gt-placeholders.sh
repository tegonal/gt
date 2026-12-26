#!/usr/bin/env bash
#
#    __                          __
#   / /____ ___ ____  ___  ___ _/ /       This script is provided to you by https://github.com/tegonal/gt
#  / __/ -_) _ `/ _ \/ _ \/ _ `/ /        Copyright 2022 Tegonal Genossenschaft <info@tegonal.com>
#  \__/\__/\_, /\___/_//_/\_,_/_/         It is licensed under European Union Public License v. 1.2
#         /___/                           Please report bugs and contribute back your improvements
#
#                                         Version: v3.4.0-SNAPSHOT
#######  Description  #############
#
#  Function which checks that files a given find command finds only contain valid gt placeholders
#
#######  Usage  ###################
#
#    #!/usr/bin/env bash
#    set -euo pipefail
#    shopt -s inherit_errexit || { echo >&2 "ERROR: inherit_errexit requires bash version >=4.4" && exit 1; }
#    scriptsDir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null && pwd 2>/dev/null)"
#    # Assumes gt scripts were fetched with gt - adjust location accordingly
#    dir_of_gt="$scriptsDir/../lib/gt/src"
#    # Assumes tegonal's scripts were fetched with gt - adjust location accordingly
#    dir_of_tegonal_scripts="$scriptsDir/../lib/tegonal-scripts/src"
#    source "$dir_of_tegonal_scripts/setup_tegonal_scripts.sh" "$dir_of_tegonal_scripts"
#    sourceOnce "$dir_of_gt/qa/check-gt-placeholders.sh"
#
#    function findScripts() {
#    	find "$scriptsDir/../src" -name "*.sh" -not -name "*.doc.sh" "$@"
#    }
#
#    # uses the function findScripts which determines which files shall be checked for placeholders
#    checkGtPlaceholders findScripts
#
###################################
set -euo pipefail
shopt -s inherit_errexit || { echo >&2 "ERROR: inherit_errexit requires bash version >=4.4" && exit 1; }
unset CDPATH

if ! [[ -v dir_of_gt ]]; then
	dir_of_gt="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null && pwd 2>/dev/null)/.."
	readonly dir_of_gt
fi

if ! [[ -v dir_of_tegonal_scripts ]]; then
	dir_of_tegonal_scripts="$dir_of_gt/../lib/tegonal-scripts/src"
	source "$dir_of_tegonal_scripts/setup_tegonal_scripts.sh" "$dir_of_tegonal_scripts"
fi
sourceOnce "$dir_of_tegonal_scripts/utility/checks.sh"

function checkGtPlaceholders() {
	if (($# != 1)); then
		logError "Exactly one argument needs to be passed to checkGtPlaceholders, given \033[0;36m%s\033[0m\nFollowing a description of the parameters:" "$#"
		echo >&2 '1: functionName    Function which is called to determine what files should be checked. It should be based on find and allow to pass further arguments (we will i.a. pass -print0)'
		printStackTrace
		exit 9
	fi
	local -r checkGtPlaceholders_findFilesToCheck=$1
	shift 1 || traceAndDie "could not shift by 1"
	exitIfArgIsNotFunction "$checkGtPlaceholders_findFilesToCheck" 1

	local file line token identifier placeholderType openPlaceholder
	local -i lineNumber fileCounter=0 errorCounter=0 placeholderCounter=0 startCount endCount
	local -A identifiers startCounts endCounts firstStartLine firstEndLine

	local -r placeholderCandidateRegex='(gt-pl[[:alnum:]_]{6,}-[[:alnum:]_][[:alnum:]_-]*)'

	if ! while IFS= read -r -d $'\0' file; do
		((++fileCounter))
		identifiers=()
		startCounts=()
		endCounts=()
		firstStartLine=()
		firstEndLine=()
		lineNumber=0
		openPlaceholder=""

		# shellcheck disable=SC2094	# we don't write to the file, all good
		while IFS= read -r line || [[ -n "$line" ]]; do
			((++lineNumber))

			[[ "$line" =~ $placeholderCandidateRegex ]] || continue
			token="${BASH_REMATCH[1]}"

			# -start and -end need to be on different lines, hence there can only be one placeholder per line
			if [[ "${line#*"$token"}" =~ $placeholderCandidateRegex ]]; then
				logError "more than one gt placeholder in %s:%s, -start and -end need to be on different lines" \
					"$file" "$lineNumber"
				((++errorCounter))
				continue
			fi

			# the token charset includes '-', so a directly following '-->' (or '--') got swallowed, strip it
			while [[ "$token" == *- ]]; do token="${token%-}"; done

			if [[ "$token" =~ ^gt-placeholder-([[:alnum:]_-]+)-(start|end)$ ]]; then
				identifier="${BASH_REMATCH[1]}"
				placeholderType="${BASH_REMATCH[2]}"
				identifiers["$identifier"]=1
				if [[ "$placeholderType" == start ]]; then
					startCounts["$identifier"]=$((${startCounts["$identifier"]:-0} + 1))
					[[ -v firstStartLine["$identifier"] ]] || firstStartLine["$identifier"]=$lineNumber
				else
					endCounts["$identifier"]=$((${endCounts["$identifier"]:-0} + 1))
					[[ -v firstEndLine["$identifier"] ]] || firstEndLine["$identifier"]=$lineNumber
				fi

				if [[ "$placeholderType" == start ]]; then
					if [[ -z "$openPlaceholder" ]]; then
						openPlaceholder="$identifier"
					elif [[ "$openPlaceholder" != "$identifier" ]]; then
						logError "gt placeholder \033[0;36mgt-placeholder-%s\033[0m starts inside gt-placeholder-%s in %s:%s, placeholders must not overlap or be nested" \
							"$identifier" "$openPlaceholder" "$file" "$lineNumber"
						((++errorCounter))
					fi
				elif [[ "$openPlaceholder" == "$identifier" ]]; then
					openPlaceholder=""
				fi

			else
				logError "invalid gt placeholder \033[0;36m%s\033[0m in %s:%s, expected gt-placeholder-<id>-start|end (typo, missing suffix or unsupported character in the id?)" \
					"$token" "$file" "$lineNumber"
				((++errorCounter))
			fi

		done <"$file"

		for identifier in "${!identifiers[@]}"; do
			((++placeholderCounter))
			startCount=${startCounts["$identifier"]:-0}
			endCount=${endCounts["$identifier"]:-0}

			if ((startCount != 1 || endCount != 1)); then
				logError "unmatched gt placeholder \033[0;36mgt-placeholder-%s\033[0m in %s: found %s ...-start and %s ...-end" \
					"$identifier" "$file" "$startCount" "$endCount"
				((++errorCounter))
			elif ((firstStartLine["$identifier"] > firstEndLine["$identifier"])); then
				logError "gt placeholder \033[0;36mgt-placeholder-%s\033[0m in %s: -end (line %s) comes before -start (line %s)" \
					"$identifier" "$file" "${firstEndLine["$identifier"]}" "${firstStartLine["$identifier"]}"
				((++errorCounter))
			fi
		done

	done < <(
		"$checkGtPlaceholders_findFilesToCheck" -print0 ||
			# ignore permissions denied and such. Yet, we also ignore, if the find as such was wrong (e.g. a typo).
			# Thus we check below that at least 1 file was analysed
			true
	); then
		die "some error occurred in the while loop, see above"
	fi

	if ((errorCounter > 0)); then
		die "found %s gt-placeholder issues in %s files" "$errorCounter" "$fileCounter"
	elif ((fileCounter == 0)); then
		die "looks suspicious, no files were analysed, watch out for errors above"
	else
		logSuccess "no gt-placeholder issues found, checked %s files, found %s placeholders" "$fileCounter" "$placeholderCounter"
	fi
}

${__SOURCED__:+return}
checkGtPlaceholders "$@"
