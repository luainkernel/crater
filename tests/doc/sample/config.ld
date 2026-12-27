-- SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
-- SPDX-License-Identifier: MIT OR GPL-2.0-only

-- LDoc configuration of a project that mounts crater at crater/ and takes the style of its site from there
project = 'Sample'
description = 'A project whose site takes the style.'
title = 'Sample API Documentation'
file = {'./lib'}
dir = 'site'
format = 'discount'
style = './crater/doc/style'
template = './crater/doc/style'
topics = {'README.md', './guide/start.md', './guide/more.md'}
use_markdown_titles = true
vars = {
	github = 'https://github.com/example/sample',
	headline = {'A sample', 'of the style'},
	donate = 'index.html#support',
	showcase = 'lib/sample.lua',
	facts = {'A fact of its own'},
	areas = {
		{'counting', 'Counting', 'Counters.', {'^counter$'}, 'M5 12h14'},
		{'other', 'Other', 'Modules outside the areas above.', {}, 'M5 12h.01'},
	},
}
