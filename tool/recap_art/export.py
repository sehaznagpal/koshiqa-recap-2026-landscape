"""Writes every SVG in assets/recap. Run from the project root: python3 tool/recap_art/export.py"""
import os, random
here='tool/recap_art/'
src=open(here+'frames.py').read().replace("open('torty.py')","open(here+'torty.py')")
exec(src.split('def check')[0])
exec(open(here+'props.py').read().split('def console')[0].replace("exec(open('frames.py').read())",''))
OUT='assets/recap/'
for f in os.listdir(OUT): os.remove(OUT+f)
def rects(name,w,h,rs):
    runs=[]
    for x,y,rw,rh,c in rs:
        d=f'M{x} {y}h{rw}v{rh}h-{rw}z'
        if runs and runs[-1][0]==c: runs[-1][1].append(d)
        else: runs.append((c,[d]))
    open(f'{OUT}recap_{name}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" shape-rendering="crispEdges">'+''.join(f'<path fill="{c}" d="{"".join(d)}"/>' for c,d in runs)+'</svg>\n')
def grid(name,rows,pal):
    rs=[]
    for y,r in enumerate(rows):
        x=0
        while x<len(r):
            e=x
            while e<len(r) and r[e]==r[x]: e+=1
            if r[x]!='.': rs.append((x,y,e-x,1,pal[r[x]]))
            x=e
    rects(name,len(rows[0]),len(rows),rs)
for i,f in enumerate(walk):
    grid(f'torty_walk{i+1}',f,PAL); grid(f'torty_lcd_walk{i+1}',f,LCD)
grid('torty_jump',jump,PAL); grid('torty_lcd_idle',idle[1],LCD)
grid('torty_portrait',[r[3:26] for r in base[3:23]],PAL)
for t in TIERS: grid(f'sneaker_{t}',sneaker,spal(t))
slot=[''.join('K' if c!='.' and any(0<=y+a<len(sneaker) and 0<=x+b<len(sneaker[0]) and sneaker[y+a][x+b]=='.' for a,b in((1,0),(-1,0),(0,1),(0,-1))) and (x+y)%3 else '.' for x,c in enumerate(r)) for y,r in enumerate(sneaker)]
grid('sticker_slot',[''.join(('K' if (x+y)%3==0 else 'F') if c!='.' and any(0<=y+a<len(sneaker) and 0<=x+b<len(sneaker[0]) and sneaker[y+a][x+b]=='.' for a,b in((1,0),(-1,0),(0,1),(0,-1))) else ('F' if c!='.' else '.') for x,c in enumerate(r)) for y,r in enumerate(sneaker)],{'K':'#F3F7FE','F':'#1B2F86'})
grid('sparkle',['...O...','...L...','..LWL..','OLWWWLO','..LWL..','...L...','...O...'],{'O':'#F59001','L':'#E4FA3B','W':'#FEFEFE'})
grid('footprint',['K.K.K','.....','.KKK.','KKKKK','.KKK.'],{'K':'#6E452C'})
grid('footprint_lcd',['K.K.K','.....','.KKK.','KKKKK','.KKK.'],{'K':'#A4A187'})
grid('cloud',['.......WWWWW........','....WWWWWWWWWW......','...WWWWWWWWWWWWWW...','.WWWWWWWWWWWWWWWWW..','WWWWWWWWWWWWWWWWWWWW','CCCCCCCCCCCCCCCCCCCC'],{'W':'#FFF6E9','C':'#F6D9C8'})
grid('cloud_night',['.......WWWWW........','....WWWWWWWWWW......','...WWWWWWWWWWWWWW...','.WWWWWWWWWWWWWWWWW..','WWWWWWWWWWWWWWWWWWWW','CCCCCCCCCCCCCCCCCCCC'],{'W':'#2B6AF6','C':'#2563EB'})
random.seed(7); W=128
# Parallax strips. Each one repeats seamlessly every 128 units.
r=[]
for x in range(W):
    import math
    a=int(12+7*math.sin(x/W*2*math.pi*2)+3*math.sin(x/W*2*math.pi*5))
    r.append((x,30-a,1,a,'#9DB7C9'))
rects('hills',W,30,r)
r=[];x=1
while x<W-9:
    w=random.randint(6,9);h=random.randint(8,18);r.append((x,26-h,w,h,'#6F8FAE'))
    for wy in range(28-h,24,3):
        for wx in range(x+1,x+w-1,3): r.append((wx,wy,1,1,'#FFE3B0'))
    x+=w+random.randint(2,6)
rects('skyline',W,26,r)
r=[]
for cx in (10,38,59,92,116):
    r+=[(cx-4,6,9,6,'#2F7D4A'),(cx-3,4,7,2,'#2F7D4A'),(cx-1,2,3,2,'#2F7D4A'),(cx-3,6,3,2,'#4FA35C'),(cx,12,1,6,'#5A3A26')]
rects('trees',W,18,r)
r=[(0,2,W,5,'#57B331'),(0,7,W,1,'#2E6400'),(0,8,W,2,'#B08055'),(0,10,W,30,'#8A5A3B')]
for x in range(0,W,4):
    r+=[(x+random.randint(0,2),1,1,1,'#57B331'),(x,3,2,1,'#AFDD03')]
    for _ in range(3): r.append((x,random.randint(12,37),2,1,random.choice(['#6E452C','#A06D4A'])))
rects('ground',W,40,r)
# Highway milestone: yellow cap on a white stone.
rects('milestone',18,24,[(4,0,10,1,'#000000'),(2,1,2,1,'#000000'),(14,1,2,1,'#000000'),(1,2,1,20,'#000000'),(16,2,1,20,'#000000'),
 (4,1,10,1,'#FECD09'),(2,2,14,7,'#FECD09'),(3,2,3,2,'#FFF09A'),(2,9,14,1,'#000000'),(2,10,14,12,'#FEFEFE'),(13,10,3,12,'#D9D9E0'),
 (4,13,10,1,'#15162F'),(5,15,8,1,'#15162F'),(4,17,10,1,'#15162F'),(5,19,7,1,'#15162F'),(0,22,18,1,'#000000'),(0,23,18,1,'#6E6E71')])
# Floating stone ledge for the climb.
r=[(1,0,46,1,'#000000'),(0,1,1,4,'#000000'),(47,1,1,4,'#000000'),(1,1,46,2,'#F3F7FE'),(1,3,46,2,'#2B6AF6'),(1,5,46,1,'#000000')]
for i,(x,w) in enumerate(((4,40),(9,30),(16,16))): r+=[(x,6+i*2,w,2,'#1E3A9E'),(x,6+i*2,1,2,'#000000'),(x+w-1,6+i*2,1,2,'#000000')]
for x in range(4,46,8): r.append((x,3,1,2,'#0F1B4C'))
rects('platform',48,12,r)
grid('close',['K.....K','.K...K.','..K.K..','...K...','..K.K..','.K...K.','K.....K'],{'K':'#FFFFFF'})
print(len(os.listdir(OUT)),'svgs')
