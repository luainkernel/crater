--
-- SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- Input for autogen.lua. A spec is one of two kinds. A constant spec carries
-- a `prefix` and produces a table of integer constants (keyed by the constant
-- name with `prefix` stripped, unless `strip` is false). A struct spec carries
-- `struct` and `fields` and produces a layout descriptor (per-field
-- offset/size/signedness + total size). Each spec feeds one file,
-- linux/<first segment of `module`>.lua in the output directory given to
-- autogen.lua.
--
-- The specs here are those every project gets; a project names lists of its own,
-- of the same form, on the command line of autogen.lua and autogen/ldoc.lua.
--
-- @field header the header, as `#include <>` names it
-- @field module name of the resulting table, dotted for a nested one
-- @field desc   short LDoc description used by autogen/ldoc.lua
-- @field prefix constant prefix (constant specs)
-- @field strip  false keeps `prefix` in the keys (constant specs)
-- @field include the only names to take, a list, each without `prefix` (constant specs)
-- @field exclude the names to drop, by a longer prefix or a list of them (constant specs)
-- @field optional true for a header some kernels lack, where the table is empty (constant specs)
-- @field struct kernel struct name (struct specs)
-- @field as     Lua key for the layout (struct specs); defaults to `struct`
-- @field fields the struct's scalar fields (struct specs); order is free
--   (sorted by offset), but list them all, as one left out is a gap in the
--   layout that nothing reports, and non-scalar fields fail the build

return {
	{ header = "uapi/linux/if_ether.h", prefix = "ETH_P_", module = "eth.proto",
		desc = "Ethernet protocol IDs." },
	{ header = "uapi/linux/if_ether.h", prefix = "ETH_", module = "eth",
		desc = "Ethernet lengths and MTU bounds (`ETH_HLEN`, `ETH_ALEN`, ...), beside the protocol IDs in `proto`.",
		exclude = "ETH_P_" },
	{ header = "uapi/linux/bpf.h", prefix = "XDP_", module = "xdp.action",
		desc = "XDP verdicts (`enum xdp_action`), what an `xdp` callback returns.",
		include = { "ABORTED", "DROP", "PASS", "TX", "REDIRECT" } },
	{ header = "uapi/linux/bpf.h", prefix = "BPF_", module = "bpf.update",
		desc = "BPF map update flags.",
		include = { "ANY", "NOEXIST", "EXIST" } },
	{ header = "uapi/linux/bpf.h", prefix = "BPF_MAP_TYPE_", module = "bpf.map_type",
		desc = "BPF map types.",
		include = { "HASH", "ARRAY", "PERCPU_HASH", "PERCPU_ARRAY", "LRU_HASH", "LPM_TRIE", "QUEUE", "STACK" } },
	{ header = "uapi/linux/bpf.h", prefix = "BPF_F_", module = "bpf.flag",
		desc = "BPF map creation flags (BPF_F_*).",
		include = { "NO_PREALLOC" } },
	{ header = "uapi/linux/bpf.h", prefix = "BPF_FUNC_", module = "bpf.func",
		desc = "BPF helper function IDs (`enum bpf_func_id`), the number a program's call names.",
		include = { "map_lookup_elem", "map_update_elem", "map_delete_elem", "map_push_elem", "skb_load_bytes",
			"jiffies64", "ktime_get_ns", "trace_printk", "skb_vlan_pop" } },
	{ header = "linux/filter.h", prefix = "MAX_BPF_", module = "bpf.max",
		desc = "BPF program limits: the bytes of stack a program may use and the arguments a function takes in registers.",
		include = { "STACK", "FUNC_REG_ARGS" } },
	{ header = "uapi/linux/bpf.h", prefix = "BPF_OBJ_", module = "bpf.obj",
		desc = "BPF object limits: the bytes of a program's or a map's name, its terminator included.",
		include = { "NAME_LEN" } },
	{ header = "uapi/linux/btf.h", prefix = "BTF_", module = "btf",
		desc = "BPF Type Format (BTF): the magic and the version its header opens with.",
		include = { "MAGIC", "VERSION" } },
	{ header = "uapi/linux/btf.h", prefix = "BTF_KIND_", module = "btf.kind",
		desc = "BTF type kinds.",
		include = { "INT", "PTR", "ARRAY", "STRUCT", "UNION", "ENUM", "TYPEDEF", "VOLATILE", "CONST", "RESTRICT",
			"FUNC", "FUNC_PROTO", "VAR", "DATASEC", "DECL_TAG", "TYPE_TAG", "ENUM64" } },
	{ header = "uapi/linux/btf.h", prefix = "BTF_INT_", module = "btf.int",
		desc = "Encoding of a BTF integer.",
		include = { "SIGNED" } },
	{ header = "uapi/linux/btf.h", prefix = "BTF_VAR_", module = "btf.var",
		desc = "Linkage of a BTF variable.",
		include = { "GLOBAL_ALLOCATED" } },
	{ header = "uapi/linux/btf.h", prefix = "BTF_FUNC_", module = "btf.func",
		desc = "Linkage of a BTF function.",
		include = { "STATIC", "GLOBAL", "EXTERN" } },
	{ header = "vdso/limits.h", prefix = "INT_", module = "limits.int",
		desc = "Limits of the C `int`.",
		include = { "MAX" } },
	{ header = "linux/limits.h", prefix = "S16_", module = "limits.s16",
		desc = "Limits of the kernel's `s16`, the type of `struct bpf_insn`'s `off`, the most a jump spans.",
		include = { "MIN", "MAX" } },
	{ header = "linux/ratelimit_types.h", prefix = "DEFAULT_RATELIMIT_", module = "ratelimit.default",
		desc = "The kernel's default rate limit: `BURST` messages every `INTERVAL` jiffies.",
		include = { "INTERVAL", "BURST" } },
	{ header = "uapi/linux/pkt_cls.h", prefix = "TC_ACT_", module = "tc.action",
		desc = "TC verdicts, what a `tc` callback returns.",
		exclude = { "TC_ACT_EXT_", "TC_ACT_VALUE_MAX" } },
	{ header = "uapi/linux/time.h", prefix = "CLOCK_", module = "clock",
		desc = "Clocks `linux.time` reads.",
		include = { "REALTIME", "MONOTONIC", "BOOTTIME" } },
	{ header = "uapi/linux/errno.h", prefix = "E", module = "errno", strip = false,
		desc = "Error numbers, positive, keyed by the name `linux.errname` gives them." },
	{ header = "uapi/linux/in.h", prefix = "IPPROTO_", module = "socket.ipproto",
		desc = "IP-layer protocol numbers." },
}

