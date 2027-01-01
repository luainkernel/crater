--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- A command written over crater.command, which contract.lua runs as a process. It takes one word, calls the
-- function of `words` that the word names, if any, and, where that does not end it, prints the values of the
-- options and then the word. With SAMPLE_BARE set in the environment, `--` does not end its options.
-- Usage: lua5.5 tests/lib/sample.lua [<option>...] <word>

package.path = arg[0]:gsub("[^/]*$", "../../lib/?.lua")

local command = require("crater.command")

command.name  = "sample"
command.usage = "usage: sample [<option>...] <word>"

local function level(parsed, value)
	parsed.level = math.tointeger(value) or command.misuse(value .. " is not a level")
end

local function first(parsed, value)
	parsed.first = value or "no value"
end

local function raise()
	error("it broke", 0)
end

local function describe()
	return "an object broke it"
end

local strip  = {name = "strip"}
local output = {name = "output", valued = true}

local options = {
	["--"] = os.getenv("SAMPLE_BARE") == nil,
	["--strip"] = strip,
	["-o"] = output,
	["--output"] = output,
	["--level"] = {handler = level, valued = true},
	["--first"] = {handler = first},
	["--raise"] = {handler = raise},
}

local words = {raise = raise}

function words.object()
	error(setmetatable({}, {__tostring = describe}))
end

function words.refuse()
	command.fail("refused")
end

function words.report()
	command.report("one")
	command.report("two")
end

local function act(...)
	local word = command.operand("takes", "word", ...)
	local named = words[word]
	if named then named() end
	return word
end

local parsed = {}
local index = command.parse(parsed, options, 1)
local word = command.run(act, table.unpack(arg, index))
print(parsed.output, parsed.strip, parsed.level, parsed.first, word)

