--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- Holds the modules of lib/ to their contract on the host's Lua, with no kernel module. The views here are made
-- over an empty table, so no case reads a field's value through one. The cases of command run sample.lua, a
-- command over it, as a process, but the one of what run returns. Prints KTAP and exits 1 when a case fails.
-- Usage: lua5.5 tests/lib/contract.lua

-- lib/ alone, so a module that requires a Lua module from outside lib/ does not load
package.path = arg[0]:gsub("[^/]*$", "../../lib/?.lua")

local class   = require("crater.class")
local command = require("crater.command")
local shell   = require("crater.shell")
local struct  = require("crater.struct")

local USAGE <const> = "usage: sample [<option>...] <word>\n"

local sample = arg[-1] .. " " .. shell.quote(arg[0]:gsub("[^/]*$", "sample.lua"))

-- a gap after flags, a signed field and a tail after sequence
local padded = {size = 16, fields = {
	{name = "flags", offset = 0, size = 1},
	{name = "port", offset = 2, size = 2},
	{name = "delta", offset = 4, size = 4, signed = true},
	{name = "sequence", offset = 8, size = 4},
}}

local network = {size = 6, fields = {
	{name = "version", offset = 0, size = 1},
	{name = "port", offset = 2, size = 2, bigendian = true},
	{name = "length", offset = 4, size = 2},
}}

local function sum(self)
	return self.x + self.y
end

local function base()
	return "base"
end

local function derived()
	return "derived"
end

local function close(self)
	self.closed = true
end

local function index(view, name)
	return view[name]
end

local function assign(view, name, value)
	view[name] = value
end

local function constructs()
	local given = {}
	assert(class(given) == given, "class(t) does not return the table it is given")
	assert(type(class{}.new) == "function", "class{} gives no table with new")
	assert(type(class().new) == "function", "class() gives no table with new")
	assert(class() ~= class(), "class() does not give a table of its own")
end

local function finds()
	local Point = class{sum = sum}
	local point = Point:new{x = 1, y = 2}
	assert(getmetatable(point) == Point, "new does not make the class the object's metatable")
	assert(point:sum() == 3, "an object does not find the method of its class")
end

local function inherits()
	local Base = class{kept = base, replaced = base}
	local Derived = Base:new()
	Derived.replaced = derived
	local object = Derived:new()
	assert(object:kept() == "base", "a class does not inherit the method of the one it was made from")
	assert(object:replaced() == "derived", "the method a class defines does not win over the one it inherits")
end

local function closes()
	local Closing = class{}
	Closing.close = close
	local object = Closing:new()
	Closing.close = nil -- new has already taken close into __close
	do
		local _ <close> = object
		assert(not object.closed, "close ran before the variable left its scope")
	end
	assert(object.closed, "close did not run as the variable left its scope")
end

local function roundtrips()
	local codec = struct(padded)
	local flags, port, delta, sequence = codec:unpack(codec:pack(1, 2, -3, 4))
	assert(flags == 1 and port == 2 and delta == -3 and sequence == 4, "unpack does not give back what pack took")
end

local function pads()
	local bytes = struct(padded):pack(1, 2, -3, 4)
	assert(bytes == string.pack("=I1xI2i4I4xxxx", 1, 2, -3, 4), "the padding between fields or up to size is lost")
end

local function sorts()
	local codec = struct{size = 6, fields = {
		{name = "hi", offset = 2, size = 4},
		{name = "lo", offset = 0, size = 2},
	}}
	assert(codec:pack(1, 2) == string.pack("=I2I4", 1, 2), "pack does not take the fields by offset")
	assert(codec.fields[1].name == "lo" and codec.fields[2].name == "hi", "fields are not in offset order")
end

local function swaps()
	local bytes = struct(network):pack(1, 0x1234, 0x5678)
	assert(bytes:sub(3, 4) == "\x12\x34", "the bigendian field is not packed big-endian")
	assert(bytes:sub(5, 6) == string.pack("=I2", 0x5678), "the field after the bigendian one is not in native order")
end

local function skips()
	local bitfields = struct{size = 6, fields = network.fields, bitfields = {
		{name = "n", offset = 0, size = 2, shift = 4, mask = 0xf},
	}}
	assert(bitfields.format == struct(network).format, "bitfields change the format")
