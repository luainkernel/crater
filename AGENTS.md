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
| `lib/` | the Lua modules both projects require, in the kernel and on the host: `class`, the constructor their OOP modules share, and `struct`, the codec of a C struct's layout |
| `tests/` | the tests, which run on the host's Lua: `lib/load.lua` loads each module of `lib/` |
| `harness/` | the harness (luainkernel/harness), mounted as a submodule |
| `.agents/harness.conf` | what the shared scripts of `harness/` read of crater |
| `.claude/` | Claude Code's wiring of the guards, the checks, the skills, the agents and the rules, with no logic of its own |
| `.github/` | the CI workflows |
| `tests/lib.sh` | the KTAP helpers that the test scripts of both projects source; it reads no file of this tree, so each project installs it alone beside its suite |

## Build, install, test

crater installs nothing: each project that mounts it installs what it uses, under its own name.

The modules of `lib/` are found on the Lua path, as `require("class")`. They are written for the kernel's Lua,
which has no float, and require no module of either project. The test needs no kernel module:

    lua5.5 tests/lib/load.lua

`.github/workflows/tests.yml` runs it.

### Checks

crater has no checks of its own: the shared ones run from `harness/tools/checks/`, reading this tree
through `.agents/harness.conf`.

## Deciding what to change

A need of crater is read in the two projects that mount it, and a change to what they call is weighed in
both.

