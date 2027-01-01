--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- Generate LDoc stubs from generator/specs.lua and the lists a project names.
--
-- The real autogen output (`linux/*.lua` of autogen.lua's `<OUT>`) only exists after a
-- kernel build and its contents depend on the kernel version/arch. These
-- stubs provide the stable API surface (module names, grouping, description,
-- provenance) that LDoc can render independently of any build artefact.
--
-- `<OUT>` holds the stubs themselves and is named `linux`, because LDoc
-- deduces module names from the source path before honoring `@module` tags:
-- under a source directory `lib`, `lib/linux/bpf.lua` resolves to `linux.bpf`.
--
-- @script generator/ldoc
-- @usage lua5.5 generator/ldoc.lua <OUT> [<SPECS>...]

local OUT = arg[1] or error("usage: lua5.5 " .. arg[0] .. " <OUT> [<SPECS>...]", 0)
local DIR = arg[0]:match("^(.*)/") or "."

local specs = dofile(DIR .. "/lists.lua").read(DIR, select(2, ...))

local tops, order = {}, {}
for _, spec in ipairs(specs) do
	local top = spec.module:match("^[^.]+")
	if not tops[top] then
		tops[top] = {}
		table.insert(order, top)
	end
	table.insert(tops[top], spec)
end

assert(os.execute("mkdir -p '" .. OUT .. "'"))

local function provenance(spec)
	return string.format("`%s*` constants from `<%s>`.", spec.prefix, spec.header)
end

local function doclines(spec, top)
	if spec.struct then
		return string.format("`%s` struct layouts.", top),
			string.format("Layout descriptors (per-field offset/size/signedness) generated from "
				.. "`<%s>`; consume via `require(\"crater.struct\")`.", spec.header)
	end
	return provenance(spec),
		string.format("Mirrors `%s*` defines in `<%s>`.", spec.prefix, spec.header)
end

local function keyrule(spec, name)
	if spec.struct then return nil end
	if spec.strip == false then
		return string.format("Keys are the kernel names: `%s<NAME>` is `%s.%s<NAME>`.", spec.prefix, name, spec.prefix)
	end
	return string.format("Keys are the kernel names with the prefix stripped: `%s<NAME>` is `%s.<NAME>`.",
		spec.prefix, name)
end

local function describe(spec, top, name)
	local default, source = doclines(spec, top)
	local lines = { spec.desc or default, source, keyrule(spec, name) }
	if spec.optional then
		table.insert(lines, string.format("Empty on a kernel without `<%s>`.", spec.header))
	end
	return lines
end

local function write_block(f, lines)
	f:write("---\n")
	for _, line in ipairs(lines) do f:write("-- ", line, "\n") end
	f:write("\n")
end

local HEADER = "-- auto-generated LDoc stub (see generator/ldoc.lua) -- do not edit\n\n"

for _, top in ipairs(order) do
	local group = tops[top]
	local f <close> = assert(io.open(OUT .. "/" .. top .. ".lua", "w"))

	local module = {
		"Linux kernel constants exposed under `linux." .. top .. "`.",
		"Values are populated at build time from the kernel headers.",
	}
	local seen = {}
	for _, s in ipairs(group) do
		if s.module == top and not seen[top] then
			seen[top] = true
			local lines = describe(s, top, "linux." .. top)
			table.move(lines, 1, #lines, #module + 1, module)
		end
	end
	table.insert(module, "@module linux." .. top)
	table.insert(module, string.format("@usage local %s = require(\"linux.%s\")", top, top))

	f:write(HEADER)
	write_block(f, module)
	f:write(string.format("local %s = {}\n", top))

	for _, s in ipairs(group) do
		if not seen[s.module] then
			seen[s.module] = true
			local name = s.module:sub(#top + 2)
			local lines = describe(s, top, "linux." .. s.module)
			table.insert(lines, "@table " .. name)
			write_block(f, lines)
			f:write(string.format("%s.%s = {}\n", top, name))
		end
	end

	f:write(string.format("\nreturn %s\n\n", top))
end

