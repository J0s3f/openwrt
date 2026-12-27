"""Turn main.c into something that runs on a PC: prep.py main.c out.inc [extra defines]"""
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
def sub(pat, rep, n=1, flags=0):
    global s
    s, k = re.subn(pat, lambda m: rep, s, flags=flags)
    assert k >= n, pat
sub(r'#define KSEG1\(p\).*', '#define KSEG1(p) ((void *)(p))')
sub(r'#define PHYS\(p\).*', '#define PHYS(p) ((uint32_t)(uintptr_t)(p))')
sub(r'#define REG\(a\).*', '#define REG(a) (Reg(a))')
sub(r'#include "proto.h"', '')
# memset and memcpy of the firmware would replace those of the C library
sub(r'/\* gcc may emit calls to these \*/.*?(?=static inline uint32_t count)', '', flags=re.S)
sub(r'static inline uint32_t count\(void\)\n\{.*?\n\}', '', flags=re.S)
sub(r'asm volatile\([^;]*\);', ';')
sub(r'static uint32_t ram_size\(void\)\n\{.*?\n\}', 'static uint32_t ram_size(void) { return 0x800000; }', flags=re.S)
sub(r'static void flush_dcache\(uint32_t config1\)\n\{.*?\n\}', 'static void flush_dcache(uint32_t) {}', flags=re.S)
sub(r'__attribute__\(\(section\("\.dma"\), aligned\(32\)\)\)', '__attribute__((aligned(32)))')
sub(r'\bmain\b(?!\.c)', 'fw_main')
sub(r'(?<=for \(;;\) \{\n)(?=\t\tuint32_t t0 = count\(\);)', '\t\tsim_yield();\n')
if 'AHEAD' in s:
    s = '#define PID_IS_TID 1\n' + s
if 'S_MISFIT' in s:
    s = '#define HAS_MISFIT 1\n' + s
if 'S_PAUSEMAX' in s:
    s = '#define NEWFW 1\n' + s
open(sys.argv[2], 'w').write(s)
