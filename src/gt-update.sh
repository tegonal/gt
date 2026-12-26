#!/usr/bin/env bash
#
#    __                          __
#   / /____ ___ ____  ___  ___ _/ /       This script is provided to you by https://github.com/tegonal/gt
#  / __/ -_) _ `/ _ \/ _ \/ _ `/ /        Copyright 2022 Tegonal Genossenschaft <info@tegonal.com>
#  \__/\__/\_, /\___/_//_/\_,_/_/         It is licensed under European Union Public License v. 1.2
#         /___/                           Please report bugs and contribute back your improvements
#
#                                         Version: v3.3.0-SNAPSHOT
#######  Description  #############
#
#  'update' command of gt: utility to update already pulled files
#
#######  Usage  ###################
#
#    #!/usr/bin/env bash
#
#    # updates all pulled files of all remotes to latest tag according to the tag-filter of the file
#    gt update
#
#    # updates all pulled files of remote tegonal-scripts to latest tag according to the tag-filter of the file
#    gt update -r tegonal-scripts
#
#    # updates/downgrades all pulled files of remote tegonal-scripts to tag v1.0.0 if the tag-filter of the file matches,
#    # (i.e. a file with tag-filter v2.* would not be downgraded to v1.0.0).
#    # Side note, if no filter was specified during `gt pull`, then .* is used per default which includes all tags -- see
#    # pulled.tsv to see the current tagFilter in use per file
#    gt update -r tegonal-scripts -t v1.0.0
#
#    # lists the updatable files of remote tegonal-scripts
#    get update -r tegonal-scripts --list true
#
###################################
set -euo pipefail
shopt -s inherit_errexit || {
	echo "please update to bash 5, see errors above"
	exit 1
}
unset CDPATH
export GT_VERSION='v3.3.0-SNAPSHOT'

if ! [[ -v dir_of_gt ]]; then
	dir_of_gt="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null && pwd 2>/dev/null)"
	readonly dir_of_gt
	source "$dir_of_gt/dirsSrc.source.sh"
fi
sourceOnce "$dir_of_gt/pulled-utils.sh"
sourceOnce "$dir_of_gt/utils.sh"
sourceOnce "$dir_of_gt/gt-pull.sh"
sourceOnce "$dir_of_gt/gt-remote.sh"
sourceOnce "$dir_of_tegonal_scripts/utility/git-utils.sh"
sourceOnce "$dir_of_tegonal_scripts/utility/parse-args.sh"

