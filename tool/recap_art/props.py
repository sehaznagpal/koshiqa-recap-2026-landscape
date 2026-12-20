exec(open('frames.py').read())
def grow(rows,ch):
    h,w=len(rows)+2,len(rows[0])+2
    g=['.'*w]+['.'+r+'.' for r in rows]+['.'*w]
    return [''.join(ch if g[y][x]=='.' and any(0<=y+a<h and 0<=x+b<w and g[y+a][x+b]!='.' for a in(-1,0,1) for b in(-1,0,1)) else g[y][x] for x in range(w)) for y in range(h)]
shoe=['..UUU.................',
      '.UUUUU................',
      '.UUUUUKK..............',
      '.SUUUUUWWK............',
      '.SUUUUUKKWWK..........',
      '.SSUUUUUUKKWWK........',
      '.SSUUUUUUUUKKUUUKK....',
      '.SSSUUUUUUUUUUUKTTTT..',
      '.SSSUUUUUUUUUUKTTTTTT.',
      '.WWWWWWWWWWWWWWWWWWWW.',
      '.WWWWWWWWWWWWWWWWWWWW.',
      '..KKWKKWKKWKKWKKWKKK..']
sneaker=grow(grow(shoe,'K'),'W')
TIERS={'bronze':('#C9772F','#8F4E1B','#E9A464'),'silver':('#AEBACB','#6F7C90','#DCE4EE'),'gold':('#FECD09','#E08600','#FFF09A')}
def spal(t):
    u,s,tc=TIERS[t]; return {'U':u,'S':s,'T':tc,'W':'#FEFEFE','K':'#000000'}
def console(shell,hi,lo,shoe_on=True,pressed=False):
    W_,H_=97,211; im=Image.new('RGB',(W_,H_),'#2B2B33'); d=ImageDraw.Draw(im)
    for y in range(0,H_,8):
        for x in range(0,W_,8):
            if (x//8+y//8)%2: d.rectangle([x,y,x+7,y+7],fill='#33333C')
    def rr(box,fill,r=4,outline='#000000'): d.rounded_rectangle(box,radius=r,fill=fill,outline=outline)
    rr([5,12,91,200],lo,9); rr([5,12,90,197],shell,9)
    d.line([12,14,84,14],fill=hi)
    rr([10,20,86,138],'#3A3A40',5)
    d.rectangle([14,26,82,132],fill='#D8D4BA',outline='#000000')
    gy=118
    t=img(idle[0],LCD,1); im.paste(t,(34,gy-t.height+1),t)
    d.line([15,gy+1,81,gy+1],fill='#2B2B23')
    for x in range(18,80,7): d.line([x,gy+4,x+2,gy+4],fill='#A4A187')
    for x0,y0 in ((22,35),):
        for i in range(3): d.rectangle([x0+i*4,y0,x0+i*4+1,y0+1],fill='#5F5D4C')
    cx,cy=28,165
    d.rectangle([cx-10,cy-3,cx+10,cy+3],fill='#2B2B33',outline='#000000'); d.rectangle([cx-3,cy-10,cx+3,cy+10],fill='#2B2B33',outline='#000000'); d.rectangle([cx-3,cy-2,cx+3,cy+2],fill='#2B2B33')
    def btn(x,y,down):
        if not down: d.ellipse([x-6,y-5,x+6,y+7],fill='#6E1F3A',outline='#000000')
        o=2 if down else 0
        d.ellipse([x-6,y-6+o,x+6,y+6+o],fill='#A83A5B',outline='#000000'); d.point((x-2,y-3+o),fill='#F2A6B8'); d.point((x-3,y-2+o),fill='#F2A6B8')
    btn(74,158,pressed); btn(59,171,False)
    for x in (38,51): rr([x,186,x+9,189],'#5F5F68',1)
    for i in range(4): d.line([68+i*4,194,73+i*4,186],fill=lo)
    if shoe_on:
        s=img(sneaker,spal('gold'),1); im.paste(s,(63,126),s)
    return im
def sheet2():
    s=4
    out=Image.new('RGB',(97*s*2+60,211*s+320),(236,236,240)); d=ImageDraw.Draw(out)
    for i,(n,c) in enumerate((('Option 1: warm oat #D9CBB3',('#D9CBB3','#EFE5D2','#B7A78C')),('Option 2: dusty periwinkle #A9B4D6',('#A9B4D6','#C9D1EA','#8390B8')))):
        x=20+i*(97*s+20); d.text((x,8),n,fill=(20,20,20),font_size=20)
        out.paste(console(*c).resize((97*s,211*s),0),(x,40))
    y=211*s+70; d.text((20,y),'Sneaker tiers: bronze, silver, gold',fill=(20,20,20),font_size=20)
    for i,t in enumerate(TIERS):
        im=img(sneaker,spal(t),7); bg=Image.new('RGB',(im.width+10,im.height+10),'#3C6FD8'); bg.paste(im,(5,5),im); out.paste(bg,(20+i*(bg.width+12),y+35))
    out.save('sheet_props.png')
sheet2()
