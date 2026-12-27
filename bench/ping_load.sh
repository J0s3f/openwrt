# runs on the router: delay to the client without and with load
p() { ping -c 60 -i 0.05 192.168.77.109 | awk -F'time=' '/time=/{split($2,a," "); v=a[1]+0; n++; s+=v; x[n]=v} END{for(i=1;i<=n;i++)for(j=i+1;j<=n;j++)if(x[j]<x[i]){t=x[i];x[i]=x[j];x[j]=t} printf "%d answers, smallest %.1f, median %.1f, 90%% %.1f, largest %.1f ms\n",n,x[1],x[int(n/2)],x[int(n*.9)],x[n]}'; }
echo "without load: $(p)"; sleep 1; echo "without load: $(p)"; (/tmp/fw/tcpi > /tmp/tcpi.txt 2>&1 &); sleep 7; for i in 1 2 3; do echo "with load: $(p)"; done; sleep 8; cut -c1-150 /tmp/tcpi.txt | awk 'NR%2==0'
