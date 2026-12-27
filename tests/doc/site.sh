#!/bin/bash
#
# SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
# SPDX-License-Identifier: MIT OR GPL-2.0-only
#
# Builds the site of sample/, a project with a name, releases and links of its own, with doc/style/, as a
# project that mounts crater builds its own, and reads the pages:
#   root     v1.1, the latest release, from a tree that mounts crater
#   1.0/     v1.0, from a tree with no mount, whose config.ld names doc/style, where the style is copied
#   master/  master, from a tree that mounts crater
# Prints a line for each case and exits 1 if one fails. Needs ldoc and lua5.5.
# Usage: bash tests/doc/site.sh

crater=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
site=$work/site
failed=0

die() { echo "site.sh: $*" >&2; exit 1; }

# <tree> <style, relative to the tree> <tag, empty for master>: a subshell, so that its cd and the exit of die
# do not reach the script
build() (
	cd "$1" && mkdir -p doc || die "no tree in $1"
	echo "$3" > doc/.tags
	printf '%s\n' v1.1.0 v1.0.2 > doc/.releases
	ldoc . > ldoc.log 2>&1 || { cat ldoc.log; die "ldoc failed in $1"; }
	cp -r "$2/site.js" "$2/fonts" site/ || die "no scripts or fonts in $1/$2"
	lua5.5 "$2/search.lua" site || die "no search index in $1"
)

# <case> <command>...
check() {
	local name=$1
	shift
	if "$@"; then echo "ok - $name"; else echo "not ok - $name"; failed=1; fi
}

# <page> <text>...: the page holds each text
holds() {
	local page=$site/$1 text
	shift
	for text; do grep -qF -- "$text" "$page" || { echo "# $page has no $text"; return 1; }; done
}

# no page, nor a script or a stylesheet it loads, names a project that mounts crater
unnamed() { ! grep -rniIE 'lunatik|luaebpf|luainkernel' "$site"; }

# each address a page or the stylesheet links to within the site is a file of it; the page of a missing path
# is read as the answer to one under modules/
linked() {
	local page address missing=0
	while IFS=: read -r page address; do
		address=${address#*\"} address=${address%%[\"#]*}
		case $address in
		"" | *:*) continue ;;
		/sample/*) address=$site/${address#/sample/} ;;
		*) address=$(dirname "${page/%404.html/modules/404.html}")/$address ;;
		esac
		[ -e "$address" ] || { echo "# $page links to $address"; missing=1; }
	done < <(grep -roE '(href|src)="[^"]*"|url\("[^"]*"' --include='*.html' --include='*.css' "$site")
	return $missing
}

for tree in latest old master; do cp -r "$crater/tests/doc/sample" "$work/$tree"; done
ln -s "$crater" "$work/latest/crater"
ln -s "$crater" "$work/master/crater"
sed -i 's|\./crater/doc/style|./doc/style|' "$work/old/config.ld"
mkdir "$work/old/doc" && cp -r "$crater/doc/style" "$work/old/doc/style"

check "the latest release builds with the style at the mount" build "$work/latest" crater/doc/style v1.1.0
check "an older release builds with the style copied into its tree" build "$work/old" doc/style v1.0.2
check "master builds with the style at the mount" build "$work/master" crater/doc/style ""
[ $failed = 0 ] || exit 1
cp -r "$work/latest/site" "$site"
cp -r "$work/old/site" "$site/1.0"
cp -r "$work/master/site" "$site/master"
sed 's|@PROJECT@|Sample|; s|@SITE@|/sample/|' "$crater/doc/style/404.html" > "$site/404.html"

check "a page takes the project's name" holds modules/sample.html '<title>sample · Sample</title>' '<span>Sample</span>'
check "the home page takes the project's headline, facts, example and areas" holds index.html \
	'A sample <span class="moon-word">of the style</span>' '<li>A fact of its own</li>' '<strong>6.6</strong>' \
	'<span>lib/sample.lua</span>' 'href="#api-counting"' '<h3 id="api-other">Other</h3>'
check "a page links to the project's repository and its donations" holds index.html \
	'href="https://github.com/example/sample"' 'href="https://github.com/example/sample/blob/master/lib/sample.lua"' \
	'class="donate" href="index.html#support"'
check "a page of the guide is edited in the project's repository" holds topics/start.md.html \
	'href="https://github.com/example/sample/edit/master/guide/start.md"'
check "the latest release links to the page in each other version" holds modules/sample.html \
	'<span aria-current="page">1.1</span>' 'href="../1.0/modules/sample.html"' 'href="../master/modules/sample.html"'
check "an older release links to the page in each other version" holds 1.0/modules/sample.html \
	'<span aria-current="page">1.0</span>' 'href="../../modules/sample.html"' 'href="../../master/modules/sample.html"'
check "master links to the page in each release" holds master/modules/sample.html \
	'<span aria-current="page">master</span>' 'href="../../modules/sample.html"' 'href="../../1.0/modules/sample.html"'
check "the search finds a module, a class, a function and a section" holds search.js '"modules/sample.html"' \
	'"classes/counter.html"' '"modules/sample.html#increment"' '"topics/start.md.html#first-steps"'
check "the page of a missing path takes the project's name and path" holds 404.html \
	'<title>Page not found · Sample</title>' 'href="/sample/ldoc.css"' 'href="/sample/"'
check "no page names another project" unnamed
check "each link within the site reaches a file" linked
exit $failed

