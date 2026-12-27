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
#  internal utility functions for dealing with the pulled file
#  no backward compatibility guarantees or whatsoever
#
###################################
set -euo pipefail
shopt -s inherit_errexit || { echo >&2 "please update to bash 5, see errors above" && exit 1; }
unset CDPATH
export GT_VERSION='v4.1.0-SNAPSHOT'

if ! [[ -v dir_of_gt ]]; then
	dir_of_gt="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null && pwd 2>/dev/null)"
	readonly dir_of_gt
	source "$dir_of_gt/dirsSrc.source.sh"
fi
sourceOnce "$dir_of_gt/utils.sh"
sourceOnce "$dir_of_tegonal_scripts/utility/checks.sh"
sourceOnce "$dir_of_tegonal_scripts/utility/parse-fn-args.sh"
sourceOnce "$dir_of_tegonal_scripts/utility/string-utils.sh"

function pulledTsvEntry() {
	local tag file relativeTarget tagFilter hasPlaceholder excludeFilesMatching sha512
	# shellcheck disable=SC2034   # is passed by name to parseFnArgs
	local -ra params=(tag file relativeTarget tagFilter hasPlaceholder excludeFilesMatching sha512)
	parseFnArgs params "$@"
	printf "%s\t" "$tag" "$file" "$relativeTarget" "$tagFilter" "$hasPlaceholder" "$excludeFilesMatching"
	printf "%s\n" "$sha512"
}

