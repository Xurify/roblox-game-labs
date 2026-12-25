import json,re,os,html
from PIL import Image
W=dict(re.findall(r'^\s*((?:kid|fam|plc)_\w+|lantern) = "([^"]*)"',open('land/src/shared/Words.luau',encoding='utf8').read(),re.M))
info=json.loads(open('land.js',encoding='utf8').read()[12:])['info']
# one look for families whose drawing styles were approved
order=['nolan','bates','dunn','sato','pryor','gomez','tanner','okafor','linden','varga','mercer','hollis','reyes','lund','marlow']
cap=['Big, fast crayon. Never fits the page','Careful pencil, every detail','Felt pens, hearts on everything','Small, down in one corner','Chalk on dark paper. Always night','The oldest. Uses a ruler','Too much water in the paint','Finger paint, dot by dot','The youngest. The bus has legs','Everything is under water','Everything comes out round','One blue pen, curls everywhere','Cut out and glued on','A comic. The bus always flies','Starts over and crosses things out']
sheet=Image.open('../drawings/styles.png').convert('RGB')
for i,n in enumerate(order):
    x,y=30+(i%5)*352,20+(i//5)*400
    sheet.crop((x,y,x+332,y+292)).save(f'site/drawings/{n}.jpg',quality=88)
note={'kid_01':'Acts like the boss and carries a flashlight that never works.','kid_02':'Quiet. Walks towards every bright light.','kid_34':'Has never seen dry land. Stares at trees and bicycles.'}
fams={}
W.update(kid_53='Nika',kid_54='Tavi',kid_55='Bo',kid_56='Lana',fam_16='Kyuti family')
for i,n in enumerate(['shark']*3+['hare']): info.append(dict(id=f'kid_{53+i}',kind=n,home='fam_16',number=66,colour='E0655F',wet=True))
note.update(kid_53='Calm and brave. Sits with kids who are scared.',kid_54='Shy. Hides behind his bag.',kid_55='The smallest. Hiccups bubbles.',kid_56="Nika's sister. Wears a bowl of air at home.")
for k in info:
    k['name']=W[k['id']]; pic=(f"out_sharks/{k['id']}.png" if k["id"]>"kid_52" else f"out_stand/{k['id']}.png"); k['pic']=os.path.exists(pic)
    if k['pic']: Image.open(pic).convert('RGBA').resize((345,420),Image.LANCZOS).save(f"site/kids/{k['id']}.webp",quality=88)
    k['place']='Under water' if k['home']=='fam_16' else W.get({f:h for f,h in re.findall(r'(\w+) = \{ place = "(plc_\d+)"',open('land/src/shared/Town.luau').read())}[k['home']])
    k['note']=note.get(k['id'],'')
    fams.setdefault(k['home'],[]).append(k)
data=[]
for f in ['lantern']+[f'fam_{i:02d}' for i in range(1,17)]:
    ks=fams[f]; d={'id':f,'name':'Lantern House' if f=='lantern' else W[f],'kind':'' if f=='lantern' else ks[0]['kind'],'place':'Kids of many families live here' if f=='lantern' else ks[0]['place'],'n':ks[0]['number'],'c':'#'+ks[0]['colour'],'wet':bool(ks[0].get('wet')),'kids':[{'id':k['id'],'name':k['name'],'kind':k['kind'],'pic':k['pic'],'note':k['note']} for k in ks]}
    if f not in('lantern','fam_16'): i=int(f[4:])-1; d['draw']=order[i]; d['cap']=cap[i]; assert W[f].lower().startswith(order[i])
    data.append(d)
json.dump(data,open('data.json','w'),indent=1)
# class photo
kids=[k for k in info if k['pic']]
rows=[kids[i::3] for i in range(3)]; P=lambda i:f'out_sharks/{i}.png' if i>'kid_52' else f'out_stand/{i}.png'
im=Image.new('RGBA',(2400,900),(0,0,0,0))
for r,row in enumerate(rows):
    w,h=250,305
    step=(2400-w-60)/(len(row)-1)
    for i,k in enumerate(row):
        a=Image.open(P(k['id'])).convert('RGBA').resize((w,h),Image.LANCZOS); im.alpha_composite(a,(int(30+i*step),40+r*265))
im.save('site/class.webp',quality=86)
n=len(info); p=len(kids); print(n,p,[ (d['name'],d['n'],len(d['kids'])) for d in data])
