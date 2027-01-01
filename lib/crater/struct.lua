--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--

---
-- Binary codec for fixed C struct layouts. Calling the module on a layout derives a `string.pack` format
-- once and returns a codec exposing `pack`/`unpack`/`size`. A codec also reads a struct where it lies, a
-- field at a time and by name, through a view over a `data` object, Lunatik's byte buffer, which
-- `getuint16` and the like read at offsets from 0.
-- @module crater.struct
-- @usage
-- local struct = require("crater.struct")
-- local layout = {size = 8, fields = {{name = "len", offset = 0, size = 4},
--   {name = "flags", offset = 4, size = 2}}}
-- local header = struct(layout)
-- local bytes = header:pack(16, 1)
-- local len, flags = header:unpack(bytes)

local insert, concat, move, sort = table.insert, table.concat, table.move, table.sort
local pack, unpack, packsize     = string.pack, string.unpack, string.packsize

local struct = {}
struct.__index = struct

local BYTE <const> = 8

-- the data object's read of each width, unsigned and signed; a Lua integer is signed, so 8 bytes
-- read as getint64 either way
local unsigned = {[1] = "getuint8", [2] = "getuint16", [4] = "getuint32", [8] = "getint64"}
local signed   = {[1] = "getint8", [2] = "getint16", [4] = "getint32", [8] = "getint64"}

-- a field's read, by the order its bytes are in, or out of the load that covers a bitfield
local reads = {}

function reads.native(data, at, field)
	return data[field.getter](data, at)
end

-- the first byte, read with the field's sign, is the most significant whatever order the data
-- object reads in
function reads.bigendian(data, at, field)
	local value = data[field.getter](data, at)
	for i = at + 1, at + field.size - 1 do
		value = value << BYTE | data:getbyte(i)
	end
	return value
end

-- the load, read unsigned, shifted and masked, and twice the sign bit's weight subtracted where it is set
function reads.bitfield(data, at, field)
	local value = data[field.getter](data, at) >> field.shift & field.mask
	return field.sign and (value ~ field.sign) - field.sign or value
end

-- what each view reads from, kept outside it so that a struct may have a field of any name
local states = setmetatable({}, {__mode = "k"})

local view = {}

function view.__index(proxy, name)
	local state = states[proxy]
	local field = state.codec.readers[name]
	return field.read(state.data, state.at + field.offset, field)
end

-- a write would land in the proxy, which every later read of that name would then answer
function view.__newindex()
	error("struct: a view is read-only", 2)
end

