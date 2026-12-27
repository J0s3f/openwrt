#!/usr/bin/env python3
"""Simulated RT3352. fakechip.py BOOTIF LANIF DIR MODE SECONDS
DIR/gpio is the reset line, DIR/vlan ('boot'/'run') says which VLAN the port is in."""
import json, random, select, socket, struct, sys, time
bif, lif, d, mode, secs = sys.argv[1:5] + [float(sys.argv[5])]
MAGIC = 0x18142880; H = struct.Struct('<IHHHHHHHHiII')
MAC = bytes.fromhex('0200000000b0'); ROM = bytes.fromhex('000c43335200'); EVIL = bytes.fromhex('020000000066')
def mk(n):
    s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0xffff)); s.bind((n, 0xffff)); return s
S = {'boot': mk(bif), 'run': mk(lif)}
rd = lambda n: open(f'{d}/{n}').read().strip()
def tx(t, i, data=b'', seq=0, src=ROM, port=None):
    S[port or rd('vlan')].send((b'\xff'*6+src+b'\xff\xff'+H.pack(MAGIC,t,i,len(data),seq,0,0,0,0,0,0,0)+data).ljust(60, b'\0'))
random.seed(3); lossy = mode == 'lossy'
r = dict(boots=0, ups=0, cmds=[], prof=0, fw=0, order_errors=0)
st = 'reset'; prof = []; fw = []; nxt = 0; hb = 0; end = time.time() + secs
while time.time() < end:
    if rd('gpio') != '1': st = 'reset'
    elif st == 'reset' and mode != 'dead':
        st = 'rom'; prof = []; fw = []; r['boots'] += 1; nxt = 0
    now = time.time()
    if now >= nxt:
        nxt = now + .2
        if st == 'rom' and not prof: tx(0x8001, 1)
        if st == 'up' and not (mode == 'hbloss' and r['ups'] == 1 and hb > 5):
            tx(0x8005, 4, src=MAC); hb += 1
        if mode == 'spoof' and st == 'up':
            tx(0x8001, 1, src=EVIL, port='run'); tx(0x8009, 0, b'02:00:00:00:00:66\0', src=EVIL, port='run')
            S['run'].send(b'\xff'*6 + MAC + b'\xff\xff' + H.pack(MAGIC,0x8005,0,9999,0,0,0,0,0,0,0,0))
    for s in select.select(list(S.values()), [], [], .02)[0]:
        f = s.recv(4096)
        if len(f) < 46 or f[14:18] != struct.pack('<I', MAGIC) or s is not S[rd('vlan')]: continue
        _, t, i, l, seq, *_ = H.unpack(f[14:46]); data = f[46:46+l]
        if t == 7 and st == 'up':
            n = struct.unpack('<H', data[:2])[0]; r['cmds'].append(data[4:4+n].decode())
        if t != 1 or st != 'rom': continue
        if lossy and i in (2, 3) and random.random() < .15: continue
        if i in (2, 3):
            lst = prof if i == 2 else fw
            if seq == len(lst): lst.append(data)
            elif seq > len(lst): r['order_errors'] += 1
            echo = b'X' + data[1:] if mode == 'corrupt' and i == 3 and seq == 5 and r['boots'] == 1 else data
            if lossy and random.random() < .15: continue
            tx(0x8001, i, echo, seq)
            if lossy and random.random() < .1: tx(0x8001, i, echo, seq)
        elif i == 4:
            tx(0x8001, 4); time.sleep(.2)
            open(d+'/prof.out', 'wb').write(b''.join(prof)); open(d+'/fw.out', 'wb').write(b''.join(fw))
            r['prof'], r['fw'] = len(prof), len(fw)
            tx(0x8009, 0, b'02:00:00:00:00:b0\0', src=MAC); st = 'up'; r['ups'] += 1; hb = 0
json.dump(r, open(d+'/result.json', 'w'))