function migratePulledTsvFormat() {
	source "$dir_of_gt/common-constants.source.sh" || traceAndDie "could not source common-constants.source.sh"
	local -r workingDirAbsolute=$1
	local -r pulledTsv=$2
	local -r fromVersion=$3
	local -r toVersion=$4
	shift 4 || traceAndDie "could not shift by 4"

	function logMigrationAvailable() {
		logInfo "Format migration available, going to rewrite %s automatically from \033[0;36m%s\033[0m to version \033[0;36m%s\033[0m" "$pulledTsv" "$fromVersion" "$toVersion"
	}
	function writeVersionPragma() {
		local -r version=$1
		shift 1 || die "could not shift by 1"
		local -r pragma="${pulledTsvLatestVersionPragmaWithoutVersion}$version"
		echo "$pragma" >>"$pulledTsv.new" || die "was not able to add version pragma \`%s\` to \033[0;36m%s\033[0m -- please do it manually" "$pragma" "$pulledTsv"
	}
	function switchNewPulledTsv() {
		mv "$pulledTsv.new" "$pulledTsv" || die "was not able to override \033[0;36m%s\033[0m with the new content from %s" "$pulledTsv" "$pulledTsv.new"
	}

	local -r migrationFileDescriptorOut=20
	local -r migrationFileDescriptorIn=21

	if [[ $fromVersion == "unspecified" ]]; then
		# pulled.tsv without version pragma, convert to 1.0.0
		logMigrationAvailable
		writeVersionPragma "1.0.0"
		cat "$pulledTsv" >>"$pulledTsv.new" || die "was not able to append the current %s to \033[0;36m%s\033[0m" "$pulledTsv" "$pulledTsv.new"
		switchNewPulledTsv
		migratePulledTsvFormat "$workingDirAbsolute" "$pulledTsv" "1.0.0" "$toVersion"
	elif [[ $fromVersion == "1.0.0" ]]; then
		logMigrationAvailable
		writeVersionPragma "1.1.0"
		echo $'tag\tfile\trelativeTarget\ttagFilter\tsha512' >>"$pulledTsv.new"

		# shellcheck disable=SC2329		# is called by name
		function migrate_pulledTsv_1_0_0_to_1_1_0() {
			# start from line 3, i.e. skip the version pragma + header in pulled.tsv
			eval "tail -n +3 \"$pulledTsv\" >&$migrationFileDescriptorOut" || die "could not tail %s" "$pulledTsv"
			while read -u "$migrationFileDescriptorIn" -r entry; do
				local entryTag entryFile entryRelativePath entrySha
				IFS=$'\t' read -r entryTag entryFile entryRelativePath entrySha <<<"$entry" || die "could not set variables for entry:\n%s" "$entry"
				(
					printf "%s\t" "$entryTag" "$entryFile" "$entryRelativePath" ".*"
					printf "%s\n" "$sha512"
				) >>"$pulledTsv.new"
			done
		}
		withCustomOutputInput "$migrationFileDescriptorOut" "$migrationFileDescriptorIn" migrate_pulledTsv_1_0_0_to_1_1_0 "$remote"
		switchNewPulledTsv
		migratePulledTsvFormat "$workingDirAbsolute" "$pulledTsv" "1.1.0" "$toVersion"
	elif [[ $fromVersion == "1.1.0" ]]; then
		logMigrationAvailable
		writeVersionPragma "1.2.0"
		echo $'tag\tfile\trelativeTarget\ttagFilter\thasPlaceholder\tsha512' >>"$pulledTsv.new"

		# shellcheck disable=SC2329		# is called by name
		function migrate_pulledTsv_1_1_0_to_1_2_0() {
			# start from line 3, i.e. skip the version pragma + header in pulled.tsv
			eval "tail -n +3 \"$pulledTsv\" >&$migrationFileDescriptorOut" || die "could not tail %s" "$pulledTsv"
			while read -u "$migrationFileDescriptorIn" -r entry; do
				local entryTag entryFile entryRelativePath tagFiler entrySha
				IFS=$'\t' read -r entryTag entryFile entryRelativePath tagFiler entrySha <<<"$entry" || die "could not set variables for entry:\n%s" "$entry"
				local hasPlaceholder
				hasPlaceholder=$(hasGtPlaceholder "$workingDirAbsolute/$entryRelativePath")
				(
					printf "%s\t" "$entryTag" "$entryFile" "$entryRelativePath" "$tagFiler" "$hasPlaceholder"
					printf "%s\n" "$entrySha"
				) >>"$pulledTsv.new"
			done
		}
		withCustomOutputInput "$migrationFileDescriptorOut" "$migrationFileDescriptorIn" migrate_pulledTsv_1_1_0_to_1_2_0 "$remote"
		switchNewPulledTsv
		migratePulledTsvFormat "$workingDirAbsolute" "$pulledTsv" "1.2.0" "$toVersion"
	elif [[ $fromVersion == "1.2.0" ]]; then
		logMigrationAvailable
		# We only update the version pragma. There is no structural change but v1.3.0 signifies that the gt version
		# supports tracking directories.
		writeVersionPragma "1.3.0"
		tail -n +2 "$pulledTsv" >>"$pulledTsv.new" || die "could not tail %s" "$pulledTsv"
		switchNewPulledTsv
		migratePulledTsvFormat "$workingDirAbsolute" "$pulledTsv" "1.3.0" "$toVersion"
	elif [[ $fromVersion == "1.3.0" ]]; then
		# add excludeFilesMatching
		logMigrationAvailable
		writeVersionPragma "1.4.0"
		echo $'tag\tfile\trelativeTarget\ttagFilter\thasPlaceholder\texcludeFilesMatching\tsha512' >>"$pulledTsv.new"

		# shellcheck disable=SC2329		# is called by name
		function migrate_pulledTsv_1_3_0_to_1_4_0() {
			# start from line 3, i.e. skip the version pragma + header in pulled.tsv
			eval "tail -n +3 \"$pulledTsv\" >&$migrationFileDescriptorOut" || die "could not tail %s" "$pulledTsv"
			while read -u "$migrationFileDescriptorIn" -r entry; do
				local entryTag entryFile entryRelativePath tagFiler hasPlaceholder entrySha
				IFS=$'\t' read -r entryTag entryFile entryRelativePath tagFiler hasPlaceholder entrySha <<<"$entry" || die "could not set variables for entry:\n%s" "$entry"
				(
					printf "%s\t" "$entryTag" "$entryFile" "$entryRelativePath" "$tagFiler" "$hasPlaceholder" "^$"
					printf "%s\n" "$entrySha"
				) >>"$pulledTsv.new"
			done
		}
		withCustomOutputInput "$migrationFileDescriptorOut" "$migrationFileDescriptorIn" migrate_pulledTsv_1_3_0_to_1_4_0 "$remote"
		switchNewPulledTsv
	else
		die "no automatic migration available from \033[0;36m%s\033[0m to version \033[0;36m%s\033[0m\nIn case you updated gt, then check the release notes for migration hints:\n%s" "$fromVersion" "$toVersion" "https://github.com/tegonal/gt/releases/tag/$GT_VERSION"
	fi
}

