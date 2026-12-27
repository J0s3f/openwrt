#!/usr/bin/env python3
"""TEST ONLY: runs the real TX functions of rt2800eth.c in user space.

    python3 model.py DIR [ROUNDS]        DIR has rt2800eth.c and rt2800eth.h

The functions are cut out of the driver and compiled with small stand-ins for sk_buff, rt2x00 and the link
(model.h). The link can be busy, hold packets back, let later ones pass and free sent packets late. The chip
can lose results. At each completion the stand-in for mac80211 overwrites the whole buffer of the frame.
Checked: every packet leaves the link with the bytes it was submitted with, the chip puts together exactly
the frame that mac80211 gave, and every frame comes back exactly once and unchanged.
"""
import os, re, subprocess, sys, tempfile
src = open(sys.argv[1] + '/rt2800eth.c').read()
here = os.path.dirname(os.path.abspath(__file__))
rounds = sys.argv[2] if len(sys.argv) > 2 else '300'

def func(name):
    m = re.search(r'^static [^;{}=]*?\b%s\([^;{]*?\)\n\{.*?^\}\n' % name, src, re.M | re.S)
    assert m, name
    return m.group(0)

head = src[src.index('#define WMAC_BASE'):src.index('static bool modparam_nohwcrypt')]
names = ['to_priv', 'rt2800eth_ring_queue', 'rt2800eth_xmit', 'rt2800eth_header', 'rt2800eth_alloc',
         'rt2800eth_send_short', 'rt2800eth_send_entry', 'rt2800eth_forget_start', 'rt2800eth_kick_queue',
         'rt2800eth_take_back', 'rt2800eth_txdone_unknown', 'rt2800eth_txdone_result', 'rt2800eth_txdone',
         'rt2800eth_drop_frames']
body = '#include "model.h"\n#include "rt2800eth.h"\n' + head + '\n'.join(func(n) for n in names) + '\n#include "model_main.h"\n'
with tempfile.TemporaryDirectory() as t:
    open(t + '/m.c', 'w').write(body)
    cc = ['gcc', '-g', '-O1', '-std=gnu11', '-fsanitize=address,undefined', '-fno-sanitize=alignment', '-Wall', '-Wno-unused-function',
          '-Wno-unused-variable', '-I', here, '-I', sys.argv[1], '-o', t + '/m', t + '/m.c']
    subprocess.run(cc, check=True)
    if os.environ.get('KEEP'):
        subprocess.run(['cp', t + '/m', t + '/m.c', os.environ['KEEP']])
    sys.exit(subprocess.run([t + '/m', rounds]).returncode)
