<!-- for main -->

[![Download](https://img.shields.io/badge/Download-v3.3.0-%23007ec6)](https://github.com/tegonal/gt/releases/tag/v3.3.0)
[![EUPL](https://img.shields.io/badge/%E2%9A%96-EUPL%201.2-%230b45a6)](https://joinup.ec.europa.eu/collection/eupl/eupl-text-11-12 "License")
[![Quality Assurance](https://github.com/tegonal/gt/actions/workflows/quality-assurance.yml/badge.svg?event=push&branch=main)](https://github.com/tegonal/gt/actions/workflows/quality-assurance.yml?query=branch%3Amain)
[![Newcomers Welcome](https://img.shields.io/badge/%F0%9F%91%8B-Newcomers%20Welcome-blueviolet)](https://github.com/tegonal/gt/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22 "Ask in discussions for help")

<!-- for main end -->
<!-- for release -->
<!--
[![Download](https://img.shields.io/badge/Download-v3.3.0-%23007ec6)](https://github.com/tegonal/gt/releases/tag/v3.3.0)
[![EUPL](https://img.shields.io/badge/%E2%9A%96-EUPL%201.2-%230b45a6)](https://joinup.ec.europa.eu/collection/eupl/eupl-text-11-12 "License")
[![Newcomers Welcome](https://img.shields.io/badge/%F0%9F%91%8B-Newcomers%20Welcome-blueviolet)](https://github.com/tegonal/gt/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22 "Ask in discussions for help")
-->
<!-- for release end -->

# gt

g(it)t(ools) is a bash based script which pulls a file or a directory stored in a git repository.
It includes automatic verification via GPG.  
It enables that files (e.g. scripts, config files etc.) can be maintained at a single place and pulled into multiple
projects (at different places per file if desired).
In this sense, gt is a bit like a package manager which is based on git repositories but without dependency resolution
and such.

<details>
<summary>The initial idea behind this project:</summary>

You have scripts you use in multiple projects and would like to have a single place where you maintain them.
Maybe you even made them public so that others can use them as well (as we have done
with [Tegonal scripts](https://github.com/tegonal/scripts)).
This tool provides an easy way to pull them into your project.

Likewise, you can use gt to pull other kind of scripts (not only bash scripts, e.g. gradle scripts), config files,
templates etc. which you use in multiple projects but want to maintain at a single place.

</details>

---
❗ You are taking a *sneak peek* at the next version. It could be that some features you find on this page are not
released yet. Please have a look at the README of the corresponding release/git tag.
Latest version: [README of v3.3.0](https://github.com/tegonal/gt/tree/v3.3.0/README.md).

---

**Table of Contents**

- [Installation](#installation)
    - [install.sh](#using-installsh)
    - [manually](#manually)
    - [additional installation steps](#additional-installation-steps)
- [Usage](#usage)
    - [remote](#remote)
        - [add](#add)
        - [remove](#remove)
        - [list](#list)
    - [pull](#pull)
        - [Pull Hook](#pull-hook)
        - [Placeholders](#placeholders)
    - [re-pull](#re-pull)
    - [reset](#reset)
    - [update](#update)
        - [GitHub Workflow](#github-workflow)
        - [Gitlab Job](#gitlab-job) <!-- if you change this anchor then update src/gitlab/install-gt.sh -->
    - [self-update](#self-update)
- [FAQ](#faq)
- [Contributors and contribute](#contributors-and-contribute)
- [License](#license)

# Installation

## using install.sh

`install.sh` downloads the latest or a specific tag of gt and verifies gt's files against
the current GPG key (the one in the main branch) and also checks that the key used to sign the files is not revoked.

We suggest you verify install.sh against the public key of this repository and
the public key of this repository against
[Tegonal's public key for github](https://tegonal.com/gpg/github.asc).

The following commands will do this but require you to first import our gpg key.
If you haven't done this already, then execute:

```
wget -O- https://tegonal.com/gpg/github.asc | gpg --import -
```

Now you are ready to execute the following commands which download and verify the public key as well as the `install.sh`
and of course execute the `install.sh` as such.


<!--suppress HtmlUnknownTag -->
<install>
<!-- auto-generated, do not modify here but in install.sh.doc -->

```bash
#!/usr/bin/env bash
currentDir=$(pwd) &&
	tmpDir=$(mktemp -d -t gt-download-install-XXXXXXXXXX) && cd "$tmpDir" &&
	wget "https://raw.githubusercontent.com/tegonal/gt/main/.gt/signing-key.public.asc" &&
	wget "https://raw.githubusercontent.com/tegonal/gt/main/.gt/signing-key.public.asc.sig" &&
	gpg --verify ./signing-key.public.asc.sig ./signing-key.public.asc &&
	echo "public key trusted" &&
	mkdir ./gpg &&
	gpg --homedir ./gpg --import ./signing-key.public.asc &&
	wget "https://raw.githubusercontent.com/tegonal/gt/v3.3.0/install.sh" &&
	wget "https://raw.githubusercontent.com/tegonal/gt/v3.3.0/install.sh.sig" &&
	gpg --homedir ./gpg --verify ./install.sh.sig ./install.sh &&
	chmod +x ./install.sh &&
	echo "verification successful" ||
	{
		printf >&2 "\033[0;31mERROR\033[0m: verification failed, don't continue !!\n"
		exit 1
	} && ./install.sh && result=true ||
	{
		echo >&2 "installation failed"
		exit 1
	} && false || cd "$currentDir" && rm -r "$tmpDir" && "${result:-false}"
```

</install>

<details>
<summary>click here for an explanation of the commands</summary>

1. `mktemp ...`  
   create a temp directory so that we don't run into troubles overwriting files in your current dir
2. `wget .../signing-key.public.asc`  
   download the public key of this repo, which can be used to verify the integrity of released files.
3. `wget .../signing-key.public.asc.sig`    
   download the signature file of signing-key.public.asc
4. `gpg --verify ...`  
   verify the public key against your gpg store
5. `gpg --homedir ./gpg --import`  
   create a local gpg store and import the public key of this repository
6. `wget .../install.sh`  
   download the install.sh
7. `wget .../install.sh.sig`  
   download the signature file of install.sh
8. `gpg --homedir ./gpg --verify...`  
   verify the install.sh you downloaded is (still) valid against the public key of this repo
9. `chmod +x ./install.sh`  
   make install.sh executable
10. `echo "..."`  
    output the result of the verification
11. `./install.sh`
    execute the installation as such
12. `false || cd "$currentDir" && rm -r "$tmpDir ...`
    cleanup step: go back to where you have been before and delete the tmpDir

</details>

Per default, `install.sh` downloads the latest tag and installs it into `$HOME/.local/lib/gt`
and sets up a symbolic link at `$HOME/.local/bin/gt`.

You can tweak this behaviour as shown as follows (replace the `./install.sh ...` command above):

```bash
# Download the latest tag, configure default installation directory and symbolic link
install.sh

# Download a specific tag, default installation directory and symbolic link
install.sh -t v0.3.0

# Download latest tag but custom installation directory, without the creation of a symbolic link
install.sh -d /opt/gt

# Download latest tag but custom installation directory and symlink
install.sh -d /opt/gt -ln /usr/local/bin
```

Last but not least, see [additional installation steps](#additional-installation-steps)

## manually

1. [![Download](https://img.shields.io/badge/Download-v3.3.0-%23007ec6)](https://github.com/tegonal/gt/releases/tag/v3.3.0)
2. extract the zip/tar.gz
3. open a terminal at the corresponding folder and verify the public key of this repo
   against [Tegonal's public key](https://tegonal.com/gpg/github.asc):
   ```bash
   wget -O- https://tegonal.com/gpg/github.asc | gpg --import -
   gpg --verify ./signing-key.public.asc.sig ./signing-key.public.asc
   ```
4. then verify the files in ./src against the public key of this repository
   ```bash
   mkdir ./gpg
   gpg --homedir ./gpg --import ./signing-key.public.asc 
   find ./src -name "*.sig" -print0 | while read -r -d $'\0' sig; do gpg --homedir ./gpg --verify "$sig"; done && \
     echo "verification successful" || echo "verification failed, don't continue"
   rm -r ./gpg
   ```
   Note, `gpg --verify` does not fail if the key which created the signature was revoked in the meantime (it only
   verifies the signature). Take a look at the output (the [`install.sh`](#using-installsh) checks this
   automatically)
5. copy the src directory to a place where you want to store gt:
    1. For instance, if you only want it for the current user, then place it into $HOME/.local/lib/gt
    2. if it shall be available for all users, then place it e.g. in /opt/gt or
    3. into your project directory in case you want that other contributors can use it as well without an own
       installation
6. optional: create a symlink:
    1. only for the current user `ln -s "$HOME/.local/lib/gt/src/gt.sh" "$HOME/.local/bin/gt"`
    2. globally `ln -s "$HOME/.local/lib/gt/src/gt.sh" "/usr/local/bin/gt"`
    3. in project: `ln -s ./lib/gt/src/get.sh ./gt`
7. See [additional installation steps](#additional-installation-steps)

## additional installation steps

### .gitignore

Once you add your first remote via `gt remote add -r <remote_name> -u <url>` gt will ask you if it shall add the
following to your `.gitignore` file (if there is one in the directory where you executed `gt`).
Depending on your setup `gt` might not find it or you maybe want to add it in a different place:

```gitignore
.gt/**/repo
.gt/**/gpg
```

Whether you commit the fetched files or not (i.e. put them on the ignore list as well) is up to you.
For instance, if you don't want to commit them and you put everything into `lib/...` (default location) then you
would add the following to your `.gitignore` in addition

```gitignore
lib/**
```

Users cloning your project or pulling the latest changes would then execute:

```bash
gt re-pull
```

to fetch all ignored files.

Feel free to not ignore any files (i.e. commit all), to ignore only certain files but not all or to ignore all pulled
files.

### completions for zsh

if gt detects zsh during the installation and is able to find the vendor-completions directory, then it tries to add
the completion file into this directory (you need to enter the sudo password, so you should notice it). If for whatever
reason gt was not able to detect zsh or copy it you can of course copy it manually. Head over to the installation
directory of gt (default `$HOME/.local/lib/gt`) and copy the file `src/install/zsh/_gt` into a directory which is
in your `$fpath`.

# Usage

First of all, you can always run `gt --help`, to see the available commands:

<gt-help>
<!-- auto-generated, do not modify here but in src/gt.sh -->

```text
Commands:
pull          pull files from a previously defined remote
re-pull       re-pull files defined in pulled.tsv of a specific or all remotes
remote        manage remotes
reset         reset one or all remotes (re-establish gpg and re-pull files)
update        update pulled files to latest or particular version
self-update   update gt to the latest version

--help     prints this help
--version  prints the version of this script

INFO: Version of gt.sh is:
v3.4.0-SNAPSHOT
```

</gt-help>

In order to pull files from a remote, you need to:

1. [`gt remote add` a remote](#add)
2. [`gt pull` the desired file/directory](#pull)

The following sections will outline all available commands. For a quick-start you can follow the links above
and come back for more advanced scenarios afterwards.

## remote

Use this command to manage remotes.
Following the output of running `gt remote --help`:

<gt-remote-help>
<!-- auto-generated, do not modify here but in src/gt-remote.sh -->

```text
Commands:
add      add a remote
remove   remove a remote
list     list all remotes

--help     prints this help
--version  prints the version of this script

INFO: Version of gt-remote.sh is:
v3.4.0-SNAPSHOT
```

</gt-remote-help>

Some examples (see documentation of each sub command in subsection for more details):

<gt-remote>
<!-- auto-generated, do not modify here but in src/gt-remote.sh.doc -->

```bash
#!/usr/bin/env bash

# adds the remote tegonal-scripts with url https://github.com/tegonal/scripts
gt remote add -r tegonal-scripts -u https://github.com/tegonal/scripts

# lists all existing remotes
gt remote list

# removes the remote tegonal-scripts again
gt remote remove -r tegonal-scripts
```

</gt-remote>

## add

Following the output of running `gt remote add --help`:

<gt-remote-add-help>
<!-- auto-generated, do not modify here but in src/gt-remote.sh -->

```text
Parameters:
-r|--remote              name identifying this remote
-u|--url                 url of the remote repository
-d|--directory           (optional) directory into which files are pulled -- default: lib/<remote>
--tag-filter             (optional) define a regexp pattern (as supported by grep -P) to filter available tags when determining the latest tag
--unsecure               (optional) if set to true, the remote does not need to have GPG key(s) defined at .gt/*.asc -- default: false
-w|--working-directory   (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# adds the remote tegonal-scripts with url https://github.com/tegonal/scripts
# uses the default location lib/tegonal-scripts for the files which will be pulled from this remote
gt remote add -r tegonal-scripts -u https://github.com/tegonal/scripts

# uses a custom pull directory, files of the remote tegonal-scripts will now
# be placed into scripts/lib/tegonal-scripts instead of default location lib/tegonal-scripts
gt remote add -r tegonal-scripts -u https://github.com/tegonal/scripts -d scripts/lib/tegonal-scripts

# defines a tag-filter which is used when determining the latest version (in `gt pull` and in `gt update`)
# this filter would for instance not match a version 2.0.0-RC1 and hence `gt update` would ignore it.
gt remote add -r tegonal-scripts --tag-filter "^v[0-9]+\.[0-9]+\.[0-9]+$"

# Does not complain if the remote does not provide a GPG key for verification (but still tries to fetch one)
gt remote add -r tegonal-scripts -u https://github.com/tegonal/scripts --unsecure true

# uses a custom working directory
gt remote add -r tegonal-scripts -u https://github.com/tegonal/scripts -w .github/.gt

INFO: Version of gt-remote.sh is:
v3.4.0-SNAPSHOT
```

</gt-remote-add-help>

### remove

Following the output of running `gt remote remove --help`:

<gt-remote-remove-help>
<!-- auto-generated, do not modify here but in src/gt-remote.sh -->

```text
Parameters:
-r|--remote              define the name of the remote which shall be removed
--delete-pulled-files    (optional) if set to true, then all files defined in the remote's pulled.tsv are deleted as well -- default: false
-w|--working-directory   (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# removes the remote tegonal-scripts (but keeps already pulled files)
gt remote remove -r tegonal-scripts

# removes the remote tegonal-scripts and all pulled files
gt remote remove -r tegonal-scripts --delete-pulled-files true

# uses a custom working directory
gt remote remove -r tegonal-scripts -w .github/.gt

INFO: Version of gt-remote.sh is:
v3.4.0-SNAPSHOT
```

</gt-remote-remove-help>

### list

Following the output of running `gt remote list --help`:

<gt-remote-list-help>
<!-- auto-generated, do not modify here but in src/gt-remote.sh -->

```text
Parameters:
-w|--working-directory   (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# lists all defined remotes in .gt
gt remote list

# uses a custom working directory
gt remote list -w .github/.gt

INFO: Version of gt-remote.sh is:
v3.4.0-SNAPSHOT
```

</gt-remote-list-help>

## pull

Use this command to pull files from a previously defined remote (see [remote -> add](#add)).

Following the output of running `gt pull --help`:

<gt-pull-help>
<!-- auto-generated, do not modify here but in src/gt-pull.sh -->

```text
Parameters:
-r|--remote                  name of the remote repository
-p|--path                    path in remote repository which shall be pulled (file or directory)
-t|--tag                     (optional) git tag used to pull the file/directory -- default: determines the latest tag in the remote repository which matches the given tag-filter
-d|--directory               (optional) directory into which files are pulled -- default: pull directory of this remote (defined during "remote add" and stored in .gt/<remote>/pull.args)
--track-dir                  (optional) if set to true, then --path needs to be a directory. A subsequent gt update will then pull not only the files pulled during gt update but also new files. A gt re-pull on the other hand will only pull the files specified in pulled.tsv and not new files -- default: false
--exclude-files-matching     (optional) can only be used if a directory is pulled and defines which files shall be excluded via the given regex (as supported by grep -P) -- default: ^$
--chop-path                  (optional) if set to true, then files are put into the pull directory without the path specified. For files this means they are put directly into the pull directory
--target-file-name           (optional) if you want to use a different file name than the one specified in the remote -- default: name as specified in the remote
--tag-filter                 (optional) define a regexp pattern (as supported by grep -P) to filter available tags when determining the latest tag
--auto-trust                 (optional) if set to true and GPG is not set up yet, then all keys in .gt/remotes/<remote>/public-keys/*.asc are imported without manual consent -- default: false
--unsecure                   (optional) if set to true, the remote does not need to have GPG key(s) defined in gpg database or at .gt/<remote>/*.asc -- default: false
--unsecure-no-verification   (optional) if set to true, implies --unsecure true and does not verify even if gpg keys are in store or at .gt/<remote>/*.asc -- default: false
-w|--working-directory       (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# pull the file src/utility/update-bash-docu.sh from remote tegonal-scripts
# in version v0.1.0 (i.e. tag v0.1.0 is used)
# into the default directory of this remote
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/update-bash-docu.sh

# pull the directory src/utility/ from remote tegonal-scripts
# in version v0.1.0 (i.e. tag v0.1.0 is used)
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/

# pull the file .github/CODE_OF_CONDUCT.md and put it into the pull directory .github
# without repeating the path (option --chop-path), i.e is pulled directly into .github/CODE_OF_CONDUCT.md
# and not into .github/.github/CODE_OF_CONDUCT.md
gt pull -r tegonal-scripts -t v0.1.0 -d .github --chop-path true -p .github/CODE_OF_CONDUCT.md

# pull the file src/utility/checks.sh in the latest version matching the specified tag-filter
# (i.e. a version starting with v3)
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/ --tag-filter "^v3.*"

INFO: Version of gt-pull.sh is:
v3.4.0-SNAPSHOT
```

</gt-pull-help>

Full usage example:

<gt-pull>
<!-- auto-generated, do not modify here but in src/gt-pull.sh.doc -->

```bash
#!/usr/bin/env bash

# pull the file src/utility/update-bash-docu.sh from remote tegonal-scripts
# in version v0.1.0 (i.e. tag v0.1.0 is used)
# into the default directory of this remote
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/update-bash-docu.sh

# pull all files in the directory src/utility/ from remote tegonal-scripts
# in version v0.1.0 (i.e. tag v0.1.0 is used)
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/

# pull the directory src/utility/ from remote tegonal-scripts
# in version v0.1.0 (i.e. tag v0.1.0 is used) and track it. Tracking means
# we will again pull the directory i.e. all files in it during a gt update
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/ --track-dir true

# pull the directory src/utility/ from remote tegonal-scripts
# in version v0.1.0 (i.e. tag v0.1.0 is used) and track it. However, don't pull
# files in the folder which match the given pattern (as used by grep -P) -- in
# this particular case we don't want to pull src/utility/gpg-utils.sh and src/utility/secret-utils.sh
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/ --track-dir true --exclude-files-matching '(gpg|secret)-utils.sh'

# pull the file src/utility/ask.sh from remote tegonal-scripts
# in the latest version and put into ./scripts/ instead of the default directory of this remote
# chop the repository path (i.e. src/utility), i.e. put ask.sh directly into ./scripts/
gt pull -r tegonal-scripts -p src/utility/ask.sh -d ./scripts/ --chop-path true

# pull the file src/utility/ask.sh from remote tegonal-scripts
# in the latest version and rename to asking.sh
gt pull -r tegonal-scripts -p src/utility/ask.sh --target-file-name asking.sh

# pull the file src/utility/checks.sh from remote tegonal-scripts
# in the latest version matching the specified tag-filter (i.e. one starting with v3)
gt pull -r tegonal-scripts -t v0.1.0 -p src/utility/ --tag-filter "^v3.*"

# pull the file src/utility/checks.sh from remote tegonal-scripts in the latest version
# trust all gpg-keys stored in .gt/remotes/tegonal-scripts/public-keys
# if the remote's gpg store is not yet set up
gt pull -r tegonal-scripts --auto-trust true -p src/utility/checks.sh

# pull the file src/utility/checks.sh from remote tegonal-scripts in the latest version
# Ignore if the gpg store of the remote is not set up and no suitable gpg key is defined in
# .gt/tegonal-scripts/public-keys. However, if the gpg store is set up or a suitable key is defined,
# then checks.sh will still be verified against it.
# (you might want to add --unsecure true to .gt/tegonal-scripts/pull.args if you never intend to
# set up gpg -- this way you don't have to repeat this option)
gt pull -r tegonal-scripts --unsecure true -p src/utility/checks.sh

# pull the file src/utility/checks.sh from remote tegonal-scripts in the latest version
# without verifying its signature (if defined) against the remotes gpg store
# you should not use this option unless you want to pull a file from a remote which signs files
# but has not signed the file you intend to pull.
gt pull -r tegonal-scripts --unsecure-no-verification true -p src/utility/checks.sh

# pull the file src/utility/checks.sh from remote tegonal-scripts (in the custom working directory .github/.gt)
# in the latest version
gt pull -w .github/.gt -r tegonal-scripts -p src/utility/checks.sh
```

</gt-pull>

### pull hook

gt allows to hook into the pull process at two stages:

- before the file is moved from the downloaded path to the desired location
- after the file was moved to the desired location

For both you need to create an executable file in `<WORKING_DIR>/remotes/<REMOTE>/` named
`pull-hook-before.sh` and `pull-hook-after.sh`. Up to you if you create none, one or both.

These two files will be called (if they exist) for each file which is pulled where the following arguments are passed.

1. current tag as specified in pulled.tsv
2. tag specified via `-t|--tag`
3. path of the file before the move to its target destination
4. target destination

For instance, a pull-hook-after.sh could look as follows:

```bash
#!/usr/bin/env bash
set -eu -o pipefail

function pull_hook_after() {
	local -r currentTag=$1 tag=$2 source=$3 target=$4

	if [[ $source =~ \.json$ ]]; then
		local -r base="${target%.json}"

		# rename all *.json to *.$tag.jsonc
		mv "$target" "$base.$tag.jsonc"

		# remove the file from the previously pulled tag
		if [[ $currentTag != "$tag" ]]; then
			rm -f "$base.$currentTag.jsonc"
		fi
	fi
}
pull_hook_after "$@"
```

For a real world example, take a look at the
[pull-hook-before.sh](https://github.com/tegonal/gt/blob/main/.gt/remotes/tegonal-gh-commons/pull-hook-before.sh)
used in this repo.

If you are a maintainer of a source repository (i.e. consumers `gt pull` your files) then you might want to look at
the next section which explains how you can provide ways that consumers have a simpler way to modify parts of your
file without the need of a pull-hook.

### Placeholders

Creating a pull-hook for simple things such as change `tegonal` to another organisation
in [gt-update github workflow](#required-modifications) seems a bit much. Due to this gt provides the possibility for
source repositories (i.e. not for consumers `gt pull`ing files but for maintainers) to define placeholders.
They are defined by using `gt-placeholder-<id>-start` on a line and `gt-placeholder-<id>-end` on another (where <id>
can consist alphanumeric characters as well as `._-`).
Everything in between and including the lines where the markers are defined are considered the content of the
placeholder.

Once a consumer modifies the content of a placeholder then those lines will not be updated any more during a
[`gt update`](#update). A simple way for a consumer to change parts of the pulled file.

Placeholders are typically used for parts where you expect that consumer might change it and where you in turn don't
expect to make updates in the future. If you do an update and you think it is relevant for consumers as well,
then you should rename the placeholder so that the consumers get the update again (e.g. by renaming it from xyz to
xyz-v2).

A must-have when using placeholders is the script src/qa/check-gt-placeholders.sh which you fetch via gt as well:

```
export GT_VERSION=3.3.0-SNAPSHOT
gt remote add -r gt -u https://github.com/tegonal/gt
gt pull -r gt -t "$GT_VERSION" -p src/qa/check-gt-placeholders.sh
```

Note that it is using other scripts from [tegonal-scripts](https://github.com/tegonal/tegonal-scripts).
Should you not already use them in your repo, then you might want to fetch them as well. Alternatively you can declare
`declare dir_of_tegonal_scripts=$HOME/.local/lib/gt/lib/tegonal-scripts/src` (assuming you are using the default
install location of gt).

And then you can use it as follows in your scripts:

<qa-check-gt-placeholders>
<!-- auto-generated, do not modify here but in src/qa/check-gt-placeholders.sh.doc -->

```bash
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
```

</qa-check-gt-placeholders>

## re-pull

Use this command to pull missing files form all or a specific remote. You can also use it to re-pull files even if they
already exist locally.

Following the output of running `gt re-pull --help`:

<gt-re-pull-help>
<!-- auto-generated, do not modify here but in src/gt-re-pull.sh -->

```text
Parameters:
-r|--remote              (optional) if set, only the remote with this name is reset, otherwise all are reset
--only-missing           (optional) if set, then only files which do not exist locally are pulled, otherwise all are re-pulled -- default: true
--auto-trust             (optional) if set to true and GPG is not set up yet, then all keys in .gt/remotes/<remote>/public-keys/*.asc are imported without manual consent -- default: false
-w|--working-directory   (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# re-pull all files of remote tegonal-scripts which are missing locally
gt re-pull -r tegonal-scripts

# re-pull all files of all remotes which are missing locally
gt re-pull

# re-pull all files (not only missing) of remote tegonal-scripts
gt re-pull -r tegonal-scripts --only-missing false

INFO: Version of gt-re-pull.sh is:
v3.4.0-SNAPSHOT
```

</gt-re-pull-help>

Full usage example:

<gt-re-pull>
<!-- auto-generated, do not modify here but in src/gt-re-pull.sh.doc -->

```bash
#!/usr/bin/env bash

# for each remote in .gt
# - re-pull files defined in .gt/remotes/<remote>/pulled.tsv which are missing locally
gt re-pull

# re-pull files defined in .gt/remotes/tegonal-scripts/pulled.tsv which are missing locally
gt re-pull -r tegonal-scripts

# pull all files defined in .gt/remotes/tegonal-scripts/pulled.tsv regardless if they already exist locally or not
gt re-pull -r tegonal-scripts --only-missing false

# re-pull alls files defined in .gt/remotes/tegonal-scripts/pulled.tsv
# and trust all gpg-keys stored in .gt/remotes/tegonal-scripts/public-keys
# if the remotes gpg sotre is not yet set up
gt pull -r tegonal-scripts --auto-trust true

# uses a custom working directory and re-pulls files of remote tegonal-scripts which are missing locally
gt re-pull -w .github/.gt -r tegonal-scripts
```

</gt-re-pull>

## reset

Use this command to reset one or all remotes. By resetting we mean, re-establish trust (check GPG key again) and
re-fetch all files.

Following the output of running `gt reset --help`:

<gt-reset-help>
<!-- auto-generated, do not modify here but in src/gt-reset.sh -->

```text
Parameters:
-r|--remote              (optional) if set, only the remote with this name is reset, otherwise all are reset
--gpg-only               (optional) if set to true, then only the gpg keys are reset but the files are not re-pulled -- default: false
-w|--working-directory   (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# reset the remote tegonal-scripts
gt reset -r tegonal-scripts

# resets all remotes
gt reset

# resets the gpg keys of all remotes without re-pulling the corresponding files
gt reset --gpg-only true

INFO: Version of gt-reset.sh is:
v3.4.0-SNAPSHOT
```

</gt-reset-help>

Full usage example:

<gt-reset>
<!-- auto-generated, do not modify here but in src/gt-reset.sh.doc -->

```bash
#!/usr/bin/env bash

# resets all defined remotes, which means for each remote in .gt
# - re-initialise gpg trust based on public keys defined in .gt/remotes/<remote>/public-keys/*.asc
# - pull files defined in .gt/remotes/<remote>/pulled.tsv
gt reset

# resets the remote tegonal-scripts which means:
# - re-initialise gpg trust based on public keys defined in .gt/remotes/tegonal-scripts/public-keys/*.asc
# - pull files defined in .gt/remotes/tegonal-scripts/pulled.tsv
gt reset -r tegonal-scripts

# only re-initialise gpg trust based on public keys defined in .gt/remotes/tegonal-scripts/public-keys/*.asc
gt reset -r tegonal-scripts --gpg-only true

# uses a custom working directory and resets the remote tegonal-scripts which means:
# - re-initialise gpg trust based on public keys defined in .github/.gt/remotes/tegonal-scripts/public-keys/*.asc
# - pull files defined in .github/.gt/remotes/tegonal-scripts/pulled.tsv
gt reset -w .github/.gt -r tegonal-scripts
```

</gt-reset>

## Update

Use this command to update already pulled files.
Following the output of running `gt update --help`:

<gt-update-help>
<!-- auto-generated, do not modify here but in src/gt-update.sh -->

```text
Parameters:
-r|--remote              (optional) if set, only the files of this remote are updated, otherwise all
-t|--tag                 (optional) define from which tag files shall be pulled, only valid if remote via -r|--remote is specified
--list                   (optional) if set to true, then no files are updated and instead a list with updatable files including versions are output -- default: false
--auto-trust             (optional) if set to true and GPG is not set up yet, then all keys in .gt/remotes/<remote>/public-keys/*.asc are imported without manual consent -- default: false
-w|--working-directory   (optional) path which gt shall use as working directory -- default: .gt

--help     prints this help
--version  prints the version of this script

Examples:
# updates all pulled files of all remotes to latest tag
gt update

# updates all pulled files of remote tegonal-scripts to latest tag
gt update -r tegonal-scripts

# updates/downgrades all pulled files of remote tegonal-scripts to tag v1.0.0
gt update -r tegonal-scripts -t v1.0.0

INFO: Version of gt-update.sh is:
v3.4.0-SNAPSHOT
```

</gt-update-help>

Full usage example:

<gt-update>
<!-- auto-generated, do not modify here but in src/gt-update.sh.doc -->

```bash
#!/usr/bin/env bash

# updates all pulled files of all remotes to latest tag according to the tag-filter of the file
gt update

# updates all pulled files of remote tegonal-scripts to latest tag according to the tag-filter of the file
gt update -r tegonal-scripts

# updates/downgrades all pulled files of remote tegonal-scripts to tag v1.0.0 if the tag-filter of the file matches,
# (i.e. a file with tag-filter v2.* would not be downgraded to v1.0.0).
# Side note, if no filter was specified during `gt pull`, then .* is used per default which includes all tags -- see
# pulled.tsv to see the current tagFilter in use per file
gt update -r tegonal-scripts -t v1.0.0

# lists the updatable files of remote tegonal-scripts
get update -r tegonal-scripts --list true
```

</gt-update>

### GitHub Workflow

This repository contains a github workflow which runs every week to check if there are updates for:

- the files which have been pulled as well as
- the public keys of the remotes.

It requires you to define a variable named PUBLIC_GPG_KEYS_WE_TRUST which represents an armored export of all
gpg public keys you trust signing the public keys of remotes,
i.e. those are used to verify the public keys of the remotes you added via `gt remote add`.

You can define two optional secrets in addition which steer the PR creation which is done via the github action
[peter-evans/create-pull-request](https://github.com/peter-evans/create-pull-request):

- `AUTO_PR_TOKEN` is used as `token`
- `AUTO_PR_FORK_NAME` is used as `push-to-fork` (we look first for a variable `AUTO_PR_FORK_NAME` and fallback to a
  secret afterwards)

You can re-use the workflow in your repository. We suggest you fetch it via gt 😉

```bash
gt remote add -r gt -u https://github.com/tegonal/gt
gt pull -r gt -p .github/workflows/gt-update.yml -d ./ 
```

Accordingly, you would add [Tegonal's public key for github](https://tegonal.com/gpg/github.asc) to
PUBLIC_GPG_KEYS_WE_TRUST in order
that this workflow can update the workflow itself.

#### Required modifications

You need to change one condition in the workflow which we added in order that this workflow does not run in forks:

```yml
  # gt-placeholder-owner-start
  if: github.repository_owner == 'tegonal'
  # gt-placeholder-owner-end
```

Most likely you also do not need that it is run in forks, so just replace `tegonal` with your organisation/user-slug.

### Gitlab Job

The setup requires three steps:

1. pull files and include in your .gitlab-ci.yml
2. configure Access Token and Variables
3. Set up a Scheduled Pipeline

#### setup .gitlab-ci.yml

This repository contains helper files including a `.gitlab-gt.yml` which defines two jobs:

1. gt-determine-remotes which:
    - evaluates the remotes
    - writes a child-pipeline yml with an update job per remote
2. gt-trigger-update-jobs which creates a child pipeline based on the above yml

You can re-use them in your repository. We suggest you fetch them via gt 😉

```bash
gt remote add -r gt -u https://github.com/tegonal/gt
gt pull -r gt -p src/gitlab/
```

In your (root) `.gitlab-ci.yml` you need to include it. We suggest you split the pipeline so that no other of your jobs
are run when performing the gt update jobs.

```yml
include:
    -   local: lib/gt/src/gitlab/.gitlab-ci.yml
        rules:
            -   if: $DO_GT_UPDATE

    -   local: .gitlab/.gitlab-build.yml
        rules:
            -   if: '$DO_GT_UPDATE == null'
```

<details>
<summary>I cannot / don't want to split:</summary>

If you don't like that approach or there are other reasons that you cannot follow that approach then use:

```yml
include: lib/gt/src/gitlab/.gitlab-gt.yml
```

However, now you have to define:

```yml
stages:
    - gt
```

make sure gt is the first stage otherwise you risk that other jobs are run in addition.

Moreover, you now have to either...

1. ... make sure no of your jobs run when a gt update is carried out. You can use the following
   ```yml
   your-job:
     <<: *run-unless-gt-update
   ```
   and in case you define own rules as well then
   ```yml
   your-job:
     rules:
       - !reference [.run-unless-gt-update, rules]
       - ...
   ```
2. ... or you create a job which cancels the pipeline after the update – you can use the template job as follows:
   ```yml
   gt-update-stop-pipeline:
     extends: .gt-update-stop-pipeline
   ```

</details>

That's it, this defines the two jobs. Yet, you need some extra configuration to be ready to use it...

<details>
<summary>I need some modifications to the standard job:</summary>

If you need to run additional before_script, would like to change the image used for the update job etc. then
you can re-define the job by creating .gitlab/.gitlab-gt-update-remote-own-setup.yml and specify

```yaml
.gt-update-remote-own-setup: # change image if you like, make sure it is still alpine based otherwise you need to adapt the before_script
    # so that
    image: eclipse-temurin:25-jdk-alpine
    before_script:
        - !reference [ .gt-update-remote-template, before_script ]
        # add your additional steps
        - cd subdirectory
```

Once you have created `.gitlab/.gt-update-remote-own-setup.yml` the update remote job will include it as
follows (see src/gitlab/determine-gt-remotes.sh)

```yml
update-gt:
    extends:
        - .gt-update-remote-template
        - .gt-update-remote-own-setup
    variables:
        REMOTE_NAME: "gt"
```

</details>

#### Additional configuration

The gitlab jobs (the `install-gt.sh` to be precise) require you to define a variable named
PUBLIC_GPG_KEYS_WE_TRUST which represents an armored export of all
gpg public keys you trust signing the public keys of remotes,
i.e. those are used to verify the public keys of the remotes you added via `gt remote add`.
You can define it as Project (or Group) CI/CD variable in your gitlab settings.

For instance, if you fetched the gitlab job via gt as suggested,
then you would add [Tegonal's public key for github](https://tegonal.com/gpg/github.asc)
to PUBLIC_GPG_KEYS_WE_TRUST in order that this job can update itself.

Moreover, the `gt-update-remote-and-create-mr.sh` and `create-mr.sh` requires an access token which is able to
read and write to the repository as well as creating merge request. We suggest you create an access token with the name
GT-BOT (this way an internal user is created with that name). You need to store the access token then as a CI/CD
variable named GT_UPDATE_API_TOKEN. Make sure you choose `mask and hide` in the visibility section when defining the
CI/CD variable.

#### Scheduled job

Now, all that is left is to create a scheduled pipeline (CI/CD -> Schedules) where you need to define the CI/CD Variable
`DO_GT_UPDATE` with value `true`. Up to you how often you want to let it run (we run it weekly).

Shouldn't you see the section `Variables` when creating the scheduled pipeline, then make sure in the
Project Settings -> CI/CD -> section Variables you have set the `Minimum role to use pipeline variables`
to at least `Owner`.

## self-update

You can update gt by using gt (which in turn uses its install.sh)
Following the output of running `gt self-update --help`:

<gt-self-update-help>
<!-- auto-generated, do not modify here but in src/gt-self-update.sh -->

```text
Parameters:
--force   if set to true, then install.sh will be called even if gt is already on latest tag -- default false

--help     prints this help
--version  prints the version of this script

Examples:
# updates gt to the latest tag
gt self-update

# updates gt to the latest tag and downloads the sources even if already on the latest
gt self-update --force

INFO: Version of gt-self-update.sh is:
v3.4.0-SNAPSHOT
```

</gt-self-update-help>

# FAQ

## 1. How is gt different from git submodules?

Short version:

- git submodules are intended for checking out a certain branch but not a certain tag and files need to reside in the
  submodule directory.
- gt only supports to pull files from a certain tag but not from a random branch or sha and allows to put files in any
  directory.

Longer version:

- gt also integrates file integrity and authenticity checks based on GPG
- allows to fetch only parts of a repository (maybe possible for submodules via sparse checkout)
- allows to place files at different places (also in the root of your repo)
- allows to fetch different files from different tags
- is not intended to push changes back to the remote

## 2. Does gt run on all linux distros?

Most likely not, it was tested only on Ubuntu 22.04 and 24.04 with bash 5.x (it uses `shopt -s inherit_errexit` i.e.
requires at least bash 5).
For instance, on alpine you need to `apk add bash curl coreutils git gnupg grep perl` to make `gt update` work (could be
that executing other gt commands require more dependencies).

## 3. Can I rename already pulled files?

Yes! However, different things to consider. In order that [`gt re-pull`](#re-pull) and [`gt update`](#update) still
work, you need to make a few adjustments.

If the rename is static, then simply rename the file and adjust the entry in
`.gt/remotes/<REMOTE>/pulled.tsv`

If your rename is dynamic (i.e. incorporates some logic), then create a [pull-hook](#pull-hook) and implement your logic
there.

# Contributors and contribute

Our thanks go to [code contributors](https://github.com/tegonal/gt/graphs/contributors)
as well as all other contributors (e.g. bug reporters, feature request creators etc.)

You are more than welcome to contribute as well:

- star this repository if you like/use it
- [open a bug](https://github.com/tegonal/gt/issues/new?template=bug_report.md) if you find one
- Open a [new discussion](https://github.com/tegonal/gt/discussions/new?category=ideas) if you are missing a feature
- [ask a question](https://github.com/tegonal/gt/discussions/new?category=q-a)
  so that we better understand where our scripts need to improve.
- have a look at
  the [help wanted issues](https://github.com/tegonal/gt/issues?q=is%3Aissue+is%3Aopen+label%3A%22help+wanted%22)
  if you would like to code.

Please have a look at
[CONTRIBUTING.md](https://github.com/tegonal/gt/tree/main/.github/CONTRIBUTING.md)
for further suggestions and guidelines.

# License

gt is licensed under
[European Union Public Licence v. 1.2](https://joinup.ec.europa.eu/collection/eupl/eupl-text-11-12).

gt is using:

- [tegonal scripts](https://github.com/tegonal/scripts) licensed
  under [Apache 2.0](https://opensource.org/licenses/Apache2.0)
