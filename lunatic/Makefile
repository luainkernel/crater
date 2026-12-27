#
# SPDX-FileCopyrightText: (c) 2026 Ring Zero Desenvolvimento de Software LTDA
# SPDX-License-Identifier: MIT OR GPL-2.0-only
#

# Builds lunatic, the host's compiler of bytecode for the kernel's Lua: luac with _KERNEL.
# Include this file after the project's first target.

# the binary to build
LUNATIC ?= bin/lunatic
# the directories of the lua and luac forks
LUNATIC_LUA ?= lua
LUNATIC_LUAC ?= luac

HOSTCC ?= cc
LUNATIC_CORE := lapi lcode lctype ldebug ldo ldump lfunc lgc llex lmem lobject lopcodes \
	lparser lstate lstring ltable ltm lundump lvm lzio lauxlib
LUNATIC_SRCS := ${LUNATIC_LUAC}/luac.c $(addprefix ${LUNATIC_LUA}/,$(addsuffix .c,$(LUNATIC_CORE)))
# also for a host program that reads lunatic's bytecode
LUNATIC_CFLAGS := -std=gnu99 -O2 -Wall -D_KERNEL -DLUA_USE_LINUX -I${LUNATIC_LUA}

${LUNATIC}: ${LUNATIC_SRCS} $(wildcard ${LUNATIC_LUA}/*.h)
	mkdir -p ${@D}
	${HOSTCC} ${LUNATIC_CFLAGS} -o $@ ${LUNATIC_SRCS}

