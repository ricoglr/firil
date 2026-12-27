#!/usr/bin/env python3
"""FIRIL görsel varlık üreticisi. Çıktı: assets/art/*.svg
Her dosya bağımsızdır: istediğin SVG'yi (ya da aynı adlı PNG'yi) elle çizilmişiyle değiştirebilirsin."""
import math, os, random
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art'); os.makedirs(OUT, exist_ok=True)
R = random.Random(11)
_gid = 0
class Svg:
    def __init__(s, name, w, h, scale=3, ox=0, oy=0):
        s.n, s.w, s.h, s.sc, s.ox, s.oy = name, w, h, scale, ox, oy; s.d = []; s.b = []
    def lin(s, stops, x1=0, y1=0, x2=0, y2=1): return s._g('linearGradient', f'x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"', stops)
    def rad(s, stops, cx=.5, cy=.5, r=.5): return s._g('radialGradient', f'cx="{cx}" cy="{cy}" r="{r}"', stops)
    def _g(s, t, a, stops):
        global _gid; _gid += 1
        st = ''.join(f'<stop offset="{o}" stop-color="{c[:7]}" stop-opacity="{int(c[7:9],16)/255 if len(c)>7 else 1:.3f}"/>' for o, c in stops)
        s.d.append(f'<{t} id="g{_gid}" {a}>{st}</{t}>'); return f'url(#g{_gid})'
    def path(s, d, fill='none', stroke=None, sw=0, op=1, tr=''):
        s.b.append(f'<path d="{d}" fill="{_split(fill)}"' + (f' stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"' if stroke else '') + (f' opacity="{op}"' if op != 1 else '') + (f' transform="{tr}"' if tr else '') + '/>')
    def ell(s, cx, cy, rx, ry, fill, op=1, rot=0, stroke=None, sw=0):
        s.b.append(f'<ellipse cx="{cx:.2f}" cy="{cy:.2f}" rx="{rx:.2f}" ry="{ry:.2f}" fill="{_split(fill)}"' + (f' opacity="{op}"' if op != 1 else '') + (f' stroke="{stroke}" stroke-width="{sw}"' if stroke else '') + (f' transform="rotate({rot:.1f} {cx:.2f} {cy:.2f})"' if rot else '') + '/>')
    def save(s):
        open(os.path.join(OUT, s.n + '.svg'), 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{s.w*s.sc}" height="{s.h*s.sc}" viewBox="{s.ox} {s.oy} {s.w} {s.h}"><defs>{"".join(s.d)}</defs>{"".join(s.b)}</svg>')

def _split(c):   # #rrggbbaa -> renk + saydamlık
    return (c[:7] + f'" fill-opacity="{int(c[7:9],16)/255:.2f}') if c.startswith('#') and len(c) == 9 else c
def smooth(p, closed=True):
    n = len(p); g = (lambda i: p[i % n]) if closed else (lambda i: p[max(0, min(n - 1, i))])
    d = f'M{p[0][0]:.1f} {p[0][1]:.1f}'
    for i in range(n if closed else n - 1):
        a, b, c, e = g(i - 1), g(i), g(i + 1), g(i + 2)
        d += f'C{b[0]+(c[0]-a[0])/6:.1f} {b[1]+(c[1]-a[1])/6:.1f} {c[0]-(e[0]-b[0])/6:.1f} {c[1]-(e[1]-b[1])/6:.1f} {c[0]:.1f} {c[1]:.1f}'
    return d + ('Z' if closed else '')
def blob(cx, cy, rx, ry, n=9, j=.12, r=R):
    o = r.random() * 6
    return smooth([(cx + math.cos(o + i / n * math.tau) * rx * (1 + r.uniform(-j, j)), cy + math.sin(o + i / n * math.tau) * ry * (1 + r.uniform(-j, j))) for i in range(n)])
def mix(a, b, t):
    A = [int(a[i:i+2], 16) for i in (1, 3, 5)]; B = [int(b[i:i+2], 16) for i in (1, 3, 5)]
    return '#' + ''.join(f'{int(x+(y-x)*t):02x}' for x, y in zip(A, B))

TH = {
 'sabah':     dict(gl='#c9e65a', g='#74c04a', gd='#2a7a4c', ink='#1d4a44', s1='#b5764a', s2='#84503c', s3='#43303f', far='#a9dcd0', mid='#6fbfa2', near='#3f9a7c', mist='#fdf0c8', leaf=['#256b4a','#3f9a4c','#7cc64c','#d3ea6a'], trunk=['#5a3a34','#8f5f46'], fl=['#ff7f6b','#fff3d6','#ffc94d']),
 'selale':    dict(gl='#a8ecb0', g='#3fb28a', gd='#17695f', ink='#123e4a', s1='#8fa3a8', s2='#5f7684', s3='#2b3f55', far='#a5dfe6', mid='#64b9c4', near='#2f8f9c', mist='#e8fbf2', leaf=['#14595a','#218a78','#4fc08f','#b4f0b0'], trunk=['#3d4650','#6d7f86'], fl=['#ffd166','#ffffff','#ff9ec0']),
 'gunbatimi': dict(gl='#ffd06b', g='#dc8a3a', gd='#843f3f', ink='#3a1c38', s1='#96586a', s2='#653b58', s3='#2c1c3c', far='#d98a86', mid='#a95a78', near='#6f3a66', mist='#ffcf94', leaf=['#6e2f48','#b34a42','#ea8440','#ffce66'], trunk=['#40243c','#74445a'], fl=['#ffe9a8','#ff6f61','#d6a2ff']),
 'gece':      dict(gl='#8ff5d0', g='#36a2a0', gd='#1f4c78', ink='#10123a', s1='#5c589c', s2='#3d3b78', s3='#17173c', far='#4a56a8', mid='#343c88', near='#232a66', mist='#8d8be0', leaf=['#1a2a62','#25528c','#33909c','#86efcf'], trunk=['#1c1a44','#3f3a78'], fl=['#ffe27a','#9ef0ff','#f4a8ff']),
}

def foliage(s, cx, cy, rx, ry, pal, n=26, r=R):
    s.path(blob(cx, cy, rx, ry, 13, .09, r), pal[0])
    for lv, (cnt, dy, k) in enumerate([(n, .10, .78), (int(n * .8), -.12, .62), (int(n * .55), -.32, .42)]):
        for _ in range(cnt):
            a = r.random() * math.tau; q = math.sqrt(r.random()) * k
            sz = min(rx, ry) * r.uniform(.13, .26)
            s.path(blob(cx + math.cos(a) * rx * q - rx * .05 * lv, cy + ry * dy + math.sin(a) * ry * q, sz * 1.25, sz * .85, 7, .2, r), pal[lv + 1], op=round(r.uniform(.55, .95), 2))
    for _ in range(int(n * 1.6)):       # kenar yaprakları: elle fırça izi
        a = r.random() * math.tau; q = r.uniform(.88, 1.06)
        s.ell(cx + math.cos(a) * rx * q, cy + math.sin(a) * ry * q, r.uniform(2.5, 5), r.uniform(1.4, 2.4), pal[0 if math.sin(a) > 0 else r.choice([1, 2, 2])], rot=r.uniform(0, 180))

def props(t, P):
    r = random.Random(hash(t) % 7 + 3 if False else sum(map(ord, t)))
    L, T = P['leaf'], P['trunk']
    for v in range(3):                                          # ağaçlar
        s = Svg(f'{t}_tree{v}', 220, 270, 2)
        b = 110; lean = r.uniform(-14, 14)
        tr = [(b - 15, 270), (b - 9, 215), (b - 9 + lean * .5, 160), (b - 6 + lean, 100), (b + 6 + lean, 100), (b + 9 + lean * .5, 160), (b + 11, 215), (b + 20, 270)]
        s.path(smooth(tr[:4], False) + 'L' + smooth(tr[4:], False)[1:] + 'Z', s.lin([(0, T[0]), (.45, T[1]), (1, T[0])], 0, 0, 1, 0))
        s.path(f'M{b+lean*.5} 175Q{b+34} 150 {b+46} 118', stroke=T[0], sw=7); s.path(f'M{b+lean*.5-3} 190Q{b-34} 165 {b-44} 130', stroke=T[0], sw=6)
        for i in range(5): s.path(f'M{b-6+i*3+lean*.3:.0f} {150+i*17}q3 14 0 24', stroke=T[0], sw=1.6, op=.5)
        if v == 0: foliage(s, 62, 118, 46, 36, L, 18, r); foliage(s, 158, 112, 48, 38, L, 18, r); foliage(s, 108 + lean, 74, 74, 58, L, 34, r)
        elif v == 1:
            for i, (y, w) in enumerate([(150, 76), (112, 66), (76, 52), (42, 34)]): foliage(s, b + lean * (1 - y / 200), y, w, 27, L, 20, r)
        else: foliage(s, 108 + lean, 88, 92, 46, L, 36, r); foliage(s, 100 + lean, 50, 56, 36, L, 22, r)
        s.save()
    for v in range(2):
        s = Svg(f'{t}_bush{v}', 120, 64, 2); foliage(s, 34, 44, 28, 22, L, 12, r); foliage(s, 88, 46, 27, 20, L, 12, r); foliage(s, 60, 36, 36, 28, L, 20, r)
        for _ in range(7 if v else 0): s.ell(r.uniform(24, 98), r.uniform(18, 50), 3, 3, P['fl'][0]); 
        s.save()
    for v in range(3):                                          # çim, eğrelti, sazlık
        s = Svg(f'{t}_grass{v}', 60, 48, 3)
        for i in range([15, 11, 7][v]):
            x = 30 + r.uniform(-17, 17); h = r.uniform(16, 38) * [.75, 1, 1.2][v]; b = (x - 30) * r.uniform(.4, 1)
            c = r.choice([P['gd'], P['g'], P['g'], P['gl']]); w = r.uniform(1.6, 2.7) * (1 if v < 2 else 1.3)
            s.path(f'M{x-w:.1f} 48Q{x-w+b*.3:.1f} {48-h*.6:.1f} {x+b:.1f} {48-h:.1f}Q{x+w+b*.3:.1f} {48-h*.5:.1f} {x+w:.1f} 48Z', c)
            if v == 2:
                for k in range(3, 9): 
                    yy = 48 - h * k / 9; xx = x + b * (k / 9) ** 2
                    s.ell(xx - 3.4, yy, 4 * (1 - k / 13), 1.5, c, rot=28); s.ell(xx + 3.4, yy, 4 * (1 - k / 13), 1.5, c, rot=-28)
        s.save()
    for v in range(3):                                          # çiçekler
        s = Svg(f'{t}_flower{v}', 40, 50, 3); c = P['fl'][v]
        for k in range(3 if v != 1 else 2):
            x = 20 + (k - 1) * 9; h = 24 + k * 7 % 13 + v * 3; y = 50 - h
            s.path(f'M20 50Q{x} {50-h*.5} {x} {y}', stroke=P['gd'], sw=1.7); s.ell(18 + k * 3, 42 - k * 3, 5, 1.9, P['g'], rot=-30 + k * 40)
            for a in range(5 + v):
                an = a / (5 + v) * math.tau; s.ell(x + math.cos(an) * 3.6, y + math.sin(an) * 3.4, 3.1, 2, c, rot=math.degrees(an))
            s.ell(x, y, 2.1, 2, mix(P['fl'][2], '#8a3b20', .25 if v != 2 else .7))
        s.save()
    for v in range(2):                                          # taşlar
        s = Svg(f'{t}_rock{v}', 80, 50, 2); w = 32 if v else 24
        s.path(smooth([(40 - w, 50), (40 - w * .9, 30), (40 - w * .3, 12 + v * 4), (40 + w * .4, 9 + v * 8), (40 + w * .95, 28), (40 + w, 50)], False) + 'Z', P['s3'])
        s.path(smooth([(40 - w * .85, 48), (40 - w * .7, 30), (40 - w * .2, 16 + v * 4), (40 + w * .3, 14 + v * 8), (40 + w * .5, 30), (40 + w * .2, 48)], False) + 'Z', s.lin([(0, P['s1']), (1, P['s2'])]))
        s.path(f'M{40-w*.6} 28Q{40-w*.1} 14 {40+w*.35} {17+v*7}Q{40} 21 {40-w*.6} 28Z', P['gl'], op=.85); s.save()

def terrain(t, P):
    r = random.Random(sum(map(ord, t)) + 1); W = 512
    def wrap(f):
        for dx in (-W, 0, W):
            for dy in (-W, 0, W): f(dx, dy)
    for nm, a, b2, n in (('soil', P['s1'], P['s2'], 1), ('rock', mix(P['s2'], '#8aa0b0', .25), mix(P['s3'], P['s2'], .5), 2)):
        # Gri tonlu değil, renkli doku; derinlik karartması köşe rengiyle yapılır
        s = Svg(f'{t}_{nm}', W, W, 1); base = mix(a, b2, .5); s.path(f'M0 0H{W}V{W}H0Z', base)
        for i in range(70):
            x, y, rx = r.uniform(0, W), r.uniform(0, W), r.uniform(26, 90); ry = rx * r.uniform(.25, .5); st = r.getstate(); c = r.choice([mix(base, a, .5), mix(base, b2, .5), mix(base, a, .25)])
            st = r.getstate()
            def f(dx, dy):
                r.setstate(st)
                if -100 < x + dx < W + 100 and -100 < y + dy < W + 100: s.path(blob(x + dx, y + dy, rx, ry, 8, .2, r), c, op=.5)
            wrap(f)
        for i in range(17 if n == 1 else 30):               # gömülü taşlar / kaya yüzeyleri
            x, y, q = r.uniform(0, W), r.uniform(0, W), r.uniform(8, 21) * n; st = r.getstate()
            def f(dx, dy):
                r.setstate(st)
                if -80 < x + dx < W + 80 and -80 < y + dy < W + 80:
                    s.path(blob(x + dx, y + dy + 2, q * 1.25, q * .85, 7, .16, r), mix(b2, P['s3'], .6)); r.setstate(st)
                    s.path(blob(x + dx, y + dy - 1, q * 1.12, q * .72, 7, .16, r), mix(a, b2, .35)); r.setstate(st)
                    s.path(blob(x + dx - q * .1, y + dy - q * .28, q * .8, q * .34, 7, .16, r), mix(a, '#ffffff', .16), op=.6)
            wrap(f)
        for i in range(46):                                  # fırça tarama
            x, y, l = r.uniform(0, W), r.uniform(0, W), r.uniform(12, 40)
            def f(dx, dy):
                if -50 < x + dx < W + 50: s.path(f'M{x+dx:.0f} {y+dy:.0f}q{l/2:.0f} {-l*.14:.0f} {l:.0f} 0', stroke=r.choice([mix(a, '#ffffff', .2), P['s3']]), sw=2, op=.28)
            wrap(f)
        s.save()
    # Çim şeridi: y=20 zemin çizgisi
    s = Svg(f'{t}_turf', 256, 64, 2); W2 = 256
    def fringe(y0, amp, step, col, j):
        pts = []; x = 0
        n = int(W2 / step)
        hs = [r.uniform(.5, 1) * amp for _ in range(n)]
        d = f'M-8 14L-8 {y0}'
        for k in range(-1, n + 1):
            h = hs[k % n]; x0 = k * step
            d += f'Q{x0+step*.15:.1f} {y0+h:.1f} {x0+step*.55:.1f} {y0+h:.1f}Q{x0+step*.95:.1f} {y0+h*.7:.1f} {x0+step:.1f} {y0:.1f}'
        s.path(d + f'L{W2+16} 14Z', col)
    s.path(f'M-4 18H260V50H-4Z', s.lin([(0, P['s3'] + '99'), (1, P['s3'] + '00')]))
    fringe(30, 17, 16, P['gd'], 0); fringe(25, 13, 12.8, mix(P['g'], P['gd'], .35), 0); fringe(21, 9, 10.666, P['g'], 0)
    s.path(f'M-4 14H260V21H-4Z', P['g'])
    for i in range(64):                                      # dik yapraklar
        x = i * 4 + r.uniform(-1, 1); h = r.uniform(3, 9); b = r.uniform(-3, 5)
        for dx in (-W2, 0, W2): s.path(f'M{x+dx-1.8:.1f} 19L{x+dx+b:.1f} {16-h:.1f}L{x+dx+1.8:.1f} 19Z', r.choice([P['g'], P['gl'], P['gl'], mix(P['g'], P['gd'], .4)]))
    s.path('M-4 14.5Q64 12.5 128 14.5T260 14.5V18Q200 19.5 128 18T-4 18Z', P['gl'])
    s.save()
    s = Svg(f'{t}_edge', 128, 32, 2)                          # yan/alt kenar mürekkebi
    s.path('M-2 0H130V9Q110 13 92 9T56 10T22 9T-2 9Z', P['s3']); s.path('M-2 0H130V20H-2Z', s.lin([(0, P['s3']), (1, P['s3'] + '00')])); s.save()

def backdrop(t, P):
    r = random.Random(sum(map(ord, t)) + 5); W, H = 1600, 560
    def layer(nm, col, fn):
        s = Svg(f'{t}_bg_{nm}', W, H, 1); s.col = col; fn(s, col); s.save()
    def ridge(s, base, amp, col, k, ph, rough=0.0):
        pts = []
        for i in range(0, 81):
            u = i / 80; y = base - amp * (.5 * math.sin(math.tau * k * u + ph) + .3 * math.sin(math.tau * (k + 2) * u + ph * 2) + .2 * math.sin(math.tau * (k * 3 + 1) * u + ph))
            pts.append((u * W, y))
        s.path(smooth(pts, False) + f'L{W} {H}L0 {H}Z', col); return lambda x: base - amp * (.5 * math.sin(math.tau * k * x / W + ph) + .3 * math.sin(math.tau * (k + 2) * x / W + ph * 2) + .2 * math.sin(math.tau * (k * 3 + 1) * x / W + ph))
    def both(f, x, m=260):
        for dx in (-W, 0, W):
            if -m < x + dx < W + m: f(x + dx)
    def tree(s, x, y, h, col, hi):
        st = r.getstate()
        def f(X):
            r.setstate(st); s.path(f'M{X-h*.035:.1f} {y+8:.1f}L{X-h*.02:.1f} {y-h*.6:.1f}H{X+h*.02:.1f}L{X+h*.04:.1f} {y+8:.1f}Z', col)
            for (ox, oy, q) in ((-.16, .52, .2), (.17, .56, .19), (0, .74, .27)):
                s.path(blob(X + ox * h, y - oy * h, h * q, h * q * .82, 9, .1, r), col); s.path(blob(X + ox * h - h * .04, y - oy * h - h * .06, h * q * .62, h * q * .4, 8, .15, r), hi, op=.45)
        both(f, x)
    def far(s, c):
        g = s.lin([(0, c), (1, mix(c, P['mist'], .75))])
        if t == 'selale':
            for i in range(9):                                 # karst sütunları
                x = i * W / 9 + r.uniform(-40, 40); w = r.uniform(46, 86); top = r.uniform(40, 210); st = r.getstate()
                def f(X):
                    r.setstate(st)
                    s.path(smooth([(X - w, H), (X - w * .8, 330), (X - w * .72, top + 60), (X - w * .3, top), (X + w * .4, top + 8), (X + w * .75, top + 80), (X + w * .7, 340), (X + w, H)], False) + 'Z', g)
                    s.path(f'M{X-w*.4:.0f} {top+30:.0f}Q{X-w*.55:.0f} {top+170:.0f} {X-w*.4:.0f} 380', stroke=mix(c, '#ffffff', .4), sw=7, op=.5)
                    s.path(blob(X, top + 6, w * .72, 20, 9, .15, r), mix(c, P['mid'], .5))
                    if i % 3 == 0: s.path(f'M{X+w*.2:.0f} {top+10:.0f}Q{X+w*.3:.0f} {top+60:.0f} {X+w*.26:.0f} {H}', stroke='#ffffff', sw=9, op=.55)
                both(f, x)
        elif t == 'gece':
            for i in range(12):                                # kristal kuleler
                x = i * W / 12 + r.uniform(-40, 40); w = r.uniform(26, 60); top = r.uniform(60, 260)
                both(lambda X: (s.path(f'M{X-w:.0f} {H}L{X-w*.6:.0f} {top+70:.0f}L{X:.0f} {top:.0f}L{X+w*.7:.0f} {top+90:.0f}L{X+w:.0f} {H}Z', g), s.path(f'M{X-w*.6:.0f} {top+70:.0f}L{X:.0f} {top:.0f}L{X-w*.05:.0f} {H}L{X-w:.0f} {H}Z', mix(c, '#c8d0ff', .4), op=.35)), x)
        else:
            ridge(s, 230, 150, g, 2, 1.0 if t == 'sabah' else 2.4)
            ridge(s, 300, 90, s.lin([(0, mix(c, P['mid'], .35)), (1, mix(c, P['mist'], .7))]), 3, 3.1)
            if t == 'gunbatimi':
                for i in range(5):                             # dev kök kemerleri
                    x = i * W / 5 + r.uniform(-50, 50); w = r.uniform(80, 150); h = r.uniform(190, 330)
                    both(lambda X: s.path(f'M{X-w:.0f} {H}C{X-w:.0f} {H-h*1.4:.0f} {X+w:.0f} {H-h*1.5:.0f} {X+w:.0f} {H}', stroke=mix(c, P['mid'], .45), sw=24 + w * .1, op=.9), x)
            else:
                for i in range(3):                             # rüzgâr değirmeni ağaçları
                    x = 240 + i * 520
                    both(lambda X: (s.path(f'M{X-7} 330L{X-3} 170H{X+3}L{X+7} 330Z', mix(c, P['mid'], .6)), [s.path(f'M{X} 170q{26*math.cos(a)-10*math.sin(a):.0f} {26*math.sin(a)+10*math.cos(a):.0f} {66*math.cos(a):.0f} {66*math.sin(a):.0f}q{-40*math.cos(a)-16*math.sin(a):.0f} {-40*math.sin(a)+16*math.cos(a):.0f} {-66*math.cos(a):.0f} {-66*math.sin(a):.0f}Z', mix(c, P['mid'], .6)) for a in (.4 + i, .4 + i + 2.09, .4 + i + 4.19)]), x)
        s.path(f'M0 330H{W}V{H}H0Z', s.lin([(0, P['mist'] + '00'), (1, P['mist'] + 'cc')]))
    def mid(s, c):
        y = ridge(s, 270, 80, s.lin([(0, c), (1, mix(c, P['mist'], .55))]), 3, .6)
        for i in range(46): x = r.uniform(0, W); tree(s, x, y(x) + 14, r.uniform(50, 110), mix(c, P['near'], r.uniform(.1, .4)), mix(c, P['mist'], .5))
        y2 = ridge(s, 370, 50, s.lin([(0, mix(c, P['near'], .5)), (1, mix(c, P['mist'], .35))]), 2, 2.2)
        for i in range(30): x = r.uniform(0, W); s.path('M0 0'); both(lambda X: s.ell(X, y2(x) + 4, 34, 13, mix(c, P['near'], .5)), x)
        s.path(f'M0 400H{W}V{H}H0Z', s.lin([(0, P['mist'] + '00'), (1, P['mist'] + '88')]))
    def near(s, c):
        y = ridge(s, 330, 60, s.lin([(0, c), (1, mix(c, P['ink'], .35))]), 2, 4.0)
        for i in range(17): x = i * W / 17 + r.uniform(-30, 30); tree(s, x, y(x) + 16, r.uniform(150, 290), mix(c, P['ink'], r.uniform(.05, .3)), mix(c, P['g'], .55))
        for i in range(70):
            x = r.uniform(0, W); q = r.uniform(18, 44); st = r.getstate()
            def f(X): r.setstate(st); s.path(blob(X, y(x) + 14, q, q * .6, 8, .15, r), mix(c, P['ink'], .22))
            both(f, x)
    layer('far', P['far'], far); layer('mid', P['mid'], mid); layer('near', P['near'], near)

# ---------------------------------------------------------------- Karakter
INK = '#4a1f33'
def hero():
    s = Svg('hero_body', 48, 48, 4)           # tohum gövde, yüz sağa dönük
    s.path('M24 3C35 3 43 13 43 25C43 38 35 45 24 45C12 45 5 37 5 25C5 13 13 3 24 3Z', INK)
    s.path('M24 5C34 5 41 14 41 25C41 37 34 43 24 43C13 43 7 36 7 25C7 14 14 5 24 5Z', s.rad([(0, '#ffb25a'), (.55, '#fb7f4a'), (1, '#d64b4c')], .42, .28, .75))
    s.path('M27 14C36 14 40 20 40 27C40 36 35 41.5 28 41.5C20 41.5 17 35 18 28C19 20 21 14 27 14Z', s.lin([(0, '#fff6de'), (1, '#ffd9a8')]))
    s.path('M10 20Q8 30 14 38', stroke='#a83349', sw=1.6, op=.55); s.path('M14 13Q11 22 14 31', stroke='#a83349', sw=1.3, op=.4)
    s.path('M13 11Q19 6 27 7', stroke='#fff2c4', sw=2.2, op=.75)
    s.ell(23, 33, 3.2, 1.9, '#ff8f7a', .7); s.ell(38, 32.5, 2, 1.7, '#ff8f7a', .7)
    s.path('M29.5 33.5Q32.5 36.5 35.5 33.6', stroke=INK, sw=1.5); s.save()
    for n, d in (('open', 0), ('shut', 1), ('wow', 2)):
        s = Svg('hero_eye_' + n, 20, 14, 4)
        for x in (5, 14.5):
            k = 1 if x < 10 else .9
            if d == 1: s.path(f'M{x-3} 7Q{x} 9.8 {x+3} 7', stroke=INK, sw=1.6)
            else:
                s.ell(x, 7, 2.9 * k * (1.12 if d == 2 else 1), 4.6 * k * (1.15 if d == 2 else 1), INK); s.ell(x + .5, 9, 1.7, 2, '#d9573f'); s.ell(x + .9, 5, 1.25, 1.6, '#ffffff'); s.ell(x - .9, 9, .6, .7, '#ffe2a0')
        s.save()
    s = Svg('hero_foot', 18, 12, 4); s.path('M2 7C2 2 8 1 11 3C16 4 17.5 8 16 10.5H3C2 10 2 9 2 7Z', INK); s.path('M3.6 7C4 3.4 8 3 10.6 4.6C14 5.4 15.6 7.6 15 9H4.2Z', s.lin([(0, '#8d4a4f'), (1, '#6a2f42')])); s.save()
    s = Svg('hero_hand', 10, 10, 4); s.ell(5, 5, 4.4, 4.2, INK); s.ell(5, 4.8, 3.1, 2.9, '#ff9a55'); s.save()
    s = Svg('hero_ball', 44, 44, 4); s.ell(22, 22, 20, 20, INK); s.ell(22, 22, 18.2, 18.2, s.rad([(0, '#ffc266'), (.6, '#fb7a48'), (1, '#c43f4c')], .4, .32, .72))
    s.path('M22 4C34 6 38 18 33 27C29 34 18 34 15 27C13 21 18 16 23 18C27 20 26 25 23 25', stroke='#ffe6a0', sw=3.4, op=.95); s.path('M5 26C9 37 22 42 32 36', stroke='#fff0c8', sw=2.4, op=.6); s.path('M8 13Q12 7 18 5.5', stroke='#fff6dc', sw=2, op=.8); s.save()
    # Kanat: soldan (kök) sağa (uç); doku ağ üzerinde bükülür
    s = Svg('hero_wing', 64, 28, 4)
    s.path('M2 14C6 8 14 8 20 7C34 2 52 1 60 8C65 14 58 23 44 24C32 25 22 21 16 18C10 19 5 18 2 14Z', INK)
    s.path('M4 14C8 10 14 10 21 9C34 4 51 3 58.5 9C62 14 56 21 44 22C32 23 23 19 17 16.4C11 17 7 16.6 4 14Z', s.lin([(0, '#c9374d'), (.35, '#f0654a'), (.75, '#ffb24f'), (1, '#ffe690')], 0, 0, 1, 0))
    for i in range(7): s.path(f'M{14+i*3} {11.5-i*.2:.1f}Q{26+i*4.4:.0f} {9+i*1.2:.1f} {35+i*3.6:.0f} {6.2+i*2.3:.1f}', stroke='#a62c48', sw=.8, op=.5)
    s.path('M8 12Q30 5.6 54 7', stroke='#fff3c4', sw=1.5, op=.7); s.ell(9, 13.6, 4.6, 3.4, '#8f2a45'); s.ell(8, 12.6, 2.2, 1.2, '#e2606a', .8); s.save()

def things():
    s = Svg('pollen', 24, 24, 3); s.ell(12, 12, 12, 12, s.rad([(0, '#fff3a8ee'), (.45, '#ffd34d88'), (1, '#ffb52e00')])); s.path('M12 5.4C15 8 16.6 11 15.4 14.4C14.4 17.4 9.6 17.4 8.6 14.4C7.4 11 9 8 12 5.4Z', '#c8691f'); s.path('M12 6.8C14.2 9 15.4 11.4 14.4 14C13.6 16 10.4 16 9.6 14C8.6 11.4 9.8 9 12 6.8Z', s.lin([(0, '#fffbd8'), (1, '#ffbf38')])); s.save()
    s = Svg('bell', 48, 60, 3); s.ell(24, 30, 24, 28, s.rad([(0, '#bffcff88'), (1, '#7be8ff00')])); s.path('M24 6V14', stroke='#8a5a2a', sw=2); s.path('M24 11C33 11 34 22 35 30C35.5 34 38 36 38 39H10C10 36 12.5 34 13 30C14 22 15 11 24 11Z', '#1f5a78'); s.path('M24 13C31 13 32 23 33 31C33.4 34 35 35.6 35.4 37H12.6C13 35.6 14.6 34 15 31C16 23 17 13 24 13Z', s.lin([(0, '#d8fffb'), (.5, '#67d9e4'), (1, '#2f8fb8')])); s.path('M18 32Q18 20 22 16', stroke='#ffffff', sw=2.4, op=.85); s.path('M14.6 31H33.4', stroke='#ffe08a', sw=1.8); s.ell(24, 41, 3.6, 3.6, '#ffc64a', stroke='#8a4a1a', sw=1.2); s.path('M24 45V50', stroke='#8a5a2a', sw=1.4); s.path('M24 49C30 49 31 55 27 58C22 58 21 53 24 49Z', '#ff8a5a', stroke='#8f2a45', sw=1); s.save()
    s = Svg('heart', 36, 36, 3); s.ell(18, 18, 18, 18, s.rad([(0, '#ffb0a088'), (1, '#ff8a8a00')])); s.path('M18 30C6 22 5 14 10 10.5C14 8 17 11 18 14C19 11 22 8 26 10.5C31 14 30 22 18 30Z', '#7a1f3a'); s.path('M18 27.6C8.4 21 7.4 15 11 12.4C14 10.6 16.8 13.4 18 17C19.2 13.4 22 10.6 25 12.4C28.6 15 27.6 21 18 27.6Z', s.lin([(0, '#ff9a7a'), (1, '#e23f5a')])); s.path('M18 26V17M18 22L13.5 17.5M18 22L22.5 17.5', stroke='#ffd9c0', sw=1.1, op=.8); s.save()
    # Kontrol noktası: taş direk + fırıldak
    s = Svg('post', 40, 110, 3); s.path('M15 110L17 24H23L26 110Z', '#4a3340'); s.path('M17 110L18.5 26H21.5L23 110Z', '#a8735a'); s.path('M8 110Q10 98 20 97T33 110Z', '#5b6470'); s.path('M11 110Q13 101 20 100T28 110Z', '#93a3a8'); s.save()
    for n, c in (('wheel_off', ['#8d97a5', '#b9c3cc', '#6f7a8a']), ('wheel_on', ['#ff7a4d', '#ffd45c', '#e5475a'])):
        s = Svg(n, 64, 64, 3)
        for i in range(4): s.path('M32 32C36 18 50 10 58 14C60 26 48 34 32 32Z', c[i % 2], stroke=INK, sw=1.8, tr=f'rotate({i*90} 32 32)'); s.path('M34 30C40 22 48 16 55 16', stroke='#ffffff', sw=1.3, op=.55, tr=f'rotate({i*90} 32 32)')
        s.ell(32, 32, 5, 5, c[2], stroke=INK, sw=1.6); s.save()
    s = Svg('goal', 120, 230, 2); s.path('M44 230C50 150 50 90 54 56H66C70 90 70 150 78 230Z', '#3f2c40'); s.path('M50 230C55 150 55 90 57 60H63C65 90 65 150 71 230Z', s.lin([(0, '#d79a64'), (1, '#8a5548')]))
    for y in (90, 130, 170): s.path(f'M50 {y}Q60 {y+8} 71 {y}', stroke='#ffd45c', sw=4)
    s.path('M20 230Q30 196 60 200T104 230Z', '#4b5866'); s.path('M28 230Q38 206 60 207T92 230Z', '#8fa3a6'); s.save()
    for ab, c in (('dash', '#ffb347'), ('glide', '#7be8ff')):
        s = Svg('shrine_' + ab, 110, 130, 2); s.ell(55, 56, 55, 55, s.rad([(0, c + '99'), (1, c + '00')]))
        s.path('M22 130L30 104H80L88 130Z', '#3b4657'); s.path('M28 128L35 108H75L82 128Z', '#7f92a0'); s.path('M36 104C30 70 34 34 55 22C76 34 80 70 74 104Z', '#3b4657'); s.path('M40 101C35 70 39 40 55 28C71 40 75 70 70 101Z', s.lin([(0, '#b8c8cc'), (1, '#74879a')]))
        s.path('M44 82L58 62L52 60L66 42L63 56L70 58Z' if ab == 'dash' else 'M38 70C44 50 52 52 55 62C58 52 66 50 72 70C64 62 58 66 55 78C52 66 46 62 38 70Z', c, stroke='#ffffff', sw=1.6); s.path('M30 118Q40 112 48 119T80 116', stroke='#7cc64c', sw=5); s.save()
    # Kozalak
    s = Svg('kozalak', 44, 40, 3); s.path('M22 2C34 3 40 14 39 24C38 34 30 38 22 38C13 38 5 34 5 24C4 14 11 3 22 2Z', '#3b2130')
    for row, (y, n, w) in enumerate(((31, 5, 30), (24, 6, 33), (17, 5, 29), (10, 4, 20))):
        for i in range(n):
            x = 22 + (i - (n - 1) / 2) * w / n; s.path(f'M{x-4:.1f} {y-2}Q{x:.1f} {y+8} {x+4:.1f} {y-2}Q{x:.1f} {y-6} {x-4:.1f} {y-2}Z', ['#b9703f', '#9c5838'][(i + row) % 2], stroke='#3b2130', sw=.9)
    s.path('M13 6Q22 -1 31 6Q26 9 22 6Q18 9 13 6Z', '#6fae48', stroke='#234a34', sw=1); s.ell(27, 20, 4.4, 5, '#fff4dc', stroke='#3b2130', sw=1); s.ell(35, 20.5, 3.4, 4.4, '#fff4dc', stroke='#3b2130', sw=1); s.ell(28.6, 21, 1.8, 2.6, '#2a1424'); s.ell(35.8, 21.4, 1.5, 2.3, '#2a1424'); s.path('M22 14L31 17M39 16L33 17.4', stroke='#3b2130', sw=2.2); s.save()
    s = Svg('kfoot', 14, 9, 3); s.path('M1 6C1 1 8 0 11 3C14 5 13 8.5 12 8.5H2Z', '#3b2130'); s.path('M2.6 6C3 3 7 2.4 9.6 4C11.6 5 11.6 7 11 7.2H3Z', '#d98a4a'); s.save()
    # Vızvız: fener böceği
    s = Svg('vizviz', 48, 40, 3); s.ell(17, 24, 17, 15, s.rad([(0, '#fff2a0cc'), (1, '#ffd84d00')])); s.ell(17, 24, 11, 9.6, '#3a2440'); s.ell(17, 24, 9.4, 8, s.rad([(0, '#fffbd0'), (.6, '#ffd84d'), (1, '#f08a3a')], .4, .35, .7)); s.path('M12 17Q10 24 12 31M18 15.5Q17 24 18 32.5', stroke='#b0562e', sw=1.6); s.ell(31, 21, 9.6, 9, '#3a2440'); s.ell(31, 21, 8.2, 7.6, s.lin([(0, '#8a6bc0'), (1, '#57407f')])); s.ell(34, 20, 4.3, 4.8, '#fff6e4'); s.ell(35.4, 20.5, 1.9, 2.8, '#2a1424'); s.path('M29 12Q29 5 35 4M33 12Q36 7 41 8', stroke='#3a2440', sw=1.7); s.ell(35.5, 4, 1.8, 1.8, '#ffd84d'); s.ell(41.5, 8, 1.8, 1.8, '#ffd84d'); s.path('M29 15L37 14.4', stroke='#3a2440', sw=1.8); s.save()
    s = Svg('vwing', 30, 16, 3); s.path('M1 14C4 4 16 -1 27 3C31 8 20 15 1 14Z', '#e4fbffcc', stroke='#5b6f9c', sw=1.1); s.path('M4 13Q14 6 25 5', stroke='#8fb4d8', sw=.8); s.save()
    # Dikenkabuk
    s = Svg('diken', 60, 46, 3); s.path('M8 45C4 38 14 34 24 35H46C52 30 58 34 57 40C56 45 52 45 48 45Z', '#2f3a3a'); s.path('M10 43C9 38 16 36 25 37H47C52 33 56 36 55 40C54 43.4 51 43.4 48 43.4Z', '#b6d36a'); s.path('M50 35L49 25M54 35L56 26', stroke='#2f3a3a', sw=2); s.ell(49, 24, 2.7, 2.7, '#fff4dc', stroke='#2f3a3a', sw=1); s.ell(56.4, 25, 2.4, 2.4, '#fff4dc', stroke='#2f3a3a', sw=1); s.ell(49.8, 24, 1.1, 1.4, '#1c2424'); s.ell(57, 25, 1, 1.3, '#1c2424')
    for i in range(9): a = math.pi + (i + .5) / 9 * math.pi; x, y = 27 + math.cos(a) * 15, 34 + math.sin(a) * 17; s.path(f'M{x-math.sin(a)*4:.1f} {y+math.cos(a)*4:.1f}L{27+math.cos(a)*25:.1f} {34+math.sin(a)*31:.1f}L{x+math.sin(a)*4:.1f} {y-math.cos(a)*4:.1f}Z', '#ffdfe6', stroke='#5a1f45', sw=1.2)
    s.path('M9 37C8 20 17 13 27 13C38 13 46 21 45 37Z', '#5a1f45'); s.path('M11 35.4C11 21 19 15 27 15C36 15 43 22 43 35.4Z', s.lin([(0, '#e0628f'), (1, '#93306c')])); s.path('M27 32C20 32 19 23 26 22C33 21 36 28 32 31', stroke='#ffc0d0', sw=2.2, op=.8); s.save()
    # Püskül: tüküren çiçek
    s = Svg('puskul_stem', 40, 50, 3); s.path('M20 50C16 36 24 28 20 10', stroke='#1f4a3a', sw=7); s.path('M20 50C16 36 24 28 20 10', stroke='#5fae58', sw=4); s.path('M19 44C8 46 3 38 4 32C12 32 18 36 19 44Z', '#4c9a50', stroke='#1f4a3a', sw=1.3); s.path('M21 44C32 46 37 38 36 32C28 32 22 36 21 44Z', '#6fbb55', stroke='#1f4a3a', sw=1.3); s.save()
    s = Svg('puskul_head', 46, 42, 3)
    for i in range(7): a = math.radians(100 + i * 27); s.ell(20 + math.cos(a) * 12, 21 + math.sin(a) * 12, 9, 5.4, '#ffcf5c' if i % 2 else '#ff9a4d', rot=math.degrees(a), stroke='#6a2a3a', sw=1.2)
    s.ell(22, 21, 13, 12.6, '#6a2a3a'); s.ell(22, 21, 11.4, 11, s.rad([(0, '#e86a7a'), (1, '#a83358')], .4, .35, .7)); s.path('M30 14C40 13 45 17 44 21C45 26 40 29 30 28Z', '#6a2a3a'); s.ell(40.5, 21, 2.6, 5, '#2a0f20'); s.ell(24, 16, 3, 3.5, '#fff4dc'); s.ell(25.2, 16.6, 1.4, 2, '#2a1424'); s.path('M19 11L28 13.5', stroke='#6a2a3a', sw=2); s.save()
    s = Svg('seed', 16, 16, 3); s.ell(8, 8, 7, 7, '#5a1f45'); s.ell(8, 8, 5.4, 5.4, '#ff8f5a'); s.ell(6.4, 6.2, 1.8, 1.4, '#ffe0b0'); s.save()
    # Yay eğreltisi
    s = Svg('spring', 64, 56, 3); s.path('M10 56Q14 46 32 46T54 56Z', '#1f5a40'); s.path('M32 52C32 44 20 42 22 34C24 26 44 30 42 20C40 8 20 8 22 19C23 26 34 25 33 18.5', stroke='#174a38', sw=10); s.path('M32 52C32 44 20 42 22 34C24 26 44 30 42 20C40 8 20 8 22 19C23 26 34 25 33 18.5', stroke='#8ede5a', sw=6); s.path('M31 49C30 43 19 41 21 34', stroke='#e2ffa0', sw=1.8, op=.8); s.path('M36 11Q29 9 25 13', stroke='#e2ffa0', sw=1.8, op=.8); s.path('M30 52C16 54 8 48 6 42C16 40 26 44 30 52Z', '#4caf50', stroke='#174a38', sw=1.4); s.path('M34 52C48 54 56 48 58 42C48 40 38 44 34 52Z', '#6cc452', stroke='#174a38', sw=1.4); s.save()
    # Kapı, anahtar, çan çiçeği, geçit
    s = Svg('gate', 32, 160, 3)
    for x, ph in ((8, 0), (16, 1), (24, 2)): 
        d = smooth([(x + math.sin(i * 1.1 + ph * 2) * 5, i * 16) for i in range(11)], False); s.path(d, stroke='#2e1a2c', sw=10); s.path(d, stroke=['#8a5a4a', '#a8735a', '#75483f'][ph], sw=6.4)
    for y in (30, 74, 120): s.path(f'M4 {y}Q16 {y+9} 28 {y}', stroke='#2e1a2c', sw=7); s.path(f'M4 {y}Q16 {y+9} 28 {y}', stroke='#63c78a', sw=3.6)
    s.save()
    for n, c in (('switch_off', '#ff6f61'), ('switch_on', '#7bf0a0')):
        s = Svg(n, 48, 56, 3); s.ell(24, 22, 23, 22, s.rad([(0, c + '88'), (1, c + '00')])); s.path('M24 56Q21 44 24 32', stroke='#1f4a3a', sw=5); s.path('M24 56Q21 44 24 32', stroke='#5fae58', sw=2.6); s.path('M9 24C10 10 18 6 24 6C30 6 38 10 39 24C38 34 32 37 24 37C16 37 10 34 9 24Z', '#3b2130'); s.path('M11 24C12 12 19 8 24 8C29 8 36 12 37 24C36 32 31 35 24 35C17 35 12 32 11 24Z', c); s.path('M24 14V24L30 28', stroke='#fff', sw=3); s.save()
    s = Svg('chime', 48, 60, 3); s.path('M24 2C22 10 26 12 24 18', stroke='#1f4a3a', sw=4); s.path('M24 14C36 14 37 30 44 42Q38 40 34 45Q29 40 24 46Q19 40 14 45Q10 40 4 42C11 30 12 14 24 14Z', '#3a2a66'); s.path('M24 16.4C34 17 35 30 40 39Q36 38 33.6 41.6Q29 37 24 42.6Q19 37 14.4 41.6Q12 38 8 39C13 30 14 17 24 16.4Z', s.lin([(0, '#ffffff'), (1, '#c8b8ff')])); s.path('M17 36Q17 24 21 20', stroke='#ffffff', sw=2.4, op=.9); s.path('M24 40V50', stroke='#8a6a2a', sw=1.6); s.ell(24, 52, 4, 4, '#ffd45c', stroke='#8a4a1a', sw=1.2); s.save()
    s = Svg('door', 90, 110, 2); s.path('M6 110C0 60 14 8 45 6C78 8 90 60 84 110Z', '#33202e'); s.path('M11 110C7 62 19 13 45 11C72 13 83 62 79 110Z', s.lin([(0, '#a8735a'), (1, '#6a4240')])); s.path('M22 110C18 66 28 30 45 29C62 30 72 66 68 110Z', '#201430'); s.ell(45, 74, 21, 36, s.rad([(0, '#c9fff0'), (.4, '#59d8d0cc'), (1, '#2a5aa000')])); s.path('M14 40Q20 24 32 18M76 44Q72 26 60 19', stroke='#e0a880', sw=2.6, op=.7); s.path('M4 110Q10 98 20 104T44 106T72 104T88 110Z', '#5fae58'); s.save()
    s = Svg('log', 44, 112, 3)
    for i, y in enumerate((94, 74, 54, 34, 14)):
        x = 22 + (i % 2) * 3 - 1.5; s.ell(x, y + 8, 20, 11, '#33202e'); s.ell(x, y + 8, 18, 9.2, ['#a87a52', '#946444'][i % 2]); s.ell(x, y + 8, 11, 5.6, '#d8ab76'); s.ell(x, y + 8, 5.4, 2.7, '#a87a52'); s.path(f'M{x-15} {y+4}L{x-3} {y+9}L{x+4} {y+3}L{x+14} {y+11}', stroke='#33202e', sw=1.3, op=.7)
    s.path('M6 14Q14 2 24 6T42 12', stroke='#7cc64c', sw=6); s.save()
    s = Svg('plat', 112, 40, 3); s.path('M4 8Q56 2 108 8L104 24Q56 30 8 24Z', '#33202e'); s.path('M6.6 10Q56 4 105.4 10L102 21.6Q56 27 10 21.6Z', s.lin([(0, '#d79a64'), (1, '#8a5548')])); s.path('M12 14Q56 9 98 15M16 19Q50 16 92 20', stroke='#6a3f3a', sw=1.3, op=.7)
    for x in (22, 56, 90): s.path(f'M{x} 6V25', stroke='#ffd45c', sw=3.4); 
    s.path('M4 8Q56 2 108 8', stroke='#8ed04f', sw=4); s.path('M30 25Q34 34 30 39M74 25Q70 34 76 38', stroke='#4c9a50', sw=2.4); s.save()
    s = Svg('leafp', 100, 36, 3); s.path('M2 10C24 0 72 0 98 10C84 30 30 36 2 10Z', '#1f4a3a'); s.path('M6 11C26 3 72 3 93 11C80 27 32 32 6 11Z', s.lin([(0, '#c8f070'), (1, '#4c9a50')])); s.path('M6 11Q50 16 93 11M30 13L38 24M50 14L56 27M70 13L74 23M36 13L44 6M58 13L64 6', stroke='#2f7a48', sw=1.6); s.save()
    s = Svg('sign', 60, 66, 2); s.path('M8 66C4 40 8 12 30 8C52 12 56 40 52 66Z', '#3b4657'); s.path('M12 64C9 42 12 16 30 12C48 16 51 42 48 64Z', s.lin([(0, '#a8b8bc'), (1, '#6f8290')])); s.path('M20 34Q30 20 40 34T30 48Q24 46 26 40T33 38', stroke='#eafcff', sw=3.4); s.path('M6 66Q14 56 24 62T54 64V66Z', '#7cc64c'); s.save()
    s = Svg('thorn', 64, 40, 3); s.path('M-4 34C12 12 26 44 40 22S60 26 68 34', stroke='#33162c', sw=10); s.path('M-4 30C10 40 24 10 36 32S56 38 68 28', stroke='#33162c', sw=9); s.path('M-4 34C12 12 26 44 40 22S60 26 68 34', stroke='#9c3f68', sw=5.6); s.path('M-4 30C10 40 24 10 36 32S56 38 68 28', stroke='#7a2f5a', sw=5)
    for x, y, a in ((6, 24, -100), (15, 25, -70), (24, 30, -95), (34, 25, -110), (43, 22, -75), (52, 26, -95), (60, 29, -80)): c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); s.path(f'M{x-3.4} {y}L{x+c*17:.1f} {y+q*19:.1f}L{x+3.4} {y}Z', '#ffd9dc', stroke='#33162c', sw=1.2)
    s.save()
    # Boğum
    s = Svg('boss_body', 150, 150, 3); s.ell(75, 75, 72, 72, '#22122a')
    s.ell(75, 75, 68, 68, s.rad([(0, '#a8685a'), (.6, '#6f3f4e'), (1, '#3d2240')], .4, .3, .75))
    r = random.Random(4)
    for i in range(15):
        a = r.random() * math.tau; b = a + r.uniform(1.2, 2.6); q1, q2 = r.uniform(40, 66), r.uniform(40, 66)
        d = f'M{75+math.cos(a)*q1:.0f} {75+math.sin(a)*q1:.0f}Q{75+r.uniform(-34,34):.0f} {75+r.uniform(-34,34):.0f} {75+math.cos(b)*q2:.0f} {75+math.sin(b)*q2:.0f}'
        w = r.uniform(7, 13); s.path(d, stroke='#22122a', sw=w + 4); s.path(d, stroke=r.choice(['#8f5550', '#a8685a', '#74444e']), sw=w); s.path(d, stroke='#e0a080', sw=1.8, op=.45)
    for i in range(11): a = i / 11 * math.tau; s.path(f'M{75+math.cos(a-.09)*64:.0f} {75+math.sin(a-.09)*64:.0f}L{75+math.cos(a+.03)*75:.0f} {75+math.sin(a+.03)*75:.0f}L{75+math.cos(a+.11)*64:.0f} {75+math.sin(a+.11)*64:.0f}Z', '#5a3048')
    s.save()
    for n in ('angry', 'dazed'):
        s = Svg('boss_' + n, 90, 64, 3); s.path('M6 30C4 10 26 2 45 4C66 2 86 10 84 30C84 50 66 60 45 60C24 60 6 50 6 30Z', '#22122a'); s.path('M10 30C9 14 28 7 45 8C63 7 81 14 80 30C80 47 64 56 45 56C26 56 10 47 10 30Z', '#e8c9a0')
        for x, m in ((29, 1), (61, -1)):
            if n == 'angry': s.ell(x, 29, 9, 8, '#22122a'); s.ell(x, 30, 5.4, 5.4, '#ffb52e'); s.ell(x, 30, 2, 4, '#22122a'); s.path(f'M{x-13*m} 14L{x+11*m} 24', stroke='#22122a', sw=7)
            else: s.path(f'M{x-7} 23L{x+7} 35M{x+7} 23L{x-7} 35', stroke='#22122a', sw=4.4)
        s.path('M28 45L34 41L40 47L46 41L52 47L58 41L63 45' if n == 'angry' else 'M36 47Q45 40 54 47', stroke='#22122a', sw=3.6); s.path('M16 20Q24 12 36 11', stroke='#fff6e0', sw=2.6, op=.7); s.save()
    s = Svg('boss_core', 70, 70, 3); s.ell(35, 35, 35, 35, s.rad([(0, '#ffffff'), (.25, '#fff0a0'), (.55, '#ff9a3caa'), (1, '#ff5a3c00')])); s.save()
    # Ortak efekt dokuları
    s = Svg('glow', 128, 128, 1); s.ell(64, 64, 64, 64, s.rad([(0, '#ffffffff'), (.35, '#ffffff77'), (1, '#ffffff00')])); s.save()
    s = Svg('puff', 48, 48, 2)
    for x, y, q in ((16, 28, 12), (30, 30, 13), (23, 18, 13)): s.ell(x, y, q, q, '#ffffff')
    s.save()
    s = Svg('leafbit', 20, 12, 3); s.path('M1 6C5 0 14 0 19 6C14 12 5 12 1 6Z', '#ffffff'); s.path('M2 6H17', stroke='#9a9a9a', sw=1); s.save()
    s = Svg('butterfly', 14, 16, 4); s.path('M1 8C2 0 12 -1 13 4C13 8 6 9 1 8C6 9 11 11 9 14C6 17 1 13 1 8Z', '#ffffff'); s.ell(8, 4.5, 2, 1.6, '#00000033'); s.save()
    s = Svg('streak', 128, 16, 1); s.path('M0 8Q64 0 128 8Q64 16 0 8Z', s.lin([(0, '#ffffff00'), (.6, '#ffffffcc'), (1, '#ffffff00')], 0, 0, 1, 0)); s.save()
    for v in range(3):
        s = Svg(f'cloud{v}', 320, 130, 1); r = random.Random(20 + v); g = s.lin([(0, '#ffffffff'), (.6, '#ffffffdd'), (1, '#ffffff33')])
        for i in range(9): x = 50 + i * 27; q = 26 + 30 * math.sin(math.pi * (i + 1) / 10) * r.uniform(.7, 1.15); s.path(blob(x, 104 - q * .72, q, q * .78, 9, .07, r), '#ffffff', op=.92)
        s.ell(160, 102, 142, 15, '#ffffff', .85); s.save()

