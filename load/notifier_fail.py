# patches rt2800eth.c: the registration of the netdevice notifier fails on purpose
import sys
p=sys.argv[1]; s=open(p).read()
a="	ret = register_netdevice_notifier(&p->ndev_nb);\n"
assert s.count(a)==1
s=s.replace(a,"	ret = t_nofail ? register_netdevice_notifier(&p->ndev_nb) : -ENOMEM;\n")
b="static int rt2800eth_probe(struct platform_device *pdev)\n"; assert s.count(b)==1
s=s.replace(b,"static int t_nofail = 1;\nmodule_param(t_nofail, int, 0644);\n"+b)
open(p,'w').write(s)
