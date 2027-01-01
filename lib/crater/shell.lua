--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--

---
-- The words a script hands the host's shell, and what a command it runs prints.
-- @module crater.shell

local shell = {}

---
-- Quotes a word, so the shell hands it to the command as it is.
-- @function shell.quote
-- @tparam string word
-- @treturn string
-- @usage
-- local shell = require("crater.shell")
--
-- os.execute("ls -- " .. shell.quote(directory))
function shell.quote(word)
	return "'" .. word:gsub("'", "'\\''") .. "'"
end

---
-- Runs a command line and reads what it prints, on stderr too.
-- @function shell.read
-- @tparam string command
-- @treturn string|nil what it printed, without its last newline, or nil where it failed or could not start
-- @treturn string what it printed, where it failed, or why it could not start
-- @usage
-- local shell = require("crater.shell")
--
-- local listing = assert(shell.read("ls -- " .. shell.quote(directory)))
function shell.read(command)
	local pipe <close>, message = io.popen("exec 2>&1; " .. command, "r") -- 2>&1 after a list takes only its last command
	if not pipe then
		return nil, message
	end
	local output = pipe:read("a"):gsub("\n$", "")
	if not pipe:close() then
		return nil, output
	end
	return output
end

return shell