def icon():
    s = Svg('../icon', 128, 128, 8)
    s.path('M0 0H128V128H0Z', s.lin([(0, '#2f9fb4'), (.6, '#8fd6b8'), (1, '#f6e6a8')])); s.ell(64, 66, 60, 60, s.rad([(0, '#fff6cc'), (1, '#fff6cc00')])); s.path('M0 104Q40 84 128 100V128H0Z', '#4aa85a'); s.path('M0 104Q40 84 128 100V106Q50 92 0 111Z', '#b8e05a')
    inner = lambda n: open(os.path.join(OUT, n + '.svg')).read().split('>', 1)[1].rsplit('</svg>', 1)[0]
    s.b.append(f'<g transform="translate(56 50) rotate(-152) scale(.98 1.1) translate(-4 -14)">{inner("hero_wing")}</g><g transform="translate(66 48) rotate(-48) scale(.9 1.05) translate(-4 -14)">{inner("hero_wing")}</g><g transform="translate(26 36) scale(1.58)">{inner("hero_body")}</g><g transform="translate(64.5 65) scale(1.45)">{inner("hero_eye_open")}</g>')
    s.save()
if __name__ == '__main__':
    hero(); things()
    for t, P in TH.items(): props(t, P); terrain(t, P); backdrop(t, P)
    icon()
    print(len(os.listdir(OUT)), 'varlık')
