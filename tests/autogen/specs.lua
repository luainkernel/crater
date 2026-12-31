--
-- SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- The second list of .github/workflows/autogen.yml, which stands for a project's own.

return {
	{ header = "uapi/linux/bpf.h", prefix = "BPF_MAP_TYPE_", module = "bpf.map_type",
		desc = "A name added to a table of the shared list.",
		include = { "RINGBUF" } },
	{ header = "uapi/linux/tcp.h", prefix = "TCP_", module = "socket.tcp",
		desc = "A table added to a file of the shared list.",
		include = { "NODELAY" } },
	{ header = "net/tls_prot.h", prefix = "TLS_ALERT_LEVEL_", module = "tls.record.alert.level",
		desc = "A table two levels under one of the shared list." },
	{ header = "uapi/linux/udp.h", module = "udp.layout", struct = "udphdr",
		desc = "A struct.",
		fields = { "source", "dest", "len", "check" } },
	{ header = "uapi/linux/net_shaper.h", prefix = "NET_SHAPER_SCOPE_", module = "shaper.scope", optional = true,
		desc = "A header 6.6 lacks." },
}

