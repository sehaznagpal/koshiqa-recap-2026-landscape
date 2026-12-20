from PIL import Image, ImageDraw
import re
body=open('torty.py').read()
PAL={'K':'#000000','G':'#AFDD03','D':'#488401','L':'#E4FA3B','C':'#FEF1AB','W':'#FEFEFE','Y':'#FECD09','O':'#F59001','B':'#953D00','R':'#FE6261'}
LCD={k:t for ks,t in zip(('K','DB','GOR','LCWY'),('#2B2B23','#5F5D4C','#A4A187','#D8D4BA')) for k in ks}
ROOT='/Users/sehaznagpal/Documents/coding /Koshiqa/recap 2026/assets/recap/'
W,H=29,52
def pose(off):
    g=[['.']*W for _ in range(H)]; n=[0]
    def layer(spans,outline=True):
        dx,dy=off.get(n[0],(0,0)); n[0]+=1; dy+=4; px={}
        for r,c,s in spans:
            for i,ch in enumerate(s):
                if ch!=' ': px[(r+dy,c+i+dx)]=ch
        if outline:
            for r,c in px:
                for a,b in ((r-1,c),(r+1,c),(r,c-1),(r,c+1)):
                    if (a,b) not in px and 0<=a<H and 0<=b<W: g[a][b]='K'
        for (r,c),ch in px.items():
            if 0<=r<H and 0<=c<W: g[r][c]=ch
    exec(body,{'layer':layer})
    return [''.join(r) for r in g]
UP=(0,1,3,6,7,8,9,10,11,12)
def upper(dx,dy): return {i:(dx,dy) for i in UP}
base=pose({})
walk=[base,pose({**upper(1,-1),2:(0,-1),4:(0,-3)}),pose({2:(0,-1)}),pose({**upper(-1,-1),2:(0,-1),5:(0,-3)})]
jump=pose({**upper(0,-4),2:(0,-5),4:(-1,-6),5:(1,-6),9:(0,-5),10:(0,-5)})
idle=[base,pose({11:(0,1),12:(0,1)})]
def rgb(h): return tuple(int(h[i:i+2],16) for i in (1,3,5))
def img(rows,pal,s):
    im=Image.new('RGBA',(len(rows[0]),len(rows)),(0,0,0,0))
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c!='.': im.putpixel((x,y),rgb(pal[c])+(255,))
    return im.resize((im.width*s,im.height*s),0)
def check():
    svg=open(ROOT+'recap_torty.svg').read(); col={v:k for k,v in PAL.items()}; g=[['.']*37 for _ in range(48)]
    for c,d in re.findall(r'fill="(#\w+)" d="([^"]+)"',svg):
        for x,y,w,h in re.findall(r'M(\d+) (\d+)h(\d+)v(\d+)',d):
            for j in range(int(h)):
                for i in range(int(w)): g[int(y)+j][int(x)+i]=col[c]
    diff=sum(g[y][x+4]!=base[y+4][x] for y in range(48) for x in range(W)); print('pixels differing from approved Torty:',diff)
def sheet():
    s=8; cw=(W+4)*s
    out=Image.new('RGB',(cw*5+40,(H*s+50)*2+20),(236,236,240)); d=ImageDraw.Draw(out)
    top=[(f'walk {i+1}',f,PAL) for i,f in enumerate(walk)]+[('jump (B)',jump,PAL)]
    bot=[(f'LCD walk {i+1}',f,LCD) for i,f in enumerate(walk)]+[('LCD idle 2 (C)',idle[1],LCD)]
    for j,row in enumerate((top,bot)):
        y=10+j*(H*s+50)
        for i,(name,f,p) in enumerate(row):
            d.text((20+i*cw,y),name,fill=(20,20,20),font_size=20)
            im=img(f,p,s); out.paste(im,(20+i*cw,y+30),im)
    out.save('sheet_torty.png')
