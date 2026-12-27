// SPDX-License-Identifier: GPL-2.0-or-later
/* sampling profiler with a guessed call chain (every text address on the stack) */
#include <linux/hrtimer.h>
#include <linux/module.h>
#include <linux/proc_fs.h>
#include <linux/seq_file.h>
#include <linux/vmalloc.h>
#include <asm/irq_regs.h>
#define N 4000
#define D 150
static struct { unsigned long a[D]; } *b;
static unsigned int n; static struct hrtimer t;
static bool text(unsigned long x) { return x >= 0x80000000 && x < 0x90000000; }
static enum hrtimer_restart tick(struct hrtimer *h)
{
	struct pt_regs *r = get_irq_regs();
	if (n < N && r) {
		unsigned long sp = r->regs[29], e = (sp | (THREAD_SIZE - 1)) & ~3ul, *p = b[n].a; int i = 2;
		p[0] = r->cp0_epc; p[1] = r->regs[31];
		if (!user_mode(r) && sp >= 0x80000000 && sp < 0xa0000000)
			for (; sp < e && i < D; sp += 4) if (text(*(unsigned long *)sp) && !(*(unsigned long *)sp & 3)) p[i++] = *(unsigned long *)sp;
		n++;
	}
	hrtimer_forward_now(h, ns_to_ktime(997000));
	return n < N ? HRTIMER_RESTART : HRTIMER_NORESTART;
}
static int show(struct seq_file *m, void *v)
{
	unsigned int i = *(loff_t *)v, j;
	for (j = 0; j < D && b[i].a[j]; j++) seq_printf(m, "%lx ", b[i].a[j]);
	seq_putc(m, '\n'); return 0;
}
static void *st(struct seq_file *m, loff_t *p) { return *p < n ? p : NULL; }
static void *nx(struct seq_file *m, void *v, loff_t *p) { ++*p; return *p < n ? p : NULL; }
static void sp_(struct seq_file *m, void *v) { }
static const struct seq_operations ops = { .start = st, .next = nx, .stop = sp_, .show = show };
static int __init p_init(void)
{
	b = vzalloc(N * sizeof(*b)); if (!b) return -ENOMEM;
	proc_create_seq("epcprof", 0400, NULL, &ops);
	hrtimer_setup(&t, tick, CLOCK_MONOTONIC, HRTIMER_MODE_REL_HARD);
	hrtimer_start(&t, ms_to_ktime(1), HRTIMER_MODE_REL_HARD); return 0;
}
static void __exit p_exit(void) { hrtimer_cancel(&t); remove_proc_entry("epcprof", NULL); vfree(b); }
module_init(p_init); module_exit(p_exit); MODULE_DESCRIPTION("EPC profiler"); MODULE_LICENSE("GPL");
