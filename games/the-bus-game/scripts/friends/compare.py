"""Compare what two Ride clients actually applied on the same server clock."""
from pathlib import Path
import argparse
import json

parser = argparse.ArgumentParser()
parser.add_argument('folder', type=Path)
parser.add_argument('--partial', action='store_true', help='exercise only, no shift report expected')
args = parser.parse_args()
traces = {}
reports = {}
errors = []
startup = 0
cases_done = False
for log in args.folder.glob('*_Studio_*_last.log'):
    trace = []
    for line in log.read_text(encoding='utf8',errors='replace').splitlines():
        if '] LAB_MP ' in line and ' CASES_DONE' in line:
            cases_done = True
        if '] LAB_SYNC ' in line:
            trace.append(json.loads(line.split('] LAB_SYNC ',1)[1]))
        if '] LAB_MP ' in line and ' ticket {' in line:
            reports[log.name] = json.loads(line.split(' ticket ',1)[1])
        if 'Error [FLog::Creator' in line or 'Warning [FLog::Creator' in line:
            if '[Roblox][' in line or 'StyleRule' in line or ('Player:Move called' in line and not trace):
                startup += 1
            else:
                errors.append(line[:250])
    if trace:
        traces[trace[0]['user']] = trace
        print(log.name, trace[0]['user'], len(trace), 'samples, %.1fs' % (trace[-1]['t']-trace[0]['t']))
for error in errors[:5]:
    print(error)
if startup:
    print(startup, 'Studio/CoreScript diagnostics retained in logs')
if len(traces)!=2:
    raise SystemExit('Need both player traces')
a,b = traces[-1],traces[-2]
start = max(a[0]['t'], b[0]['t'])
end = min(a[-1]['t'], b[-1]['t'])
bad = 0
def fault(key, t, detail):
    global bad
    bad += 1
    if bad<=16:
        print('FAIL +%.2fs' % (t-start), key, detail)

# Walk both change streams, comparing the most recent observation from each client.
# Small continuous differences in lead are normal between Drive samples.
seen = {}
since = {}
keys = sorted(set(a[0]) - {'user','t','at'})
for player,trace in traces.items():
    missing = None
    for row in trace:
        if 'seat' not in row:
            break
        if row['driver'] != row['seat'] and missing is None:
            missing = row['t']
        if missing is not None and (row['driver'] == row['seat'] or row is trace[-1]):
            if row['t'] - missing > 1:
                fault('seat', missing, f'player {player} sees wheel without matching weld for {row["t"]-missing:.2f}s')
            missing = None
for sample in sorted(a+b,key=lambda x:x['t']):
    t = sample['t']
    seen[sample['user']] = sample
    if t<start or len(seen)<2 or t>end:
        continue
    for key in keys:
        x,y = seen[-1].get(key),seen[-2].get(key)
        diff = abs(x-y)>1 if key=='lead' else x!=y
        if diff:
            since.setdefault(key,(t,x,y))
        if key in since and (not diff or t==end):
            first,left,right = since.pop(key)
            if t-first>1:
                fault(key, first, f'{t-first:.2f}s {left!r} vs {right!r}')
if end-start < 5:
    fault('overlap',start,'less than 5s')
if not args.partial and len(reports)!=2 and not cases_done:
    fault('ticket',end,'both clients must reach the shift report')
if cases_done:
    print("Observed disconnect and handoff")
if len(reports)==2:
    one,two = reports.values()
    print('trip',one['trip'],'home',len(one['home']),'coins',one['coins'],'lead',one['lead'])
    for key in one.keys()|two.keys():
        if one.get(key)!=two.get(key):
            fault('ticket.'+key,end,(one.get(key),two.get(key)))
print('Compared', ', '.join(keys), 'over %.1fs.' % (end-start),bad,'faults,',len(errors),'errors/warnings')
raise SystemExit(int(bool(errors or bad)))
