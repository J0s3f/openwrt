# patches rt2800eth.c: module parameters that turn VCO and gain calibration and the link tuner off
import sys
p=sys.argv[1]; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("static void rt2800eth_vco_calibration(struct rt2x00_dev *rt2x00dev)\n{","""static int t_vco = 1, t_gain = 1, t_tune = 1, t_log = 1;
module_param(t_vco, int, 0644); module_param(t_gain, int, 0644); module_param(t_tune, int, 0644); module_param(t_log, int, 0644);
static void rt2800eth_vco_calibration(struct rt2x00_dev *rt2x00dev);
static void t_vco_calibration(struct rt2x00_dev *d)
{
	struct rt2800eth *p = to_priv(d);

	if (t_vco)
		rt2800eth_vco_calibration(d);
	if (t_log)
		pr_info("CAL vco %d st %u n %u\\n", t_vco, p->ops_st, p->ops_n);
}
static void t_gain_calibration(struct rt2x00_dev *d)
{
	if (t_log)
		pr_info("CAL gain %d\\n", t_gain);
	if (t_gain)
		rt2800_gain_calibration(d);
}
static void t_link_tuner(struct rt2x00_dev *d, struct link_qual *q, const u32 count)
{
	if (t_vco == 2)
		rt2800eth_vco_calibration(d);
	if (t_tune)
		rt2800_link_tuner(d, q, count);
}
static void rt2800eth_vco_calibration(struct rt2x00_dev *rt2x00dev)
{""")
r(".link_tuner		= rt2800_link_tuner",".link_tuner		= t_link_tuner"); r(".gain_calibration	= rt2800_gain_calibration",".gain_calibration	= t_gain_calibration"); r(".vco_calibration	= rt2800eth_vco_calibration",".vco_calibration	= t_vco_calibration")
open(p,'w').write(s)
