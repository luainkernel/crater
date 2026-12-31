--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--

---
-- The words a script hands the host's shell.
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

return shell

