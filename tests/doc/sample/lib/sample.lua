--
-- SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--

--- A module of the sample project.
-- @module sample
local sample = {}

--- Adds one.
-- @tparam integer value
-- @treturn integer the value after it
function sample.increment(value)
	return value + 1
end

return sample

