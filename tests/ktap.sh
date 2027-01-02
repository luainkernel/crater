#!/bin/bash
#
# SPDX-FileCopyrightText: (c) 2026-2027 Ring Zero Desenvolvimento de Software LTDA
# SPDX-License-Identifier: MIT OR GPL-2.0-only
#
# Holds helpers of lib.sh to what they print and the status a script ends with. Each case is a script
# that sources lib.sh in a shell of its own and is held to its whole standard output and status. This
# script does not source it, so no helper under test counts or prints a verdict. Needs no kernel module:
# dmesg, ip, bpftool, mountpoint, the CLI, the kernel's configuration, its BTF and the core's srcversion are
# stubbed, and a case reads a task's /proc files and a tracing instance's trace from a directory of its own.
# Prints KTAP and exits 1 if a case fails.
# Usage: bash tests/ktap.sh

lib=$(cd "$(dirname "$0")" && pwd)/lib.sh
count=0
failed=0
unset CLI CONFIG SRCVERSION SCRIPT TRIES

stubs='
dmesg() { echo "dmesg $*"; }
ip() { echo "ip $*"; }
bpftool() { echo "bpftool $*"; }
lunatik() { echo "lunatik $*"; }
zcat() { echo "$CONFIG"; }
cat() { [ "$1" = /sys/module/lunatik/srcversion ] && [ -n "$SRCVERSION" ] && echo "$SRCVERSION"; }
. "$0"'

