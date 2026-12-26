import sys,os
from PIL import Image
d,ids,cols,out=sys.argv[1],sys.argv[2].split(','),int(sys.argv[3]),sys.argv[4]
if ids==['all']: ids=[f[4:6] for f in sorted(os.listdir(d))]
w,h=(2000//cols),int(2000//cols*840/690)
im=Image.new('RGB',(cols*w,-(-len(ids)//cols)*h),'#F3E7D2')
for n,i in enumerate(ids):
    a=Image.open(f'{d}/kid_{i}.png').convert('RGBA').resize((w,h),Image.LANCZOS); im.paste(a,((n%cols)*w,(n//cols)*h),a)
im.save(out,quality=88)
