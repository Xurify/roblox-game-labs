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
departed = resumed = None
events = []
bodies = 0
for log in args.folder.glob('*_Studio_*_last.log'):
    trace = []
    for line in log.read_text(encoding='utf8',errors='replace').splitlines():
        if '] LAB_MP Player2 ' in line and ' DISCONNECT ' in line:
            departed = line.split(' DISCONNECT ')[1].split()[0]
        if '] LAB_MP Player1 ' in line and ' DROP_DONE ' in line:
            resumed = line.split(' DROP_DONE ')[1].strip()
        if '] LAB_MP ' in line and ' CASES_DONE' in line:
            cases_done = True
        if '] LAB_MP ' in line and ' CASE body ' in line:
            bodies += 1
        if '] LAB_MP Player1 ' in line:
            words = line.split('] LAB_MP Player1 ',1)[1].split(' ',2)
            if len(words) == 3 and words[2].startswith('{'):
                events.append((words[1], json.loads(words[2])))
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
def individual(row):
    # Staggered boarding: two different kids delayed by 0.6 s each are not
    # one kid missing for 1.2 s. Track every id and every bench independently.
    values = {}
    for key in keys:
        value = row.get(key)
        if key in ('kids', 'crew', 'cards', 'things'):
            for data in filter(None, value.split(',')):
                ident = data.split('/', 1)[0]
                # Before the bus arrives and after it has left, each screen builds and
                # clears the kids at the roadside by itself. They count while it stands there.
                if key == 'kids' and row['phase'] != 'stop' and data == ident + '/-/-/-/-/-':
                    continue
                values[key + '.' + ident] = data
        elif key == 'lamps':
            for n, lamp in enumerate(value, 1):
                values[f'lamps.{n}'] = lamp
        else:
            values[key] = value
    return values
for player,trace in traces.items():
    for field,expected in {
        'seat': lambda row: row['driver'],
        'blocked': lambda row: not row['door'],
        'doorWant': lambda row: int(row['door'] or row['wave']),
    }.items():
        if field not in trace[0]:
            continue
        missing = None
        for row in trace:
            wrong = row[field] != expected(row)
            if wrong and missing is None:
                missing = row['t']
            if missing is not None and (not wrong or row is trace[-1]):
                if row['t'] - missing > 1:
                    fault(field, missing, f'player {player} sees wrong {field} for {row["t"]-missing:.2f}s')
                missing = None
for sample in sorted(a+b,key=lambda x:x['t']):
    t = sample['t']
    seen[sample['user']] = individual(sample)
    if t<start or len(seen)<2 or t>end:
        continue
    for key in sorted(seen[-1].keys() | seen[-2].keys() | since.keys()):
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
if resumed:
    if resumed != f'drop-{departed}':
        fault('departure',end,'missing real client departure')
    print('Observed', departed, 'disconnect and continued driving')
elif not args.partial and len(reports)!=2 and not cases_done:
    fault('ticket',end,'both clients must reach the shift report')
if cases_done:
    print("Observed disconnect and handoff")
    def got(name):
        return [d for topic,d in events if topic == name]
    lifts = got('lift')
    checks = {
        'returned inside after each join': bodies == 5,
        'one extinguisher': sum(d.get('item') == 'extinguisher' for d in got('carry')) == 1,
        'one mug': sum(d.get('item') == 'cocoa' for d in got('carry')) == 1,
        'foam': len(got('foam')) == 1,
        'single box': len(got('inbox')) == len(got('outbox')) == 1,
        'friend rescue': any(d.get('by') for d in got('curl')),
        'kid rescue': any(d.get('kid') for d in got('curl')),
        'sleeper handoff': len(lifts) == 2 and lifts[0]['id'] == lifts[1]['id']
            and lifts[0]['by'] != lifts[1]['by'] and any(d['how'] == 'door' for d in got('lay')),
    }
    for check,ok in checks.items():
        if not ok:
            fault(check, end, 'missing evidence')
if len(reports)==2:
    one,two = reports.values()
    print('trip',one['trip'],'home',len(one['home']),'coins',one['coins'],'lead',one['lead'])
    for key in one.keys()|two.keys():
        if one.get(key)!=two.get(key):
            fault('ticket.'+key,end,(one.get(key),two.get(key)))
print('Compared', ', '.join(keys), 'over %.1fs.' % (end-start),bad,'faults,',len(errors),'errors/warnings')
raise SystemExit(int(bool(errors or bad)))
