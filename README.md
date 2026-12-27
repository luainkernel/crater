# crater

crater holds what [Lunatik](https://github.com/luainkernel/lunatik), which runs Lua inside the Linux
kernel, and [luaebpf](https://github.com/luainkernel/luaebpf), which compiles Lua to eBPF, share. Both
mount it as a git submodule and install what they use of it under their own names: crater installs
nothing by itself.

It is being filled from the two trees (luainkernel/luaebpf#218). [AGENTS.md](AGENTS.md) holds the
conventions for contributors.

crater is dual-licensed under [MIT](LICENSE-MIT) or [GPL-2.0-only](LICENSE-GPL).