# <case> <status> <script> <output>
holds() {
	local output status
	output=$(bash -c "$stubs
$3" "$lib")
	status=$?
	count=$((count+1))
	if [ "$status" = "$2" ] && [ "$output" = "$4" ]; then
		echo "ok $count $1"
	else
		failed=1
		printf 'status %s, output:\n%s\n' "$status" "$output" | sed 's/^/# /'
		echo "not ok $count $1"
	fi
}

echo "KTAP version 1"
echo "1..$(grep -c '^holds ' "$0")"

holds "a script whose case passes ends with status 0" 0 '
SRCVERSION=0123ABCD
ktap_header; ktap_plan 1; ktap_pass "a case"; ktap_totals' \
'KTAP version 1
# core: 0123ABCD
1..1
ok 1 a case
# Totals: pass:1 fail:0 skip:0'

holds "a script with a failed case ends with status 1" 1 '
ktap_header; ktap_plan 2; ktap_fail "first"; ktap_pass "second"; ktap_totals' \
'KTAP version 1
# core: not loaded
1..2
not ok 1 first
ok 2 second
# Totals: pass:1 fail:1 skip:0'

holds "a script whose case skips ends with status 0" 0 '
ktap_plan 1; ktap_skip "a case"; ktap_totals' \
'1..1
ok 1 a case # SKIP
# Totals: pass:0 fail:0 skip:1'

holds "comment marks each line, its spaces and backslashes kept" 0 '
comment "one
  two \n  "' \
'# one
#   two \n  '

holds "skip_script before a plan plans one case and skips it" 0 '
skip_script "no device"; echo "went on"' \
'KTAP version 1
# core: not loaded
1..1
ok 1 no device # SKIP
# Totals: pass:0 fail:0 skip:1'

holds "skip_script after a plan skips the cases not yet reported" 0 '
ktap_plan 3; ktap_pass "first"; skip_script "no device"; echo "went on"' \
'1..3
ok 1 first
ok 2 no device # SKIP
ok 3 no device # SKIP
# Totals: pass:1 fail:0 skip:2'

holds "fail reports, stops the script, calls cleanup and exits 1" 1 '
exec 2>&1
SCRIPT=tests/script
cleanup() { echo "cleanup"; }
ktap_plan 1; fail "the stimulus"; echo "went on"' \
'1..1
not ok 1 the stimulus
# FAIL: the stimulus
lunatik stop tests/script
cleanup
# Totals: pass:0 fail:1 skip:0'

holds "fail stops no script where SCRIPT names none" 1 '
exec 2>&1
fail "the stimulus"' \
'not ok 1 the stimulus
# FAIL: the stimulus
# Totals: pass:0 fail:1 skip:0'

holds "run_script goes on where the run prints nothing" 0 '
lunatik() { :; }
run_script tests/script; echo "status $?"' \
'status 0'

holds "run_script fails a script whose run prints an error, and ends it" 1 '
lunatik() { echo "lunatik $*" >&2; }
ktap_plan 1; run_script tests/script; echo "went on"' \
'1..1
not ok 1 Lua error in script
# lunatik run tests/script
# Totals: pass:0 fail:1 skip:0'

holds "served_case passes a command that succeeds" 0 '
served_case "a digest" echo "computed"; ktap_totals' \
'ok 1 a digest
# Totals: pass:1 fail:0 skip:0'

holds "served_case skips an algorithm the kernel does not serve" 0 '
unserved() { echo "digest: the kernel serves no sha512 here"; return 1; }
served_case "a digest" unserved; ktap_totals' \
'ok 1 a digest: the kernel serves no sha512 # SKIP
# Totals: pass:0 fail:0 skip:1'

holds "served_case fails any other failure and prints its output" 1 '
broken() { echo "digest mismatch"; return 1; }
served_case "a digest" broken; served_case "a quiet one" false; ktap_totals' \
'digest mismatch
not ok 1 a digest
not ok 2 a quiet one
# Totals: pass:0 fail:2 skip:0'

holds "awaited gives up after \$TRIES tries, 50 by default" 0 '
sleep() { :; }
reaches() { tries=$((tries+1)); [ $tries -ge $1 ]; }
tries=0; awaited reaches 2; echo "status $? after $tries"
tries=0; TRIES=3 awaited reaches 99; echo "status $? after $tries"
tries=0; awaited reaches 99; echo "status $? after $tries"' \
'status 0 after 2
status 1 after 3
status 1 after 50'

holds "lacks finds an option set neither y nor m" 0 '
CONFIG="CONFIG_BUILTIN=y
CONFIG_MODULE=m
# CONFIG_UNSET is not set"
for option in CONFIG_BUILTIN CONFIG_MODULE CONFIG_UNSET CONFIG_ABSENT; do lacks $option; echo "$option $?"; done
zcat() { return 1; }; cat() { [ "$1" = "/boot/config-$(uname -r)" ] && echo CONFIG_BUILTIN=y; }
lacks CONFIG_ABSENT; echo "from /boot $?"
cat() { return 1; }; lacks CONFIG_ABSENT; echo "no configuration $?"' \
'CONFIG_BUILTIN 1
CONFIG_MODULE 1
CONFIG_UNSET 0
CONFIG_ABSENT 0
from /boot 0
no configuration 1'

holds "lacking prints the first option the kernel lacks" 0 '
CONFIG="CONFIG_BUILTIN=y"
lacking CONFIG_BUILTIN CONFIG_FIRST CONFIG_SECOND; echo "status $?"
lacking CONFIG_BUILTIN; echo "status $?"' \
'CONFIG_FIRST
status 0
status 1'

holds "veth_add creates the pair and brings both ends up" 0 '
veth_add dev0 dev1; echo "status $?"
ip() { echo "ip $*"; return 1; }; veth_add dev0 dev1; echo "status $?"
ip() { echo "ip $*"; [ "$2 $3" != "set dev0" ]; }; veth_add dev0 dev1; echo "status $?"' \
'ip link add dev0 type veth peer name dev1
ip link set dev0 up
ip link set dev1 up
status 0
ip link add dev0 type veth peer name dev1
status 1
ip link add dev0 type veth peer name dev1
ip link set dev0 up
status 1'

holds "veth_del removes both ends, and is quiet where either is gone" 0 '
exec 2>&1
ip() { echo "ip $*"; echo "Cannot find device" >&2; return 1; }
veth_del dev0 dev1; echo "status $?"' \
'ip link del dev0
ip link del dev1
status 0'

holds "dev_progs prints the programs of the device, by XDP in each mode or by tcx" 0 '
exec 2>&1
bpftool() {
	echo "bpftool $*" >&2
	printf "%s\n" "xdp:" "dev0(5) generic id 41 driver id 42 offload id 43" "" \
		"tc:" "dev0(5) tcx/ingress pass prog_id 44 link_id 7" "" \
		"netfilter:" "	NFPROTO_INET NF_INET_LOCAL_IN prio 0  prog_id 99"
}
dev_progs dev0; echo "status $?"
bpftool() { printf "%s\n" "xdp:" "" "tc:" ""; }; dev_progs dev0; echo "status $?"' \
'bpftool net show dev dev0
41
42
43
44
status 0
status 1'

holds "bpf_reason names the first thing a BPF case lacks, and nothing where the host has all" 0 '
[() { test "$*" = "-r /sys/kernel/btf/vmlinux ]"; }
mountpoint() { test "$*" = "-q /sys/fs/bpf"; }; bpf_reason
[() { return 1; }; bpf_reason
mountpoint() { return 1; }; bpf_reason
unset -f bpftool; PATH=/dev/null; bpf_reason' \
'the kernel publishes no BTF
/sys/fs/bpf is not mounted
bpftool is not installed'

holds "bpf_residue prints the pin root and the program a run left, and nothing where it left none" 0 '
dev_progs() { test "$1" = dev0 && echo "$progs"; }
bpf_residue /nonexistent dev0
bpf_residue / dev0
progs=41; bpf_residue /nonexistent dev0
bpf_residue / dev0' \
'
 a pin root
 a program on dev0
 a pin root a program on dev0'

holds "ktap_refused passes a run that exited and said as expected, and left nothing" 0 '
ktap_refused "a case" 2 "no (device|peer)" 2 "error: no peer" ""; echo "status $?"; ktap_totals' \
'ok 1 a case
status 0
# Totals: pass:1 fail:0 skip:0'

holds "ktap_refused fails a run on its status, then its message, then what it left" 0 '
ktap_refused "its status" 1 "refused" 0 "started" " a pin root"; echo "status $?"
ktap_refused "its message" 1 "refused" 1 "usage:
 run" " a pin root"; echo "status $?"
ktap_refused "its residue" 1 "refused" 1 "refused" " a pin root a program on dev0"; echo "status $?"' \
'# the run exited 0, not 1
# started
not ok 1 its status
status 1
# the message does not match '\''refused'\''
# usage:
#  run
not ok 2 its message
status 1
# the run left a pin root a program on dev0
# refused
not ok 3 its residue
status 1'

# pid 2 is preempted under schedule, pid 3 sleeps under functions whose names contain it, and there is no pid 4
holds "asleep holds only for a task that sleeps under the function" 0 '
exec 2>&1
dir=$(mktemp -d)
grep() { command grep "$1" "$2" "$dir$3"; }
cat() { command cat "$dir$1"; }
task() { mkdir -p "$dir/proc/$1" && printf "[<0>] %s+0x8c/0x120\n" $2 > "$dir/proc/$1/stack" && echo $3 > "$dir/proc/$1/wchan"; }
task 1 schedule schedule
task 2 schedule 0
task 3 "io_schedule schedule_timeout" io_schedule
for pid in 1 2 3 4; do asleep $pid schedule; echo "$pid $?"; done
rm -r "$dir"' \
'1 0
2 1
3 1
4 2'

holds "kprobe_order prints the events of a group on one line, in the order they ran" 0 '
TRACING=$(mktemp -d)
mkdir -p "$TRACING/instances/group"
printf "%s\n" "# entries-in-buffer/entries-written: 3/3   #P:4" \
	"  cat-71 [000] d..2. 10.000001: opened: (device_open+0x0/0x90 [device])" \
	"  cat-71 [001] d..2. 10.000002: closed: (vfs_read+0x8c/0x90 <- device_read)" \
	"  cat-72 [000] d..2. 10.000003: opened: (device_open+0x0/0x90 [device])" > "$TRACING/instances/group/trace"
kprobe_order group; echo "status $?"
rm -r "$TRACING"' \
'opened closed opened
status 0'

exit $failed