function exitIfHeaderOfPulledTsvIsWrong() {
	local -r workingDirAbsolute=$1
	local -r pulledTsv=$2
	shift 2 || traceAndDie "could not shift by 2"

	source "$dir_of_gt/common-constants.source.sh" || traceAndDie "could not source common-constants.source.sh"

	local currentVersionPragma currentHeader
	currentVersionPragma="$(head -n 1 "$pulledTsv")" || die "could not read the current pulled.tsv at %s" "$pulledTsv"
	if [[ $currentVersionPragma != "$pulledTsvLatestVersionPragma" ]]; then
		local -r versionRegex="#@ Version: ([0-9]\.[0-9]\.[0-9])"
		local currentVersion
		if [[ "$currentVersionPragma" =~ $versionRegex ]]; then
			currentVersion="${BASH_REMATCH[1]}"
		else
			currentVersion="unspecified"
		fi
		logInfo "Format of \033[0;36m%s\033[0m changed\nLatest format version is: %s\nCurrent format version is: %s" "$pulledTsv" "$pulledTsvLatestVersion" "$currentVersion"
		migratePulledTsvFormat "$workingDirAbsolute" "$pulledTsv" "$currentVersion" "$pulledTsvLatestVersion"
	fi

	currentHeader="$(head -n 2 "$pulledTsv" | tail -n 1)" || die "could not read the current pulled.tsv at %s" "$pulledTsv"
	if [[ $currentHeader != "$pulledTsvHeader" ]]; then
		logError "looks like the format of \033[0;36m%s\033[0m changed:" "$pulledTsv"
		cat -A >&2 <<<"Expected Header (after Version pragma): $pulledTsvHeader"
		cat -A >&2 <<<"Current  Header (after Version pragma): $currentHeader"
		echo >&2 ""
		echo >&2 "In case you updated gt, then check the release notes for migration hints:"
		echo >&2 "https://github.com/tegonal/gt/releases/tag/$GT_VERSION"
		exit 100
	fi
}

function setEntryVariables() {
	local -ra variableNames=(entryTag entryFile entryRelativePath entryTagFilter entryHasPlaceholder entryExcludeFilesMatching entrySha)
	exitIfVariablesNotDeclared "${variableNames[@]}"

	# shellcheck disable=SC2034
	IFS=$'\t' read -r "${variableNames[@]}" <<<"$1" || die "could not setEntryVariables for entry:\n%s" "$1"
}

function grepPulledEntryByFile() {
	local -r pulledTsv=$1
	local -r file=$2
	shift 2 || traceAndDie "could not shift by 2"
	local escapedFile
	escapedFile="$(escapeRegex "$file")"
	grep -P "^[^\t]+\t$escapedFile\t" "$@" -- "$pulledTsv"
}

function replacePulledEntry() {
	local pulledTsv file entry
	# shellcheck disable=SC2034   # is passed by name to parseFnArgs
	local -ra params=(pulledTsv file entry)
	parseFnArgs params "$@"
	grepPulledEntryByFile "$pulledTsv" "$file" -v >"$pulledTsv.new" || die "could not find entry for file \033[0;36m%s\033[0m, thus cannot replace" "$file"
	mv "$pulledTsv.new" "$pulledTsv" || die "was not able to override %s with the new content (which does not contain the entry for file \033[0;36m%s\033[0m)" "$pulledTsv" "$file"
	echo "$entry" >>"$pulledTsv" || die "was not able to append the entry for file \033[0;36m%s\033[0m to %s" "$file" "$pulledTsv"
}

