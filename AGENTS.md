# Working on crater

This file holds what speaks of crater alone, under the section names of `harness/AGENTS.md`, which
binds here as this file does: the harness crater shares with Lunatik and luaebpf, mounted at `harness/`
with its rules, skills and checks. An issue or a pull request named by its number alone, #N, is this
repository's.

crater holds what Lunatik and luaebpf share, and both mount it. The dependencies go one way: nothing here
reads a file of Lunatik or of luaebpf, in the build, in the tests or in the CI, and neither is mounted or
cloned here (luainkernel/luaebpf#218).

## Layout

| Path | What lives there |
|------|------------------|
| `lib/` | the Lua modules both projects require: in the kernel and on the host, `crater.class`, the constructor their OOP modules share, and `crater.struct`, the codec of a C struct's layout; on the host alone, `crater.command`, the command line of their commands, and `crater.shell`, the quoting of a word for the shell and the reading of what a command prints |
| `tests/` | the tests, which run on the host: `lib/contract.lua` holds each module of `lib/` to its contract; `ktap.sh` holds helpers of `lib.sh` to what they print; and `autogen/specs.lua`, a second list, which stands for a project's own and the CI reads |
| `generator/` | the generator of a project's `linux.*` tables and its `lunatik.config`: `autogen.lua`, which writes them from the kernel's headers; what it reads, `specs.lua`, the shared list of constants, `lists.lua`, which reads it with a project's own, and `Kbuild`, copied to where the output goes; and `ldoc.lua`, which writes the LDoc pages of the tables with no kernel |
| `doc/style/` | the style of both projects' sites: LDoc's template and stylesheet, the scripts and the fonts of a page, and the page GitHub Pages answers a missing path with; its `README.md` says what a project gives it and how a site is built |
| `tests/doc/` | `site.sh`, which builds the site of `sample/`, a project with a name, releases and links of its own, with `doc/style/`, and reads its pages |
| `lunatic/` | the rule `lunatic`, the compiler of kernel Lua bytecode, is built with |
| `harness/` | the harness (luainkernel/harness), mounted as a submodule |
| `.agents/harness.conf` | what the shared scripts of `harness/` read of crater |
| `.claude/` | Claude Code's wiring of the guards, the checks, the skills, the agents and the rules, with no logic of its own |
| `.github/` | the CI workflows |
| `tests/lib.sh` | the KTAP helpers that the test scripts of both projects source; it reads no file of this tree, so each project installs it alone beside its suite |

## Build, install, test

crater installs nothing: each project that mounts it installs what it uses, under its own name.

The modules of `lib/` are found on the Lua path, as `require("crater.class")`; none of them may require a module of
either project. Put a new one in `lib/crater/`: the name says in a script where the module comes from, and no other
package of the host takes it. Use no float in `crater.class` and `crater.struct`: they run on the kernel's Lua too,
which has none. `crater.command` and `crater.shell` run on the host's Lua 5.5 alone: do not install them for the
kernel. Run the tests of `lib/` and of `tests/lib.sh` on the host, with no kernel module:

    lua5.5 tests/lib/contract.lua
    bash tests/ktap.sh

`.github/workflows/tests.yml` runs both.

A project that mounts crater generates its tables, and the LDoc pages of them, from its own build:

    lua5.5 generator/autogen.lua <KBUILD> <KERNEL_RELEASE> <OUT> <MODULES> [<SPECS>...]
    lua5.5 generator/ldoc.lua <OUT> [<SPECS>...]

* `<KBUILD>` is the build tree of the kernel whose headers `generator/autogen.lua` reads,
  `/lib/modules/<release>/build` for an installed one, and `<KERNEL_RELEASE>` its release, which each file names.
* `<OUT>` is the directory of the output, and nothing is written outside it. `autogen.lua` takes an absolute path,
  writes `linux/*.lua` and `lunatik/config.lua` there beside kbuild's own files, and removes the `linux/*.lua` an
  earlier run left. `ldoc.lua` writes the page of each of those tables in `<OUT>` itself, and removes nothing.
* `<MODULES>` is one argument, the names `config.modules` lists, in full and split at blanks,
  to which crater adds none; it may be empty.
* Each `<SPECS>` is a list of the project's own, of the form of `generator/specs.lua`, which is always read first. The
  lists are read as one: a table whose rows come from two holds the rows of both.

`.github/workflows/autogen.yml` runs both calls on the headers of three kernel series, with the shared list alone and
with `tests/autogen/specs.lua` beside it, and on a big-endian MIPS tree. It compares nothing with Lunatik's tables,
since no step may read Lunatik.

The test of the sites' style needs LDoc and `lua5.5`, and `.github/workflows/doc.yml` runs it:

    bash tests/doc/site.sh

### Checks

crater has no checks of its own: the shared ones run from `harness/tools/checks/`, reading this tree
through `.agents/harness.conf`.

## Releases

Lunatik and luaebpf each mount `crater` at the commit of a release. A release is a tag
of `master`, `v<major>.<minor>.<patch>` under semantic versions, from `v0.1.0`; no file of the tree declares it. Before
`v1.0.0` a release that breaks what a project calls, or adds to it, moves the minor, and any other the patch.

Once Lunatik or luaebpf needs something merged here that no release holds, the session that needs it cuts the release,
then opens the pull request that moves that project's mount to it. The maintainer ordered each such release: it is
the order the release skill and `RELEASE_OK=1` ask for. Any other release waits for an order of
its own. A release of crater has no milestone to read, and no suite to run but its CI: the runs of the cut commit, or,
where it has none, as a commit that moves the harness alone has none, those of the newest commit below it that has.

## Deciding what to change

A constant either project needs is added to `generator/specs.lua`.

A need of crater is read in the two projects that mount it, and a change to what they call is weighed in
both.

