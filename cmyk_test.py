import sys,os,io,time,platform
import pypdfium2 as pdfium
from PIL import Image,ImageDraw,ImageCms
from pypdf import PdfReader
D=sys.argv[1]
W,H=148*2+100*0.0572+6.4,216.4   # A5 100ページの表紙(mm)
pt=lambda mm:mm/25.4*72
# 見本の表紙(RGB)を作成
w,h=round(W/25.4*300),round(H/25.4*300)
im=Image.new('RGB',(w,h),(40,90,170)); d=ImageDraw.Draw(im)
cols=[(255,255,255),(0,0,0),(230,60,60),(250,200,40),(60,180,90),(255,120,180),(0,160,220),(128,128,128)]
for i,c in enumerate(cols): d.rectangle([100+i*380,300,430+i*380,900],fill=c)
src=os.path.join(D,'cover_rgb.pdf'); im.save(src,'PDF',resolution=300)
# 変換
prof=[p for p in (r'C:\Windows\System32\spool\drivers\color\RSWOP.icm','/System/Library/ColorSync/Profiles/Generic CMYK Profile.icc') if os.path.exists(p)]
print(platform.platform(),'profile',prof)
t=time.time()
page=pdfium.PdfDocument(src)[0]; pw,ph=page.get_size()
DPI=600
r=page.render(scale=DPI/72).to_pil().convert('RGB')
srgb=ImageCms.createProfile('sRGB')
c=ImageCms.profileToProfile(r,srgb,prof[0],renderingIntent=1,outputMode='CMYK',flags=ImageCms.Flags.BLACKPOINTCOMPENSATION)
out=os.path.join(D,'cover_cmyk.pdf'); c.save(out,'PDF',resolution=DPI,quality=95)
print('sec',round(time.time()-t,1),'MB',round(os.path.getsize(out)/1e6,2))
# 検査
pg=PdfReader(out).pages[0]; mb=pg.mediabox
print('mm',round(float(mb.width)/72*25.4,2),round(float(mb.height)/72*25.4,2),'target',round(W,2),H)
x=list(pg['/Resources']['/XObject'].values())[0].get_object()
print('cs',x['/ColorSpace'],x['/Width'],x['/Height'],'dpi',round(x['/Width']/(float(mb.width)/72)))
# 色差
b=pdfium.PdfDocument(out)[0].render(scale=1).to_pil().convert('RGB')
back=ImageCms.profileToProfile(c.resize((w//4,h//4)),prof[0],srgb,outputMode='RGB')
for i,col in enumerate(cols):
    q=((265+i*380)//4,150); s=72/300
    print(col,'印刷時の見込み',back.getpixel(q),'表示',b.getpixel((int((265+i*380)*s),int(600*s))))
inks=[sum(c.getpixel((int((265+i*380)*2),1200)))/255*100 for i in range(8)]
print('最大インク量%',round(max(inks)))
assert x['/ColorSpace']=='/DeviceCMYK' and abs(float(mb.width)/72*25.4-W)<0.3 and abs(float(mb.height)/72*25.4-H)<0.3
print('OK')
