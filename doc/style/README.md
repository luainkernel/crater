# The style of the sites

The template, the stylesheet, the scripts and the fonts of a site [LDoc](https://github.com/lunarmodules/LDoc)
builds. They need no other file of crater, so a project builds with this directory at its mount or with a copy of
it: a release whose tree has no mount is built with the directory copied there.

## What a project gives

`style` and `template` of its `config.ld` name this directory, and `vars` holds what the template reads of the
project, beside its name and its description:

| Key | What it holds |
|-----|---------------|
| `github` | the address of the repository |
| `headline` | the two halves of the home page's title |
| `areas` | the groups of the API, in order, each `{<identifier>, <name>, <line>, {<pattern>, ...}, <path of an icon>}`: a module goes to the first with a pattern its name matches, or to the last one. The home page draws no card for one whose identifier is `other` |
| `donate` | optional, where the Donate link goes, an address or a path from the version's home page |
| `showcase` | optional, the file of the example the home page shows |
| `facts` | optional, lines the home page lists |

`topics` lists the project's `README.md`, which is the home page, and the pages of the guide. The home page opens
with the first paragraph of that file, holds the rest of it, and lists the kernel that rest names in the words
`Linux 6.6 and later`, where it does.

Two files name the releases, under `doc/` of the directory LDoc runs in, and LDoc stops where one is missing:

* `doc/.tags` holds the tag the pages belong to, as `v1.1.0`, and nothing for master;
* `doc/.releases` holds the tags the site serves, one a line, the latest first.

A page links to itself in each other version, so the latest release is served at the site's root, another one under
its version, as `1.0/`, and master under `master/`.

## Building

With this directory at `crater/doc/style` and `dir = 'site'` in `config.ld`:

    ldoc .
    cp -r crater/doc/style/site.js crater/doc/style/fonts site/
    lua5.5 crater/doc/style/search.lua site
    sed 's|@PROJECT@|Sample|; s|@SITE@|/sample/|' crater/doc/style/404.html > site/404.html

The last line is for the site's root alone: GitHub Pages answers every missing path with that page, whose links take
the path the site is served at. `tests/doc/sample/` is a project built this way, by `tests/doc/site.sh`.
