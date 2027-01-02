"""Read-only dashboard metrics. Sample only while the System pane is visible."""
import json
import signal
import time
from pathlib import Path

signal.signal(signal.SIGPIPE, signal.SIG_DFL)

def read(path):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return ""

def snapshot():
    cores = []
    for line in read("/proc/stat").splitlines():
        if line.startswith("cpu") and line[3].isdigit():
            fields = list(map(int, line.split()[1:9]))
            cores.append((sum(fields), fields[3] + fields[4]))
    net = {}
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, counts = line.split(":", 1)
        vals = counts.split()
        if name.strip() != "lo":
            net[name.strip()] = (int(vals[0]), int(vals[8]))
    procs = {}
    for p in Path("/proc").glob("[0-9]*/stat"):
        fields = read(p).rpartition(") ")[2].split()
        if len(fields) > 12:
            procs[p.parent.name] = (int(fields[11]) + int(fields[12]), read(p.parent/"comm"))
    return cores,net,procs

old,previous,prior = snapshot()
while True:
    time.sleep(1)
    cores,net,procs = snapshot()
    load = [round(100*(1-(idle-b)/max(1,total-a))) for (total,idle),(a,b) in zip(cores,old)]
    ticks = max(1, sum(x[0]-y[0] for x,y in zip(cores,old)))
    apps = {}
    for pid,(value,name) in procs.items():
        if pid in prior and name:
            apps[name] = apps.get(name,0) + max(0,value-prior[pid][0])*100/ticks
    top = sorted(apps.items(),key=lambda pair:-pair[1])[:6]
    rate = [sum(max(0,pair[i]-previous.get(n,pair)[i]) for n,pair in net.items())/1024 for i in (0,1)]
    uptime = int(float(read("/proc/uptime").split()[0]))
    print(json.dumps(dict(cores=load,top=top,rate=rate,count=len(procs),uptime=f"{uptime//3600}h {uptime//60%60}m")),flush=True)
    old,previous,prior = cores,net,procs