function gt_update() {
	local startTimestampInMs elapsedInSeconds
	startTimestampInMs="$(timestampInMs)" || true

	source "$dir_of_gt/common-constants.source.sh" || traceAndDie "could not source common-constants.source.sh"

	local remote workingDir list autoTrust tag
	# shellcheck disable=SC2034   # is passed by name to parseFnArgs
	local -ar params=(
		remote "$remoteParamPattern" '(optional) if set, only the files of this remote are updated, otherwise all'
		tag "$tagParamPattern" "(optional) define from which tag files shall be pulled, only valid if remote via $remoteParamPattern is specified"
		list "$listParamPattern" "(optional) if set to true, then no files are updated and instead a list with updatable files including versions are output -- default: false"
		autoTrust "$autoTrustParamPattern" "$autoTrustParamDocu"
		workingDir "$workingDirParamPattern" "$workingDirParamDocu"
	)
	local -r examples=$(
		# shellcheck disable=SC2312
		cat <<-EOM
			# updates all pulled files of all remotes to latest tag
			gt update

			# updates all pulled files of remote tegonal-scripts to latest tag
			gt update -r tegonal-scripts

			# updates/downgrades all pulled files of remote tegonal-scripts to tag v1.0.0
			gt update -r tegonal-scripts -t v1.0.0
		EOM
	)

	parseArguments params "$examples" "$GT_VERSION" "$@" || return $?
	if ! [[ -v remote ]]; then remote=""; fi
	if ! [[ -v workingDir ]]; then workingDir="$defaultWorkingDir"; fi
	if ! [[ -v autoTrust ]]; then autoTrust=false; fi
	if ! [[ -v tag ]]; then tag=""; fi
	if ! [[ -v list ]]; then list=false; fi
	exitIfNotAllArgumentsSet params "$examples" "$GT_VERSION"

	exitIfWorkingDirDoesNotExist "$workingDir"
	exitIfArgIsNotBoolean "$list" "$listParamPatternLong"
	exitIfArgIsNotBoolean "$autoTrust" "$autoTrustParamPatternLong"

	if [[ -n $tag && -z $remote ]]; then
		die "tag can only be defined if a remote is specified via %s" "$remoteParamPattern"
	fi

	local workingDirAbsolute
	workingDirAbsolute=$(readlink -m "$workingDir") || die "could not deduce workingDirAbsolute from %s" "$workingDir"
	local -r workingDirAbsolute

	local repo
	source "$dir_of_gt/paths.source.sh" || traceAndDie "could not source paths.source.sh"

	if [[ -n $tag ]] && ! (cd "$repo" && hasRemoteTag "$tag" "$remote" 2>/dev/null); then
		local majorVersion remoteTags filteredTags
		majorVersion=$(sed -E 's/^(v?[0-9]+)\..*/\1/' <<<"$tag")
		remoteTags=$(cd "$repo" && remoteTagsSorted "$remote" -r) || (logInfo >&2 "check your internet connection" && return 1) || return $?
		filteredTags=$(grep -E "^v?${majorVersion#v}" <<<"$remoteTags" || echo '')
		if [[ -n $filteredTags ]]; then
			die "remote %s does not have tag \033[0;36m%s\033[0m\nFollowing the available tags matching the same major version %s:\n%s" "$remote" "$tag" "$majorVersion" "$filteredTags"
		else
			die "remote %s does not have tag \033[0;36m%s\033[0m nor any tags matching the same major version %s\nFollowing the available tags:\n%s" "$remote" "$tag" "$majorVersion" "$remoteTags"
		fi
	fi

	local -i pulled=0
	local -i skipped=0
	local -i errors=0
	local -i updatable=0

	function gt_update_incrementError() {
		local -r entryFile=$1
		local -r remote=$2
		shift 2 || traceAndDie "could not shift by 2"
		logError "could not pull \033[0;36m%s\033[0m from remote %s" "$entryFile" "$remote"
		((++errors))
	}

	# shellcheck disable=SC2317   # called by name
	function gt_update_rePullInternal() {
		local -r remote=$1
		shift 1 || traceAndDie "could not shift by 1"

		local -a updatablePerRemote=()
		local previousTagFilter=""
		local previousLatestTag=""

		local currentDir
		currentDir=$(pwd) || die "could not determine currentDir, maybe it does not exist anymore?"
		local -r currentDir

		local -a gt_pull_parsed_args
		# we parse the arguments once so that we don't have to re-parse them for every file we might update,
		# unless we only --list the updates, then we don't parse them
		if [[ $list != true ]]; then
			local -a gt_pull_parsed_args
			gt_pull_parse_args gt_pull_parsed_args "$currentDir" \
				"$workingDirParamPatternLong" "$workingDirAbsolute" \
				"$remoteParamPatternLong" "$remote" \
				"$tagParamPatternLong" "tag-to-replace" \
				"$pullDirParamPatternLong" "pull-dir-to-replace" \
				"$pathParamPatternLong" "source-to-replace" \
				"$chopPathParamPatternLong" true \
				"$targetFileNamePatternLong" "target-to-replace" \
				"$tagFilterParamPatternLong" "tag-filter-to-replace" \
				"$autoTrustParamPatternLong" "$autoTrust" || return $?
		fi

		local -a trackingDirs=()

		# shellcheck disable=SC2329 # is invoked just by a function which is itself called by name
		function gt_update_rePullInternal_callback_logic() {
			local entryTag entryFile entryRelativePath localAbsolutePath entryTagFilter _entryHasPlaceholder entryExcludeFilesMatching entrySha512 onlyTrackingDir
			# shellcheck disable=SC2034   # is passed by name to parseFnArgs
			local -ra params=(entryTag entryFile entryRelativePath localAbsolutePath entryTagFilter _entryHasPlaceholder entryExcludeFilesMatching entrySha512 onlyTrackingDir)
			parseFnArgs params "$@"

			# we can return early if the entrySha512 is not equal to the directorySha and we only want to update
			# tracking directories or if the entrySha512 is equal to the directorySha and we only want to update
			# files which are not tracking directories
			if [[ $list != true ]] && {
				[[ $onlyTrackingDir == true && $entrySha512 != "$directorySha" ]] ||
					[[ $onlyTrackingDir == false && $entrySha512 == "$directorySha" ]]
			}; then
				return
			fi

			local entryTargetFileName
			entryTargetFileName=$(basename "$entryRelativePath")

			local tagToPull
			if [[ -n $tag ]]; then
				tagToPull="$tag"
				if ! grep -P -e "$entryTagFilter" >/dev/null <<<"$tagToPull"; then
					# if the given tag does not match the entryTagFilter for the specific file, then we ignore the entry
					((++skipped))
					return
				fi
			elif [[ "$previousTagFilter" == "$entryTagFilter" ]]; then
				# no need to determine latest tag again, if the entryTagFilter is the same as for the previous file
				tagToPull="$previousLatestTag"
			else
				reInitialiseGitDirIfDotGitNotPresent "$workingDirAbsolute" "$remote"
				tagToPull=$(latestRemoteTagIncludingChecks "$workingDirAbsolute" "$remote" "$entryTagFilter") || die "could not determine latest tag for remote %s with filter %s, see above" "$remote" "$entryTagFilter"
				previousLatestTag="$tagToPull"
				previousTagFilter="$entryTagFilter"
			fi

			if [[ $list == true ]]; then
				if [[ $entryTag != "$tagToPull" ]]; then
					updatablePerRemote+=("$entryTag" "$tagToPull" "$entryFile")
				fi
			else

				function gt_update_rePullInternal_pull() {
					local pullDir trackDir targetFileName excludeFilesMatching
					# shellcheck disable=SC2034   # is passed by name to parseFnArgs
					local -ra params=(pullDir trackDir targetFileName excludeFilesMatching)
					parseFnArgs params "$@"

					local startTimestampInMs elapsedInSeconds
					startTimestampInMs="$(timestampInMs)" || true
					gt_pull_parsed_args[2]=$tagToPull
					gt_pull_parsed_args[3]=$entryFile
					gt_pull_parsed_args[4]=$pullDir
					gt_pull_parsed_args[5]=$trackDir
					gt_pull_parsed_args[6]=$excludeFilesMatching
					gt_pull_parsed_args[8]=$targetFileName
					gt_pull_parsed_args[9]=$entryTagFilter

					if gt_pull_internal_without_arg_checks "$currentDir" "$startTimestampInMs" "${gt_pull_parsed_args[@]}"; then
						((++pulled))
					else
						gt_update_incrementError "$entryFile" "$remote"
					fi
				}

				local parentDir
				parentDir=$(dirname "$localAbsolutePath") || gt_update_incrementError "$entryFile" "$remote" || return

				if [[ $onlyTrackingDir == true && $entrySha512 == "$directorySha" ]]; then
					trackingDirs+=("$entryFile")
					gt_update_rePullInternal_pull "$parentDir" true "" "$entryExcludeFilesMatching"

				elif [[ $onlyTrackingDir == false && $entrySha512 != "$directorySha" ]]; then
					# during an gt update we don't have to update individual files which are within a tracked directory (or sub
					# directory of a tracked directory) because they will be updated already when we call
					# gt_update_rePullInternal_callback_logic with onlyTrackingDir=true
					if isASubPathOf "$entryFile" trackingDirs; then
						if [[ $entryTag == "$tagToPull" ]]; then
							logInfo "already pulled via tracking dir, skipping %s" "$entryFile"
						else
							logError "looks like %s no longer exists or was renamed in version %s" "$entryFile" "$tagToPull"
							gt_update_incrementError "$entryFile" "$remote"
						fi
					else
						gt_update_rePullInternal_pull "$parentDir" false "$entryTargetFileName" "$entryExcludeFilesMatching"
					fi
				fi
			fi
		}

		# shellcheck disable=SC2329 # gt_update_rePullInternal_callback is called by name
		function gt_update_rePullInternal_callback_trackingDirs() {
			gt_update_rePullInternal_callback_logic "$@" true
		}

		# shellcheck disable=SC2329 # gt_update_rePullInternal_callback is called by name
		function gt_update_rePullInternal_callback_files() {
			gt_update_rePullInternal_callback_logic "$@" false
		}

		readPulledTsv "$workingDirAbsolute" "$remote" gt_update_rePullInternal_callback_trackingDirs 5 6

		if [[ $list != true ]]; then
			readPulledTsv "$workingDirAbsolute" "$remote" gt_update_rePullInternal_callback_files 5 6
		fi

		if [[ $list == true ]]; then
			local -r updatablePerRemoteLength="${#updatablePerRemote[@]}"
			if ((updatablePerRemoteLength > 0)); then
				((updatable += updatablePerRemoteLength))

				logInfo "following the updates for remote \033[0;36m%s\033[0m:\nOld\tNew\tFile" "$remote"
				for ((i = 0; i < updatablePerRemoteLength; i += 3)); do
					local entryTag="${updatablePerRemote[i]}"
					local tagToPull="${updatablePerRemote[i + 1]}"
					local entryFile="${updatablePerRemote[i + 2]}"
					printf "%s\t%s\t%s\n" "$entryTag" "$tagToPull" "$entryFile"
				done
			else
				logInfo "no new version available for the files of remote \033[0;36m%s\033[0m" "$remote"
			fi
			printf "\n"
		fi
	}

	function gt_update_rePullRemote() {
		local -r remote=$1
		shift 1 || traceAndDie "could not shift by 1"

		exitIfRemoteDirDoesNotExist "$workingDir" "$remote"

		withCustomOutputInput 5 6 gt_update_rePullInternal "$remote"
	}

	function gt_update_allRemotes() {
		gt_remote_list_raw -w "$workingDirAbsolute" >&7
		local -i count=0
		local remote
		while read -u 8 -r remote; do
			gt_update_rePullRemote "$remote"
			((++count))
		done
		if ((count == 0)); then
			logInfo "Nothing updated as no remote is defined yet.\nUse the \033[0;35mgt remote add ...\033[0m command to specify one -- for more info: gt remote add --help"
		fi
	}

	if [[ -n $remote ]]; then
		gt_update_rePullRemote "$remote"
	else
		withCustomOutputInput 7 8 gt_update_allRemotes
	fi

	if [[ $list == true ]]; then
		if ((updatable == 0)); then
			logInfo "no updates available"
		else
			logInfo "%s updates available, see above." "$((updatable / 3))"
		fi
	else
		elapsedInSeconds="$(elapsedSecondsBasedOnTimestampInMs "$startTimestampInMs" || echo "<could not determine elapsed time>")"
		if ((errors == 0)); then
			logSuccess "%s files updated in %s seconds (%s skipped)" "$pulled" "$elapsedInSeconds" "$skipped"
		else
			logWarning "%s files updated in %s seconds (%s skipped), %s errors occurred, see above" "$pulled" "$elapsedInSeconds" "$skipped" "$errors"
			return 1
		fi
	fi

	gt_checkForSelfUpdate
}

${__SOURCED__:+return}
gt_update "$@"