-- Derive the `string.pack` format from a layout: each field as `I<size>` (or
-- `i<size>` when signed), with `x` filling inter-field padding and the tail
-- up to `size`. Native byte order (`=`) for the host-endian struct, and big
-- (`>`) for a field marked `bigendian`. Returns the format and the fields in
-- the offset order it packs them.
local function build_format(layout)
	local fields = move(layout.fields, 1, #layout.fields, 1, {})
	sort(fields, function(a, b) return a.offset < b.offset end)
	local out, pos, order = {"="}, 0, "="
	for _, f in ipairs(fields) do
		if f.offset > pos then insert(out, ("x"):rep(f.offset - pos)) end
		local wanted = f.bigendian and ">" or "="
		if wanted ~= order then insert(out, wanted) end
		order = wanted
		insert(out, (f.signed and "i" or "I") .. f.size)
		pos = f.offset + f.size
	end
	if layout.size > pos then insert(out, ("x"):rep(layout.size - pos)) end
	return concat(out), fields
end

-- a field's read: the data object's getter of its width and sign, or for a big-endian field that of
-- its first byte, the one that carries the sign
local function reader(field)
	local getters = field.signed and signed or unsigned
	if field.bigendian then
		return {read = reads.bigendian, offset = field.offset, size = field.size, getter = getters[1]}
	end
	return {read = reads.native, offset = field.offset, getter = getters[field.size]}
end

-- a bitfield's read: its load, unsigned, then its shift and mask, and its sign bit where it is signed
local function bitreader(field)
	return {read = reads.bitfield, offset = field.offset, getter = unsigned[field.size], shift = field.shift,
		mask = field.mask, sign = field.signed and (field.mask >> 1) + 1 or nil}
end

-- each field's read, by its name
local function readers(layout)
	local byname = {}
	for _, field in ipairs(layout.fields) do
		byname[field.name] = reader(field)
	end
	for _, field in ipairs(layout.bitfields or {}) do
		byname[field.name] = bitreader(field)
	end
	return byname
end

---
-- Codec a layout builds, packing its fields in native byte order but those the layout marks
-- `bigendian`, which it packs big-endian. Its `size` field holds the struct's size in bytes, and
-- its `fields` field the layout's fields in offset order, the order `pack` takes and `unpack`
-- returns their values.
-- @type codec

---
-- Serializes the field values (in offset order) into the struct's bytes.
-- @function codec:pack
-- @param ... the field values
-- @treturn string
function struct:pack(...)
	return pack(self.format, ...)
end

---
-- Deserializes the struct's fields from a buffer.
-- @function codec:unpack
-- @tparam string buf
-- @tparam[opt] integer pos starting offset (1-based)
-- @return the field values in offset order, then the position past the struct
function struct:unpack(buf, pos)
	return unpack(self.format, buf, pos)
end

---
-- Returns the size in bytes of a named field.
-- @function codec:fieldsize
-- @tparam string name the field name.
-- @treturn integer|nil the field size, or `nil` if the layout has no such field.
function struct:fieldsize(name)
	for _, field in ipairs(self.layout.fields) do
		if field.name == name then return field.size end
	end
end

---
-- A view of the struct that starts at offset `at` of `data`. Indexing it by a field's name, as in
-- `view.protocol`, reads that field from `data` each time, at `at` plus the field's offset and with its width and
-- sign. A field is read by the `data` object's own getter, in the byte order that object reads in, and is 1, 2, 4
-- or 8 bytes wide. A field the layout marks `bigendian` is read a byte at a time, most significant first, and is
-- up to 8 bytes wide. A bitfield is shifted and masked out of the `size` bytes at its offset, which are 1, 2, 4
-- or 8. A read past the end of `data` raises the `data` object's error, and a name the layout lacks raises too.
-- @function codec:view
-- @tparam data data the bytes, a `data` object or one that reads as it does
-- @tparam integer at the offset in `data` the struct starts at
-- @treturn table the view
-- @raise "struct: a view is read-only", on an assignment to a field
-- @usage
-- local iphdr = struct{size = 20, fields = {{name = "protocol", offset = 9, size = 1}}}
-- local ip = iphdr:view(packet, 14)
-- if ip.protocol == 17 then ... end
function struct:view(data, at)
	local proxy = setmetatable({}, view)
	states[proxy] = {codec = self, data = data, at = at}
	return proxy
end

---
-- Builds a codec from a layout descriptor.
-- @function struct
-- @tparam table layout `{size = bytes, fields = {{name, offset, size, signed, bigendian}, ...},
--   bitfields = {{name, offset, size, signed, shift, mask}, ...}}`: `bigendian` true for a field
--   kept big-endian whatever the kernel's order, and `bitfields`, which `pack` and `unpack` skip and
--   which may be absent, each the `size` bytes at `offset` shifted right by `shift` and masked with
--   `mask`
-- @treturn codec a codec exposing `:pack`, `:unpack`, `:fieldsize`, `:view` and the `size` and `fields`
--   fields.
-- @raise "struct: derived format does not match the layout size (overlapping fields?)"
-- @within struct
return function(layout)
	local format, fields = build_format(layout)
	assert(packsize(format) == layout.size,
		"struct: derived format does not match the layout size (overlapping fields?)")
	return setmetatable({format = format, size = layout.size, layout = layout, fields = fields,
		readers = readers(layout)}, struct)
end

