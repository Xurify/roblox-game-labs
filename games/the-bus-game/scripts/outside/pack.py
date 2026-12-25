import json,base64,numpy as np
d=json.load(open('kids.json')); out={}
MERGE={'body':'body','leg':'leg','head':'head','iris':'head','eyes':'eyes','joy':'joy','cap':'cap','head_bowl':'bowl','head_light':'light'}
for i in (1,2,3): MERGE['head_water%d'%i]='water%d'%i; MERGE['head_top%d'%i]='top%d'%i
b=lambda a:base64.b64encode(a.tobytes()).decode()
total=0
for kind,k in d.items():
    groups={}
    for part in k['parts']:
        g=MERGE.get(part['group']); 
        if not g: continue
        if part['group']=='iris': g='eyes'
        p=np.array(part['p'],np.int32).reshape(-1,3); c=np.array(part['c'],np.int32).reshape(-1,3); f=np.array(part['f'],np.int64).reshape(-1,3)-1
        if g=='cap':
            gold=np.where(np.abs(c-np.array([243,199,102])).sum(1)<6)[0]
            f=f[(f<gold[0]).all(1)]
            navy=np.array([47,59,99]); rib=np.array([214,90,74])
            isrib=c[:,0]>c[:,2]
            sh=np.where(isrib,c[:,0]/214,c[:,2]/99)
            c=np.stack([np.clip(sh*128,0,255),np.where(isrib,255,0),np.zeros(len(c))],1).astype(np.int32)
        # normals, welded by place
        q=p.astype(float); n=np.cross(q[f[:,1]]-q[f[:,0]],q[f[:,2]]-q[f[:,0]])
        key=np.round(q/8).astype(np.int64); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel()
        acc=np.zeros((inv.max()+1,3))
        for j in range(3): np.add.at(acc,inv[f[:,j]],n)
        nn=acc[inv]; l=np.linalg.norm(nn,axis=1,keepdims=True); l[l==0]=1; nn=np.round(nn/l*127).astype(np.int8)
        used=np.unique(f); re=np.zeros(len(p),np.int64); re[used]=np.arange(len(used))
        groups.setdefault(g,[]).append((p[used],nn[used],c[used],re[f]))
    o={}
    for g,l in groups.items():
        off=0;F=[]
        for p,n,c,f in l: F.append(f+off); off+=len(p)
        P=np.concatenate([x[0] for x in l]).astype(np.int16);N=np.concatenate([x[1] for x in l]);C=np.concatenate([x[2] for x in l]).astype(np.uint8);F=np.concatenate(F).astype(np.uint16)
        assert off<65536; total+=len(F)
        o[g]=[b(P),b(N),b(C),b(F)]
    out[kind]={'head':k['head'],'g':o}
open('models.js','w').write('window.MODELS='+json.dumps(out,separators=(',',':'))+';\n')
print(total,'tris',{k:list(v['g']) for k,v in out.items()})
