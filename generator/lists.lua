--
-- SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- The lists of specs autogen.lua and generator/ldoc.lua generate from, read as one.

local lists = {}

--- Read specs.lua and then each list a project names.
-- @tparam string dir the directory of specs.lua
-- @tparam string ... the path of each list, a file that returns a table of the form of specs.lua's
-- @treturn {table,...} the specs of every list, in the order the lists were read
function lists.read(dir, ...)
	local specs = dofile(dir .. "/specs.lua")
	for _, path in ipairs({...}) do
		local list = dofile(path)
		table.move(list, 1, #list, #specs + 1, specs)
	end
	return specs
end

return lists

