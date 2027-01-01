--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--

---
-- The command line of a script that runs on the host's Lua: its messages and exit statuses, its
-- options, the count of its operands and the errors it raises. The script sets `command.name`, which
-- opens every message, and `command.usage`, which follows the message of a command line it cannot read.
-- @module crater.command
-- @usage
-- local command = require("crater.command")
--
-- command.name  = "greet"
-- command.usage = "usage: greet [--to=<whom>]"
--
-- local to      = {name = "to", valued = true}
-- local options = {["--"] = true, ["--to"] = to}
--
-- local function greet(parsed, ...)
-- 	if ... then command.misuse("takes no operand") end
-- 	print("hello, " .. (parsed.to or "world"))
-- end
--
-- local parsed = {}
-- local first = command.parse(parsed, options, 1)
-- command.run(greet, parsed, table.unpack(arg, first))

local MISUSE <const> = 2

local command = {}

local function store(parsed, option, value)
	if option.handler then
		command.run(option.handler, parsed, value)
	else
		parsed[option.name] = value or true
	end
end

---
-- Writes `<name>: <message>` on stderr.
-- @function command.report
-- @tparam string message
function command.report(message)
	io.stderr:write(command.name, ": ", message, "\n")
end

---
-- Reports a failure and exits with status 1.
-- @function command.fail
-- @tparam string message
function command.fail(message)
	command.report(message)
	os.exit(false)
end

---
-- Reports a wrong command line, writes the usage on stderr and exits with status 2.
-- @function command.misuse
-- @tparam string message
function command.misuse(message)
	command.report(message)
	io.stderr:write(command.usage, "\n")
	os.exit(MISUSE)
end

---
-- Reads the options of `arg`, from the index `first` up to the first operand: the first word that does not
-- open with a hyphen, or the word after `--`. A long option takes its value as `--name=value` or
-- `--name value`, a short one as `-n value`.
--
-- An option is a table with these fields:
--
-- * `valued`: true where the option takes a value.
-- * `name`: the field of `parsed` the option is stored in, which holds its value, or true where it takes none.
-- * `handler`: a function called as `handler(parsed, value)` in place of storing the option, `value` nil
--   where it takes none.
--
-- A wrong option ends the script as `command.misuse` does, with one of these messages:
--
-- * `unknown option <spelling>`, where `options` lacks the spelling.
-- * `<spelling> takes a value`, where the option needs a value and none follows.
-- * `<spelling> takes no value`, where a value is given to an option that takes none.
--
-- An error a handler raises ends the script as `command.run` does.
-- @function command.parse
-- @tparam table parsed the table the options are stored in
-- @tparam table options each spelling, as `-o` or `--output`, mapped to its option; `["--"] = true`
--   where `--` ends the options
-- @tparam integer first the index in `arg` of the first word to read
-- @treturn integer the index in `arg` of the first operand
function command.parse(parsed, options, first)
	local index = first
	while arg[index] ~= nil and arg[index]:sub(1, 1) == "-" do
		if arg[index] == "--" and options["--"] then
			return index + 1
		end
		local spelling, value = arg[index]:match("^(%-%-[^=]+)=(.*)$")
		spelling = spelling or arg[index]
		local option = options[spelling] or command.misuse("unknown option " .. spelling)
		if option.valued and value == nil then
			index = index + 1
			value = arg[index] or command.misuse(spelling .. " takes a value")
		elseif not option.valued and value ~= nil then
			command.misuse(spelling .. " takes no value")
		end
		store(parsed, option, value)
		index = index + 1
	end
	return index
end

---
-- Takes the one operand of a command line from `...`, the words that follow its options.
-- @function command.operand
-- @tparam string takes what opens the message, as `takes` or `stop takes`
-- @tparam string kind what the operand is, as `script`
-- @tparam string ... the operands
-- @treturn string the operand
-- @usage
-- -- with no operand, "<name>: stop takes a script"; with two, "<name>: stop takes nothing after the script"
-- local script = command.operand("stop takes", "script", ...)
function command.operand(takes, kind, value, ...)
	if value == nil then command.misuse(takes .. " a " .. kind) end
	if select("#", ...) > 0 then command.misuse(takes .. " nothing after the " .. kind) end
	return value
end

---
-- Calls `action`, and ends the script as `command.fail` does, with no traceback, where it raises.
-- @function command.run
-- @tparam function action
-- @param ... what `action` is called with
-- @return what `action` returns
function command.run(action, ...)
	local results = table.pack(pcall(action, ...))
	if not results[1] then
		command.fail(tostring(results[2]))
	end
	return table.unpack(results, 2, results.n)
end

return command