end

local function measures()
	local codec = struct(padded)
	assert(codec:fieldsize("flags") == 1 and codec:fieldsize("sequence") == 4, "fieldsize does not give a field's width")
	assert(codec:fieldsize("missing") == nil, "fieldsize of a name the layout lacks is not nil")
end

local function advances()
	local codec = struct(padded)
	local flags, _, _, _, after = codec:unpack("xx" .. codec:pack(1, 2, -3, 4), 3)
	assert(codec.size == 16, "size is not the struct's size")
	assert(flags == 1 and after == 3 + 16, "unpack does not start at pos, or does not return the position past the struct")
end

local function overlaps()
	local passed, message = pcall(struct, {size = 4, fields = {
		{name = "x", offset = 0, size = 4},
		{name = "y", offset = 0, size = 4},
	}})
	assert(not passed and message:find("overlapping fields", 1, true), "overlapping fields do not raise")
end

local function lacks()
	local view = struct(padded):view({}, 0) -- the name is looked up before the data is read
	assert(not pcall(index, view, "missing"), "a view reads a name the layout lacks")
end

local function protects()
	local view = struct(padded):view({}, 0) -- an assignment reads nothing of the data
	local passed, message = pcall(assign, view, "flags", 1)
	assert(not passed and message:find("struct: a view is read-only", 1, true), "an assignment to a view does not raise")
end

-- runs sample.lua over words, a line of the shell, and holds it to a status and to what it writes on each stream
local function answers(words, status, printed, written, environment)
	local errors = os.tmpname()
	local pipe = io.popen(string.format("%s %s %s 2>%s", environment or "", sample, words, errors))
	local output = pipe:read("a")
	local _, _, exited = pipe:close()
	local file = io.open(errors)
	local message = file:read("a")
	file:close()
	os.remove(errors)
	assert(exited == status and output == printed and message == written,
		string.format("sample %s exited %d, printed %q and wrote %q", words, exited, output, message))
end

local function refuses(words, message, environment)
	answers(words, 2, "", "sample: " .. message .. "\n" .. USAGE, environment)
end

-- holds sample.lua to status 0 and to the line it prints: the values of --output, --strip, --level and --first,
-- each nil where the option is not given, then the word
local function prints(words, ...)
	answers(words, 0, table.concat({...}, "\t") .. "\n", "")
end

local function fails()
	answers("refuse", 1, "", "sample: refused\n")
end

local function reports()
	answers("report", 0, "nil\tnil\tnil\tnil\treport\n", "sample: one\nsample: two\n")
end

local function unknown()
	refuses("--other x", "unknown option --other")
	refuses("--other=x x", "unknown option --other")
	refuses("-s x", "unknown option -s")
	refuses("-o=a x", "unknown option -o=a")
	refuses("-", "unknown option -")
end

local function unvalued()
	refuses("--output", "--output takes a value")
	refuses("-o", "-o takes a value")
end

local function overvalued()
	refuses("--strip=yes x", "--strip takes no value")
	refuses("--strip= x", "--strip takes no value")
end

local function rejects()
	refuses("--level=high x", "high is not a level")
end

local function counts()
	refuses("", "takes a word")
	refuses("x y", "takes nothing after the word")
end

local function spells()
	prints("--output=a x", "a", "nil", "nil", "nil", "x")
	prints("--output a x", "a", "nil", "nil", "nil", "x")
	prints("-o a x", "a", "nil", "nil", "nil", "x")
	prints("--output= x", "", "nil", "nil", "nil", "x")
	prints("-o -a x", "-a", "nil", "nil", "nil", "x")
	prints("--strip x", "nil", "true", "nil", "nil", "x")
end

local function ends()
	prints("--strip -- -x", "nil", "true", "nil", "nil", "-x")
	prints("-- --strip", "nil", "nil", "nil", "nil", "--strip")
end

local function bares()
	refuses("-- x", "unknown option --", "SAMPLE_BARE=1")
end

local function handles()
	prints("--level 3 --first x", "nil", "nil", "3", "no value", "x")
end

