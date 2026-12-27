# shellcheck shell=bash
#
#    __                          __
#   / /____ ___ ____  ___  ___ _/ /       This script is provided to you by https://github.com/tegonal/gt
#  / __/ -_) _ `/ _ \/ _ \/ _ `/ /        Copyright 2022 Tegonal Genossenschaft <info@tegonal.com>
#  \__/\__/\_, /\___/_//_/\_,_/_/         It is licensed under European Union Public License v. 1.2
#         /___/                           Please report bugs and contribute back your improvements
#
###################################
Describe 'check-gt-placeholders specs /'
	Include src/qa/check-gt-placeholders.sh

	# written via $p so that this spec does not contain literals which the check itself would report
	p="gt-placeholder"

	setup() { testDir=$(mktemp -d); }
	cleanup() { rm -rf "$testDir"; }
	BeforeEach 'setup'
	AfterEach 'cleanup'

	findFiles() { find "$testDir" -type f "$@"; }
	givenFile() { printf '%s\n' "$@" >"$testDir/file.sh"; }

	Describe 'valid placeholders /'
		Parameters:value a a.b_c-1 A.9
		It "accepts identifier $1"
			givenFile "# $p-$1-start" "<!-- $p-$1-end -->"
			When run checkGtPlaceholders findFiles
			The status should be successful
			The output should include 'found 1 placeholders'
		End
	End

	Describe 'closing comments following the suffix /'
		Parameters:value '-->' ' -->' '*/' ' */' ' some text'
		It "accepts a suffix followed by '$1'"
			givenFile "<!-- $p-a-start$1" "<!-- $p-a-end$1"
			When run checkGtPlaceholders findFiles
			The status should be successful
			The output should include 'found 1 placeholders'
		End
	End

	Describe 'no placeholders /'
		Parameters:value gt-planetarium gt-planetarium-solar-system gt-planetarium-sky-events
		It "ignores $1"
			givenFile "# $1"
			When run checkGtPlaceholders findFiles
			The status should be successful
			The output should include 'found 0 placeholders'
		End
	End

	Describe 'invalid placeholders /'
		Parameters
			'typo in marker' placehodler 'a-start'
			'typo in start' placeholder 'a-strat'
			'typo in end' placeholder 'a-edn'
			'space in identifier' placeholder 'a b-start'
			'slash in identifier' placeholder 'a/b-end'
			'version after start' placeholder 'a-start-v2'
			'version after end' placeholder 'a-end-v2'
			'underscore after start' placeholder 'a-start_v2'
			'text after start' placeholder 'a-startv2'
			'ing after start' placeholder 'a-starting'
			'one dash after start' placeholder 'a-start-'
			'two dashes after start' placeholder 'a-start--'
			'dot after end' placeholder 'a-end.'
		End
		It "reports $1"
			givenFile "# gt-$2-$3"
			When run checkGtPlaceholders findFiles
			The status should be failure
			The stderr should include 'invalid gt placeholder'
		End
	End

	It 'names only the invalid placeholder, not the whole line'
		givenFile "    #$p-schedule-start2 some comment"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include "$p-schedule-start2"
		The stderr should not include 'some comment'
	End

	It 'does not execute code contained in an identifier'
		givenFile "# $p-x\$(touch $testDir/pwned)-start" "# $p-x\$(touch $testDir/pwned)-end"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'invalid gt placeholder'
		The path "$testDir/pwned" should not be exist
	End

	It 'fails if more than one placeholder per line'
		givenFile "# $p-a-start $p-a-end"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'more than one gt placeholder'
	End

	It 'fails if -end before -start'
		givenFile "# $p-a-end" "# $p-a-start"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'comes before -start'
	End

	It 'fails on a missing -end'
		givenFile "# $p-a-start"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'found 1 ...-start and 0 ...-end'
	End

	It 'fails on a missing -start'
		givenFile "# $p-a-end"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'found 0 ...-start and 1 ...-end'
	End

	It 'fails on nested placeholders'
		givenFile "# $p-a-start" "# $p-b-start" "# $p-b-end" "# $p-a-end"
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'must not overlap or be nested'
	End

	It 'fails if no files were analysed'
		When run checkGtPlaceholders findFiles
		The status should be failure
		The stderr should include 'no files were analysed'
	End
End
