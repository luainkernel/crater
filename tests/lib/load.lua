--
-- SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--
-- Loads the modules of lib/ on the host's Lua, each by the name a script requires it by, and calls them as a
-- script does. Prints KTAP and exits 1 when a case fails.
-- Usage: lua5.5 tests/lib/load.lua

-- lib/ alone, so a module that requires a Lua module from outside lib/ does not load
package.path = arg[0]:gsub("[^/]*$", "../../lib/?.lua")

local cases = {}

function cases.class()
	local class = require("class")
	local Point = class{}
	local point = Point:new{x = 1}
	assert(getmetatable(point) == Point and point.x == 1, "new does not make an object of the class")
end

function cases.struct()
	local struct = require("struct")
	local codec = struct{size = 4, fields = {{name = "id", offset = 0, size = 4}}}
	assert(codec:unpack(codec:pack(7)) == 7, "unpack does not give back what pack took")
end

local modules = {"class", "struct"}
local failed = false

print("KTAP version 1")
print("1.." .. #modules)
for number, module in ipairs(modules) do
	local passed, message = pcall(cases[module])
	if not passed then
		failed = true
		print("# " .. message:gsub("\n", "\n# "))
	end
	print(("%s %d %s: loads on the host's Lua and answers its call"):format(passed and "ok" or "not ok", number, module))
end
os.exit(not failed)

