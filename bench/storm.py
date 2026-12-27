# storms of retries in the logs of two ESP32
import sys
for p in ('ttyACM0','ttyUSB0'):
    R=[list(map(int,l.split())) for l in open('bench/reg/raw-%s.txt'%p) if l[:1].isdigit() and len(l.split())==9]
    B=[[r[0]]+[sum(x[i] for x in R[k:k+2]) for i in range(1,9)] for k,r in enumerate(R) if k%2==0]
    print(p,len(R),'sum bcn apd apr apc cld clr clc oth',[sum(r[i] for r in R) for i in range(1,9)])
    # storms: many retries from the AP
    S=[b for b in B if b[3]>=4 and b[3]>=.8*b[2]]
    N=[b for b in B if b[2]>=8 and b[3]<.3*b[2]]
    for n,L in (('storm',S),('normal',N)):
        if L: print(' %-7s %4d window per 50 ms: AP data %.1f retries %.1f | client data %.1f BA/ACK %.1f | AP-ACK %.1f'%(n,len(L),*[sum(b[i] for b in L)/len(L) for i in (2,3,5,7,4)]))
    z=[b for b in B if S and S[len(S)//2][0]-400<=b[0]<=S[len(S)//2][0]+500]
    print(' ms: AP(retries)/Laptop-BA ',' '.join('%d:%d(%d)/%d'%(b[0],b[2],b[3],b[7]) for b in z))
