#!/usr/bin/env bash
#
#    __                          __
#   / /____ ___ ____  ___  ___ _/ /       This script is provided to you by https://github.com/tegonal/gt
#  / __/ -_) _ `/ _ \/ _ \/ _ `/ /        Copyright 2022 Tegonal Genossenschaft <info@tegonal.com>
#  \__/\__/\_, /\___/_//_/\_,_/_/         It is licensed under European Union Public License v. 1.2
#         /___/                           Please report bugs and contribute back your improvements
#
#                                         Version: v4.1.0-SNAPSHOT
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

	local file line identifier placeholderType openPlaceholder
	local -i lineNumber fileCounter=0 errorCounter=0 placeholderCounter=0 startCount endCount
	local -A identifiers startCounts endCounts firstStartLine firstEndLine

	# written via $marker so that this script does not contain literals which it would report itself
	local -r marker="gt-placeholder"
	# the suffix needs to be followed by a space, a closing comment or the end of the line
	local -r boundaryRegex='([[:space:]]|-->|\*/|$)'
	local -r startRegex="$marker-([[:alnum:]._-]+)-start$boundaryRegex"
	local -r endRegex="$marker-([[:alnum:]._-]+)-end$boundaryRegex"
	# a correct marker and suffix but something follows the suffix, e.g. a version
	local -r suffixedRegex="($marker-[[:alnum:]._-]+-(start|end)[^[:space:]]*)"
	# catches typos in the marker or suffix, but only for text which resembles a whole placeholder
	local -r resemblingRegex='(gt-pl[[:alnum:]_]{6,}-.+-(s[[:alnum:]]{2,4}|e[[:alnum:]]{1,3}))([^[:alnum:]_]|$)'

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

			if [[ "$line" =~ $startRegex ]]; then
				placeholderType=start
			elif [[ "$line" =~ $endRegex ]]; then
				placeholderType=end
			elif [[ "$line" =~ $suffixedRegex ]]; then
				logError "invalid gt placeholder \033[0;36m%s\033[0m in %s:%s, -start|-end needs to be followed by a space, -->, */ or the end of the line" \
					"${BASH_REMATCH[1]}" "$file" "$lineNumber"
				((++errorCounter))
				continue
			elif [[ "$line" =~ $resemblingRegex ]]; then
				logError "invalid gt placeholder \033[0;36m%s\033[0m in %s:%s, expected %s-<id>-start|end where <id> consists of alphanumeric characters as well as . _ or -" \
					"${BASH_REMATCH[1]}" "$file" "$lineNumber" "$marker"
				((++errorCounter))
				continue
			else
				continue
			fi
			identifier="${BASH_REMATCH[1]}"

			# -start and -end need to be on different lines, hence there can only be one placeholder per line
			if [[ "${line#*"$marker-"}" == *"$marker-"* ]]; then
				logError "more than one gt placeholder in %s:%s, -start and -end need to be on different lines" \
					"$file" "$lineNumber"
				((++errorCounter))
				continue
			fi
			identifiers["$identifier"]=1

			if [[ "$placeholderType" == start ]]; then
				startCounts["$identifier"]=$((${startCounts["$identifier"]:-0} + 1))
				[[ -v firstStartLine["$identifier"] ]] || firstStartLine["$identifier"]=$lineNumber
				if [[ -z "$openPlaceholder" ]]; then
					openPlaceholder="$identifier"
				elif [[ "$openPlaceholder" != "$identifier" ]]; then
					logError "gt placeholder \033[0;36m%s-%s\033[0m starts inside %s-%s in %s:%s, placeholders must not overlap or be nested" \
						"$marker" "$identifier" "$marker" "$openPlaceholder" "$file" "$lineNumber"
					((++errorCounter))
				fi
			else
				endCounts["$identifier"]=$((${endCounts["$identifier"]:-0} + 1))
				[[ -v firstEndLine["$identifier"] ]] || firstEndLine["$identifier"]=$lineNumber
				if [[ "$openPlaceholder" == "$identifier" ]]; then
					openPlaceholder=""
				fi
			fi

		done <"$file"

		for identifier in "${!identifiers[@]}"; do
			((++placeholderCounter))
			startCount=${startCounts["$identifier"]:-0}
			endCount=${endCounts["$identifier"]:-0}

			if ((startCount != 1 || endCount != 1)); then
				logError "unmatched gt placeholder \033[0;36m%s-%s\033[0m in %s: found %s ...-start and %s ...-end" \
					"$marker" "$identifier" "$file" "$startCount" "$endCount"
				((++errorCounter))
			elif ((firstStartLine["$identifier"] > firstEndLine["$identifier"])); then
				logError "gt placeholder \033[0;36m%s-%s\033[0m in %s: -end (line %s) comes before -start (line %s)" \
					"$marker" "$identifier" "$file" "${firstEndLine["$identifier"]}" "${firstStartLine["$identifier"]}"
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