local function raises()
	answers("raise", 1, "", "sample: it broke\n")
	answers("--raise x", 1, "", "sample: it broke\n")
end

local function raisesobject()
	answers("object", 1, "", "sample: an object broke it\n")
end

local function answer(message)
	return nil, message
end

local function returns()
	local value, message = command.run(answer, "refused")
	assert(value == nil and message == "refused", "command.run does not return what its action returns")
end

local function quotes()
	local word = "it's a 'word'\nwith $HOME, `id`, \"quotes\", \\ and ;"
	local pipe = io.popen("printf %s " .. shell.quote(word))
	local output = pipe:read("a")
	pipe:close()
	assert(output == word, string.format("the shell read %q for %q", output, word))
end

local function reads()
	local output = shell.read("echo word")
	assert(output == "word", string.format("shell.read answered %q", output))
end

local function keeps()
	local output = shell.read("echo one; echo two >&2; echo")
	assert(output == "one\ntwo\n", string.format("shell.read answered %q", output))
end

local function answersfailure()
	local output, message = shell.read("echo broken >&2; false\n")
	assert(output == nil and message == "broken", string.format("shell.read answered %s and %q", output, message))
end

local function unstarted()
	local line = "true" .. string.rep(" ", 1 << 22) -- past MAX_ARG_STRLEN, so sh cannot be executed
	local output, message = shell.read(line)
	assert(output == nil and type(message) == "string", "a command that cannot start is not nil and a message")
end

local cases = {
	{"class: class(t) returns t, and class{} and class() give a table with new", constructs},
	{"class: an object finds the methods of its class", finds},
	{"class: a class made with new from another inherits its methods, and one it defines wins", inherits},
	{"class: close, as it is at the call of new, runs as a <close> variable leaves its scope", closes},
	{"struct: pack and unpack give back the fields, a negative value among them", roundtrips},
	{"struct: the padding between fields and up to size is kept", pads},
	{"struct: fields listed out of order are packed by offset", sorts},
	{"struct: a bigendian field alone is packed big-endian", swaps},
	{"struct: bitfields leave the format as it is", skips},
	{"struct: fieldsize gives a field's width, and nil for a name the layout lacks", measures},
	{"struct: size is the struct's, and unpack starts at pos and returns the position past it", advances},
	{"struct: a view raises on a name the layout lacks", lacks},
	{"struct: overlapping fields raise", overlaps},
	{"struct: an assignment to a view raises", protects},
	{"command: a failure is a line under the command's name on stderr, with status 1", fails},
	{"command: report writes its line and lets the command go on", reports},
	{"command: an unknown option exits 2, with its line and the usage on stderr", unknown},
	{"command: an option with no value it needs exits 2", unvalued},
	{"command: a value given to an option that takes none exits 2", overvalued},
	{"command: a value a handler refuses exits 2", rejects},
	{"command: a missing operand, and one past it, exit 2", counts},
	{"command: a value is read as --name=value, --name value and -o value", spells},
	{"command: -- ends the options before an operand that opens with a hyphen", ends},
	{"command: -- is unknown where the options do not list it", bares},
	{"command: a handler is handed the value of its option, and nil where it takes none", handles},
	{"command: an error raised in a verb or in a handler prints with no traceback, status 1", raises},
	{"command: an error object that is not a string prints with no traceback", raisesobject},
	{"command: run returns what its action returns, a nil before a value among them", returns},
	{"shell: a quoted word that holds a quote reaches a command as it is", quotes},
	{"shell: read answers what a command prints, without its newline", reads},
	{"shell: read takes stderr too, and of several lines drops the last newline alone", keeps},
	{"shell: read answers nil and what a command that failed printed", answersfailure},
	{"shell: read answers nil and a message for a command that cannot start", unstarted},
}

local failed = false

print("KTAP version 1")
print("1.." .. #cases)
for number, case in ipairs(cases) do
	local name, run = table.unpack(case)
	local passed, message = pcall(run)
	if not passed then
		failed = true
		print("# " .. message:gsub("\n", "\n# "))
	end
	print(string.format("%s %d %s", passed and "ok" or "not ok", number, name))
end
os.exit(not failed)

