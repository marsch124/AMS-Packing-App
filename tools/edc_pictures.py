#!/usr/bin/env python3
"""The example pictures of the EDC pouches (0.137): our own drawings, no photos from anywhere.
Writes SVGs into the folder given; tools/edc_pictures.swift turns them into JPEGs."""
import sys, os
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)

def grad(i, a, b, flat=False):
    return f'<linearGradient id="{i}" x1="0" y1="0" x2="{1 if flat else 0}" y2="{0 if flat else 1}"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
DEFS = ''.join(grad(*g) for g in [
    ('steel','#e3e8ee','#8d98a6',True), ('dark','#55606e','#252c36',True), ('blue','#5b95ee','#2456b8',True),
    ('navy','#3b5b92','#1c3058',True), ('red','#ee6f63','#b83227',True), ('green','#5dbb80','#24784a',True),
    ('brown','#b98253','#7a4c28',True), ('yellow','#ffd866','#dd9f12',True), ('orange','#ffa95c','#d96b17',True),
    ('violet','#a78bec','#6743bd',True), ('white','#ffffff','#d9dfe7',True), ('glass','#d3e9fb','#8dbde6',True),
    ('gold','#f7d98b','#b98a25',True), ('pink','#f7b0bf','#d86f88',True)])
def R(x,y,w,h,r,f,x2=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f if f[0]=="#" else "url(#"+f+")"}" {x2}/>'
def C(x,y,r,f,x2=''): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f if f[0] in "#n" and f!="navy" else "url(#"+f+")"}" {x2}/>'
def P(d,f,x2=''): return f'<path d="{d}" fill="{f if f[0]=="#" or f=="none" else "url(#"+f+")"}" {x2}/>'
def L(d,c,w,x2=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {x2}/>'
def T(x,y,s,c,t,w=700): return f'<text x="{x}" y="{y}" font-family="Helvetica" font-size="{s}" font-weight="{w}" fill="{c}" text-anchor="middle">{t}</text>'
def turn(a,s): return f'<g transform="rotate({a} 100 100)">{s}</g>'
SH='#ffffff'
# Each in a 200 x 200 box.
I = {
'pen': turn(40, R(91,30,18,112,6,'navy')+R(91,92,18,7,0,'gold')+P('M91 142h18l-6 24h-6z','steel')+P('M97 166h6l-3 9z','#2b313b')+R(94,20,12,14,4,'gold')+R(108,34,5,52,2.5,'gold')+R(95,36,3,50,1.5,SH,'opacity=".35"')),
'notebook': R(48,28,108,146,9,'#f5f1e6')+R(44,24,108,146,9,'brown')+R(44,24,16,146,8,'#5f3a1e','opacity=".55"')+R(132,24,7,146,0,'#33261c')+R(76,58,44,26,4,'#f1e3c8')+L('M84 68h28M84 75h18','#a07a52',2.5)+P('M92 170h10v18l-5-5-5 5z','red'),
'cable': L('M58 142C20 100 60 44 104 58s50 78 4 84-62-52-18-62 78 18 74 66','#2f3945',9)+L('M58 142C20 100 60 44 104 58s50 78 4 84-62-52-18-62 78 18 74 66','#6d7a89',2.5)+turn(0,R(48,138,22,32,5,'dark')+R(53,168,12,14,4,'steel')+R(153,142,22,30,5,'dark')+R(158,170,12,14,4,'steel')),
'charger': R(82,24,8,32,3,'steel')+R(112,24,8,32,3,'steel')+R(50,50,100,112,18,'white')+R(50,50,100,112,18,'#7f8b99','opacity=".12"')+R(74,84,52,16,8,'#3a4452')+R(74,114,52,16,8,'#3a4452')+R(79,90,42,4,2,'#98a5b4')+R(79,120,42,4,2,'#98a5b4')+T(100,152,14,'#7c8896','65 W'),
'powerbank': R(56,24,88,152,16,'dark')+R(62,30,7,140,3.5,SH,'opacity=".18"')+R(78,30,20,7,3.5,'#0f141b')+R(106,30,20,7,3.5,'#0f141b')+''.join(C(82+n*12,60,3.6,'#6fe39a' if n<3 else '#59636f') for n in range(4))+P('M106 84l-22 32h15l-5 28 23-34h-15z','yellow'),
'earbuds': R(40,84,120,86,34,'white')+L('M42 112h116','#b7c1cd',3)+C(100,124,4,'#4fc27d')+R(62,34,20,52,9,'white','stroke="#c3ccd6" stroke-width="1.5"')+C(70,42,16,'white','stroke="#c3ccd6" stroke-width="1.5"')+C(64,42,7,'#4b5664')+R(118,34,20,52,9,'white','stroke="#c3ccd6" stroke-width="1.5"')+C(130,42,16,'white','stroke="#c3ccd6" stroke-width="1.5"')+C(136,42,7,'#4b5664'),
'usbstick': turn(-35, R(80,28,40,42,3,'steel')+R(88,38,9,10,1,'#4c5663')+R(103,38,9,10,1,'#4c5663')+R(72,66,56,106,11,'blue')+R(78,74,6,88,3,SH,'opacity=".3"')+T(100,128,17,'#ffffff','64 GB')+C(100,158,6,'#173a7e')),
'sticky': turn(7,R(56,58,98,98,3,'pink'))+turn(-3,R(52,50,100,100,3,'glass'))+P('M46 40h104v76l-26 26H46z','yellow')+P('M150 116l-26 26v-26z','#c98d0d')+L('M62 66h70M62 84h62M62 102h44','#9b6f0a',4,'opacity=".6"'),
'keys': C(82,62,32,'none','stroke="#8d98a6" stroke-width="8"')+turn(16,R(74,84,17,84,4,'gold')+P('M91 128h13v9H91zM91 146h10v9H91z','gold')+C(82,92,17,'gold')+C(82,87,5,'#fff7e2'))+turn(-28,R(88,82,15,80,4,'steel')+P('M103 124h12v8h-12zM103 141h9v8h-9z','steel')+C(95,90,16,'steel')+C(95,85,5,'#f3f6f9'))+R(118,36,40,48,10,'red')+C(138,60,10,'#ffffff','opacity=".85"'),
'wallet': R(52,34,88,60,7,'blue')+R(60,46,88,60,7,'green')+R(34,64,132,94,12,'brown')+L('M42 72h116v78H42z','#e0b98d',2,'stroke-dasharray="5 4"')+R(122,96,44,30,9,'#64401f')+C(138,111,6,'gold'),
'flashlight': turn(50, R(82,66,36,106,6,'dark')+''.join(L(f'M84 {y}h32','#0f141b',3) for y in range(100,150,9))+P('M74 30h52l-7 38H81z','dark')+R(72,20,56,14,5,'steel')+R(77,17,46,6,3,'#fff2b8')+C(100,84,7,'red')+R(86,70,4,98,2,SH,'opacity=".2"')),
'multitool': turn(-22, P('M78 26c-8 14-4 32 10 48l10-6V44z','steel')+P('M122 26c8 14 4 32-10 48l-10-6V44z','steel')+C(100,78,13,'dark')+C(100,78,4.5,'steel')+turn(9,R(80,84,20,96,8,'red'))+turn(-9,R(100,84,20,96,8,'red'))+L('M88 110l-6 56M112 110l6 56','#ffffff',3,'opacity=".35"')),
'foldbag': L('M74 66C74 22 126 22 126 66','#1d6b42',8)+P('M44 62h112l10 108H34z','green')+P('M44 62h112l2 16H42z','#17573a','opacity=".45"')+P('M100 104c-26 4-26 38 0 40 26-2 26-36 0-40z','#dff5e7')+L('M100 108v44','#24784a',3.5),
'tissues': P('M66 72c4-34 26-14 34-36 10 20 32 4 34 36z','#ffffff','stroke="#cfd8e2" stroke-width="2"')+R(34,68,132,84,14,'glass')+R(60,78,80,16,8,'#ffffff')+C(64,122,8,'#ffffff','opacity=".7"')+C(100,128,8,'#ffffff','opacity=".7"')+C(136,122,8,'#ffffff','opacity=".7"'),
'umbrella': turn(35, R(96,14,8,22,3,'steel')+P('M80 34h40l8 104H72z','navy')+L('M92 36l-6 100M108 36l6 100','#86a3d4',2.5)+R(72,112,56,10,3,'#0f1f3d')+R(90,138,20,40,8,'dark')+L('M100 178c0 12 18 12 18 0','#252c36',4)),
'toothbrush': turn(35, R(92,64,16,118,8,'blue')+R(95,20,10,50,4,'blue')+R(103,22,15,34,3,'white','stroke="#b9c6d4" stroke-width="1"')+L('M104 31h13M104 39h13M104 47h13','#58b6e8',3)+R(95,96,10,56,5,'#ffffff','opacity=".35"')),
'toothpaste': turn(-28, P('M70 34h60l-8 112H78z','white')+R(66,24,68,14,3,'#aebac7')+P('M72 62h56l-3 44H75z','red')+T(100,92,19,'#ffffff','MINT')+R(84,146,32,28,5,'blue')+L('M91 150v20M100 150v20M109 150v20','#1c4391',2.5)),
'sanitiser': R(88,20,24,16,4,'dark')+R(80,34,40,16,5,'blue')+R(56,48,88,128,20,'glass')+R(64,96,72,72,14,'#5fa9e2','opacity=".55"')+R(68,78,64,50,7,'#ffffff')+P('M95 86h10v12h12v10h-12v12H95v-12H83V98h12z','green')+C(80,146,4,'#ffffff')+C(116,152,5,'#ffffff')+C(100,140,3,'#ffffff'),
'comb': turn(-20, R(24,70,152,22,8,'brown')+''.join(R(28+n*9.6,86,5,44,2.4,'#8a5830') for n in range(16))+R(30,75,140,4,2,SH,'opacity=".3"')),
'clipper': turn(30, P('M82 36c10-10 26-10 36 0l-4 18H86z','steel')+R(84,50,32,122,8,'steel')+L('M90 62v96','#ffffff',4)+turn(-7,R(92,56,17,104,7,'#717d8c'))+C(100,64,7,'dark')+C(100,164,5,'#5c6673')),
'deodorant': R(66,22,68,50,14,'white')+R(60,66,80,112,14,'green')+R(60,66,80,8,0,'#17573a','opacity=".35"')+C(100,120,24,'#ffffff','opacity=".92"')+L('M88 128c4-22 14-22 24-20-2 14-10 22-24 20zM88 130l14-14','#24784a',3)+R(67,80,6,90,3,SH,'opacity=".35"'),
'lipbalm': turn(22, P('M82 54c0-26 36-34 36-14v24H82z','pink')+R(80,60,40,20,3,'steel')+R(76,78,48,94,8,'red')+R(76,116,48,20,0,'#ffffff','opacity=".9"')+T(100,131,13,'#b83227','SPF 30')),
'plasters': turn(-32, R(24,72,152,46,23,'#eab98a')+R(74,72,52,46,2,'#f8dfc3')+''.join(C(x,y,2.6,'#b9824f') for x in (40,52,64,136,148,160) for y in (86,104)))+turn(28, R(34,92,136,40,20,'#d99f6c')+R(80,92,44,40,2,'#f3d3b0')+''.join(C(x,y,2.4,'#a8713f') for x in (50,62,140,152) for y in (104,120))),
'passport': R(46,24,108,152,10,'#eee7d5')+R(42,20,108,152,10,'red')+R(42,20,12,152,6,'#741c14','opacity=".5"')+C(100,88,26,'none','stroke="#f7d98b" stroke-width="3.5"')+L('M74 88h52M100 62c-16 14-16 38 0 52M100 62c16 14 16 38 0 52','#f7d98b',2.6)+T(100,52,13,'#f7d98b','PASSPORT')+R(88,136,24,15,3,'none' if 0 else '#c9503f','stroke="#f7d98b" stroke-width="2.5"')+C(100,143.5,3.5,'gold'),
'headlamp': L('M34 96C30 34 170 34 166 96','#2456b8',17)+L('M34 96C30 34 170 34 166 96','#8fb6f4',3,'stroke-dasharray="9 7"')+L('M34 96c2 26 24 40 40 40M166 96c-2 26-24 40-40 40','#1c4391',13)+R(62,88,76,68,16,'dark')+C(100,122,25,'steel')+C(100,122,18,'#fff2b8')+C(100,122,8,'#ffffff')+R(90,80,20,9,4,'orange'),
'firstaid': L('M78 52c0-22 44-22 44 0','#8c241b',8)+R(30,50,140,112,18,'red')+L('M32 96h136','#8c241b',3,'stroke-dasharray="4 4"')+C(100,108,34,'#ffffff')+P('M92 86h16v14h14v16h-14v14H92v-14H78v-16h14z','green'),
'compass': R(90,14,20,16,6,'gold')+C(100,104,74,'gold')+C(100,104,61,'#ffffff')+''.join(turn(a,'') for a in ())+L('M100 50v9M100 149v9M46 104h9M145 104h9','#5c6673',4)+T(100,76,15,'#2b313b','N')+T(100,146,13,'#7c8896','S')+f'<g transform="rotate(38 100 104)">'+P('M100 62l10 42H90z','red')+P('M100 146l10-42H90z','#9aa6b4')+'</g>'+C(100,104,6,'dark'),
'filter': R(86,14,28,22,5,'steel')+R(76,34,48,18,6,'dark')+R(68,50,64,104,12,'glass')+R(78,62,44,80,6,'blue')+L('M86 74h28M86 88h28M86 102h28M86 116h28M86 130h28','#c8dcfa',3)+R(76,152,48,16,6,'dark')+P('M100 172c-6 8-6 14 0 14s6-6 0-14z','blue'),
'whistle': C(52,58,13,'none','stroke="#8d98a6" stroke-width="6"')+L('M52 46C60 10 130 14 160 34','#2456b8',7)+P('M62 68h112v34h-46a40 40 0 1 1-66-34z','orange')+R(108,68,22,15,2,'#6a3208')+C(86,108,18,'#b65510')+C(86,108,9,'#f7d9ae')+R(140,74,28,5,2.5,SH,'opacity=".4"'),
'firestarter': turn(-38, R(60,40,20,60,7,'orange')+R(65,96,10,80,4,'dark')+R(114,40,28,54,7,'orange')+R(118,92,20,74,2,'steel')+L('M122 104h8M122 114h8M122 124h8','#66717e',2.5)+L('M70 40C70 6 128 6 128 40','#2f3945',5))+P('M96 158l5 12 12 4-12 4-5 12-5-12-12-4 12-4z','yellow'),
'adapter': R(44,46,112,118,18,'white')+R(44,46,112,118,18,'#7f8b99','opacity=".1"')+C(100,98,34,'#dfe5ec')+C(86,98,6,'#3a4452')+C(114,98,6,'#3a4452')+R(97,70,6,12,2,'#3a4452')+R(97,114,6,12,2,'#3a4452')+R(68,140,26,11,3,'#3a4452')+R(106,140,26,11,3,'#3a4452')+R(74,24,9,24,3,'steel')+R(117,24,9,24,3,'steel')+C(144,58,4,'#4fc27d'),
'sunscreen': R(82,148,36,30,6,'orange')+P('M58 30h84l-10 120H68z','yellow')+R(54,20,92,14,4,'#dd9f12')+C(100,82,19,'#ffffff')+''.join(f'<g transform="rotate({a} 100 82)">'+L('M100 54v-7','#ffffff',4)+'</g>' for a in range(0,360,45))+T(100,88,15,'#d96b17','50'),
'blanket': P('M40 60l120-22 6 98-120 24z','gold')+P('M40 60l120-22 2 30-120 24z','#fff3c9','opacity=".65"')+L('M60 70l12 78M92 62l10 80M126 56l8 78','#a67a1c',2.5,'opacity=".7"')+P('M42 92l120-24 2 22-120 24z','steel')+T(104,102,14,'#4b5664','RESCUE'),
}
BACK = {'office':'#f6ecd0','city':'#dbe7fb','hygiene':'#e8e0f9','travel':'#ecdfd2'}
WHERE = {
 'office': ['pen','notebook','cable','charger','powerbank','earbuds','usbstick','sticky'],
 'city': ['keys','wallet','flashlight','multitool','foldbag','tissues','umbrella'],
 'hygiene': ['toothbrush','toothpaste','sanitiser','comb','clipper','deodorant','lipbalm','plasters'],
 'travel': ['passport','headlamp','firstaid','compass','filter','whistle','firestarter','adapter','sunscreen','blanket'],
}
def svg(name, w, h, body):
    open(f'{OUT}/{name}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{DEFS}{EXTRA}</defs>{body}</svg>')
EXTRA=''
for kit, names in WHERE.items():
    for n in names:
        svg('thing-'+n, 200, 200, R(0,0,200,200,0,BACK[kit])+'<ellipse cx="100" cy="183" rx="58" ry="6" fill="#000000" opacity=".10"/>'+f'<g transform="translate(9 7) scale(.91)">{I[n]}</g>')

# The pouches: closed, empty and open, with the very things of the kit in it.
SKIN = {'office':('#d9a92b','#9a7300','#6e5200'),'city':('#4a83e6','#2456b8','#173a7e'),'hygiene':('#9a7fe6','#6743bd','#452a8c'),'travel':('#a8703f','#7a4c28','#523017')}
SIGN = {'office':'M-22-8h44v28h-44zM-9-8v-8h18v8M-22 4h44','city':'M-24 20v-26h16v26M-8 20v-40h18v40M10 20v-20h15v20M-29 20h58',
        'hygiene':'M-30 18h44M14 18h16v-14h-16zM18 4v-10M22 4v-10M26 4v-10','travel':'M-30 20L-8-18 6 6l8-12 18 26z'}
IN = {'office': ['powerbank','notebook','earbuds','charger','pen','cable','usbstick','sticky'],
      'city': ['wallet','flashlight','umbrella','foldbag','keys','multitool','tissues','powerbank'],
      'hygiene': ['toothpaste','deodorant','toothbrush','sanitiser','comb','plasters','lipbalm','clipper'],
      'travel': ['firstaid','headlamp','passport','filter','sunscreen','compass','whistle','adapter','firestarter','blanket']}
def zip_(x1,y,x2,c): return L(f'M{x1} {y}H{x2}','#2b313b',9)+L(f'M{x1} {y}H{x2}','#c5ced8',4,'stroke-dasharray="3 5"')
for kit,(a,b,c) in SKIN.items():
    EXTRA = grad('skin',a,b)+grad('lining','#3d4652','#272e38')
    table = R(0,0,480,360,0,BACK[kit])
    stitch = f'stroke-dasharray="7 6" opacity=".55"'
    svg(f'pouch-{kit}-closed',480,360, table+'<ellipse cx="240" cy="318" rx="180" ry="13" fill="#000000" opacity=".13"/>'
        + L('M408 118c44 6 44 66 0 74',c,11)+R(66,62,348,250,34,'skin')+L('M84 96h312v182q0 18-18 18H102q-18 0-18-18z','#ffffff',2.5,stitch)
        + zip_(92,92,388,c)+R(352,88,13,34,5,'gold')+R(98,176,284,112,18,c,'opacity=".32"')
        + f'<g transform="translate(240 230) scale(1.35)">{L(SIGN[kit],"#ffffff",3.6)}</g>')
    shell = lambda: (table+'<ellipse cx="240" cy="342" rx="205" ry="10" fill="#000000" opacity=".12"/>'
        + R(24,14,432,326,30,'skin')+R(38,28,404,298,20,'lining')+L('M24 177H38M442 177h14',c,8)+L('M31 40V314M449 40V314','#c5ced8',4,'stroke-dasharray="3 5"')
        + L('M42 177H438','#1b2028',5)+L('M42 173H438','#5a6573',2))
    loops = ''.join(R(56+n*76,92,64,13,4,c,'opacity=".85"') for n in range(5))
    net = R(52,238,376,78,10,'#4c5765','opacity=".6"')+L('M52 238H428',a,5)
    svg(f'pouch-{kit}-empty',480,360, shell()+loops+net+''.join(L(f'M{x} 246v62','#7b8796',1,'opacity=".5"') for x in range(66,428,14)))
    n=len(IN[kit]); per=(n+1)//2; body=shell()+loops
    for k,name in enumerate(IN[kit]):
        row=k//per; cnt=per if row==0 else n-per; w=396/cnt; s=min(132,w*1.22)/200
        x=42+w*(k%per)+w/2-100*s; y=(102 if row==0 else 252)-100*s
        body+=f'<g transform="translate({x+2.5:.1f} {y+4:.1f}) scale({s:.3f})" opacity=".0"></g><g transform="translate({x:.1f} {y:.1f}) scale({s:.3f})">{I[name]}</g>'
    svg(f'pouch-{kit}-open',480,360,body)
print(len(os.listdir(OUT)),'drawings')
