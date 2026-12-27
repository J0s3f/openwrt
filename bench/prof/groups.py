# samples per task (driver, mac80211, TCP, ...)
import sys,re
exec(open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'flat.py')).read().split("c=collections.Counter()")[0])
R=[]; e=[a for a,m in sy if m=='_etext'][0]; R.append((min(a for a,m in sy if m=='_stext'),e))
for l in open(mods):
    x=l.split(); b=int(x[5],16); R.append((b,b+int(x[1])))
ok=lambda x:any(a<=x<b for a,b in R)
C={'do_idle':'idle','fe_poll':'eth receive/tx done','fe_start_xmit':'eth send','__dev_queue_xmit':'eth send (core)','rt2800eth_kick_queue':'driver send','rt2x00mac_tx':'driver send','ieee80211_tx_dequeue':'mac80211 Dequeue/Rate','ieee80211_subif_start_xmit':'mac80211 enqueue','ieee80211_wake_queue_by_reason':'mac80211 wake','_ieee80211_wake_txqs':'mac80211 wake','ieee80211_handle_wake_tx_queue':'mac80211 wake','ieee80211_tx_status_ext':'mac80211 Status','rt2x00lib_txdone':'driver status','rt2800_txdone':'driver status','rt2800eth_work_txdone':'driver status','rt2800eth_dma_done':'driver status','rt2800eth_poll':'driver NAPI','rt2x00lib_rxdone':'driver receive','ieee80211_rx_list':'mac80211 receive','tcp_write_xmit':'TCP send','tcp_v4_rcv':'TCP ACK','tcp_sendmsg':'TCP copy data','tcp_wfree':'TCP wfree','ip_rcv':'IP','ip_sublist_rcv':'IP','netif_receive_skb_list_internal':'core receive','netif_receive_skb':'core receive','rt2800eth_xmit':'driver send','rt2800eth_rx':'driver NAPI','rt2800eth_status':'driver NAPI','worker_thread':'Workqueue','process_scheduled_works':'Workqueue','net_rx_action':'NAPI core','handle_softirqs':'softirq core','net_tx_action':'softirq core','napi_complete_done':'NAPI core','skb_release_data':None}
n=0; ex=collections.Counter(); w=collections.Counter()
for l in sys.stdin:
    p=[int(x,16) for x in l.split()]
    if not p: continue
    n+=1; s=[f(x) for x in p if ok(x)]; s=[x.split(':')[-1].split('.')[0] for x in s]
    k=next((C[x] for x in s if C.get(x)),None); ex[k or 'other:'+(s[0] if s else 'user')]+=1; w[(k,s[0] if s else '')]+=1
print(n,'samples')
for k,v in ex.most_common(28):
    print('%5.1f%% %-28s %s'%(v*100/n,k,' '.join('%s %.1f'%(b,c*100/n) for (a,b),c in w.most_common(600) if a==k)[:170]))
