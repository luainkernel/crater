--
-- SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only
--

--- A class of the sample project.
-- @classmod counter
local counter = {}

--- Counts one more.
function counter:count()
	self.total = self.total + 1
end

return counter