function readPulledTsv() {
	local workingDirAbsolute remote readPulledTsv_callback fileDescriptorOut fileDescriptorIn
	# shellcheck disable=SC2034   # is passed by name to parseFnArgs
	local -ra params=(workingDirAbsolute remote readPulledTsv_callback fileDescriptorOut fileDescriptorIn)
	parseFnArgs params "$@"

	exitIfArgIsNotFunction "$readPulledTsv_callback" 3

	local pulledTsv
	source "$dir_of_gt/paths.source.sh" || traceAndDie "could not source paths.source.sh"
	if ! [[ -f $pulledTsv ]]; then
		logWarning "Looks like remote \033[0;36m%s\033[0m is broken or no file has been fetched so far, there is no pulled.tsv, skipping it" "$remote"
		return 0
	else
		exitIfHeaderOfPulledTsvIsWrong "$workingDirAbsolute" "$pulledTsv"
	fi

	# start from line 3, i.e. skip the version pragma + header in pulled.tsv
	eval "tail -n +3 \"$pulledTsv\" >&$fileDescriptorOut" || traceAndDie "could not tail %s" "$pulledTsv"
	while read -u "$fileDescriptorIn" -r entry; do
		local entryTag entryFile entryRelativePath entryTagFilter entryHasPlaceholder entryExcludeFilesMatching entrySha
		setEntryVariables "$entry"
		local localAbsolutePath
		localAbsolutePath=$(readlink -m "$workingDirAbsolute/$entryRelativePath") || returnDying "could not determine local absolute path of \033[0;36m%s\033[0m of remote %s" "$entryFile" "$remote" || return $?
		"$readPulledTsv_callback" "$entryTag" "$entryFile" "$entryRelativePath" "$localAbsolutePath" "$entryTagFilter" "$entryHasPlaceholder" "$entryExcludeFilesMatching" "$entrySha" || return $?
	done
}

function hasGtPlaceholder() {
	local -r file=$1
	shift 1 || traceAndDie "could not shift by 1"
	grep -q "gt-placeholder" -- "$file" && echo "true" || echo "false"
}

function replaceGtPlaceholdersDuringUpdate() {
	local remote repo repoPath currentFile updatedFile entryTag tagToPull
	# shellcheck disable=SC2034   # is passed by name to parseFnArgs
	local -ra params=(remote repo repoPath currentFile updatedFile entryTag tagToPull)
	parseFnArgs params "$@"

	if [[ ! -f "$repo/$repoPath" ]]; then
		die "the given repo path %s does not exist" "$repo/$repoPath"
	fi
	if [[ ! -f "$currentFile" ]]; then
		die "the given current file %s does not exist" "$currentFile"
	fi
	if [[ ! -f "$updatedFile" ]]; then
		die "the given updated file %s does not exist" "$updatedFile"
	fi

	# same rules as in check-gt-placeholders.sh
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

	function extractPlaceholders() {
		local -n extractPlaceholders_placeholders=$1
		local -r fileName=$2

		local line id type openId="" block=""
		local -i lineNumber=0
		while IFS= read -r line || [[ -n $line ]]; do
			((++lineNumber))
			type=""
			if [[ $line =~ $startRegex ]]; then
				type=start
				id="${BASH_REMATCH[1]}"
			elif [[ $line =~ $endRegex ]]; then
				type=end
				id="${BASH_REMATCH[1]}"
			elif [[ $line =~ $suffixedRegex || $line =~ $resemblingRegex ]]; then
				logWarning "ignoring what looks like an invalid gt placeholder in %s:%s: %s" "$fileName" "$lineNumber" "$line"
			fi

			if [[ $type == start && $line =~ $endRegex ]]; then
				returnDying "-start and -end of a gt placeholder on the same line in %s:%s" "$fileName" "$lineNumber" || return $?
			fi

			if [[ $type == start ]]; then
				[[ -z $openId ]] || returnDying "%s-%s starts inside %s-%s in %s:%s" "$marker" "$id" "$marker" "$openId" "$fileName" "$lineNumber" || return $?
				[[ ! -v extractPlaceholders_placeholders["$id"] ]] || returnDying "%s-%s is defined twice in %s:%s" "$marker" "$id" "$fileName" "$lineNumber" || return $?
				openId="$id"
				block=""
			elif [[ $type == end && $id != "$openId" ]]; then
				logWarning "ignoring %s-%s-end without a matching -start in %s:%s" "$marker" "$id" "$fileName" "$lineNumber"
				type=""
			fi

			if [[ -n $openId ]]; then
				block+="$line"$'\n'
			fi
			if [[ $type == end ]]; then
				# shellcheck disable=SC2034	# is used outside
				extractPlaceholders_placeholders["$openId"]="$block"
				openId=""
			fi
		done

		[[ -z $openId ]] || returnDying "%s-%s has no -end in %s" "$marker" "$openId" "$fileName" || return $?
	}

	declare -A originalPlaceholders=()
	if [[ $entryTag != "$tagToPull" ]]; then
		gitFetchTagFromRemote "$remote" "$repo" "$entryTag"
		local originalFile
		originalFile=$(git -C "$repo" --no-pager show "tags/$entryTag:$repoPath")
		extractPlaceholders originalPlaceholders "tags/$entryTag:$repoPath" <<<"$originalFile"
	fi

	declare -A placeholders=()
	# shellcheck disable=SC2094	# we only read from the file don't write
	extractPlaceholders placeholders "$currentFile" <"$currentFile"

	# validate the updated file as well before we write anything
	# shellcheck disable=SC2034	# only used for validation
	declare -A updatedPlaceholders=()
	# shellcheck disable=SC2094	# we only read from the file don't write
	extractPlaceholders updatedPlaceholders "$updatedFile" <"$updatedFile"

	# We know, in theory we could overwrite an existing file this way but we doubt it will happen. Also, the file name
	# could be too long. Let's see how fast Murphy gets us.
	local -r updateFileTmp="$updatedFile.gt_tmp_file"
	: >"$updateFileTmp"

	local line inner key
	while IFS= read -r line || [[ -n $line ]]; do
		if [[ $line =~ $startRegex ]]; then
			key="${BASH_REMATCH[1]}"

			# placeholder can only be modified if it existed before and then we check if there is a difference to the original
			# We check if the content was changed by the user because the remote might have changed the placeholder as well
			# If it was not changed by the user, then we want to update the placeholder to what the remote defined
			# Note, the key is not defined in originalPlaceholders if the entryTag == tagToPull for performance reasons
			# because then it is clear that the remote did not update
			if [[ -v placeholders["$key"] ]] && [[ ! -v originalPlaceholders["$key"] || "${placeholders["$key"]}" != "${originalPlaceholders["$key"]}" ]]; then
				printf "%s" "${placeholders["$key"]}" >>"$updateFileTmp"
				while IFS= read -r inner || [[ -n $inner ]]; do
					[[ $inner =~ $endRegex && ${BASH_REMATCH[1]} == "$key" ]] && break
				done
			else
				printf '%s\n' "$line" >>"$updateFileTmp"
				while IFS= read -r inner || [[ -n $inner ]]; do
					printf '%s\n' "$inner" >>"$updateFileTmp"
					[[ $inner =~ $endRegex && ${BASH_REMATCH[1]} == "$key" ]] && break
				done
			fi
			unset "placeholders[$key]"
		else
			printf '%s\n' "$line" >>"$updateFileTmp"
		fi
	done <"$updatedFile"

	chmod --reference="$updatedFile" "$updateFileTmp"
	chown --reference="$updatedFile" "$updateFileTmp"
	mv "$updateFileTmp" "$updatedFile"

	if ((${#placeholders[@]} > 0)); then
		logWarning "looks like the following placeholders no longer exists in the file %s" "$updatedFile"
		for key in "${!placeholders[@]}"; do
			echo "$marker-$key"
		done
	fi
}

function isASubPathOf() {
	local -r isASubPathOf_path=${1%/}
	local -rn isASubPathOf_arrDirectories=$2
	local isASubPathOf_item
	for isASubPathOf_item in "${isASubPathOf_arrDirectories[@]}"; do
		isASubPathOf_item=${isASubPathOf_item%/}
		[[ $isASubPathOf_path == "$isASubPathOf_item"/* ]] && return 0
	done
	return 1
}
