class_name Levels
## Bölüm kataloğu. Yeni bölüm eklemek için buraya kimlik ve kurucu işlev ekle.
const ORDER := ["1-1", "1-2", "1-3", "1-B"]
const INFO := {
	"1-1": {"title": "Uyanış Yamaçları", "sub": "Rüzgârın ilk nefesi", "theme": "sabah"},
	"1-2": {"title": "Şelale Geçidi", "sub": "Suyun üstünde seken tohum", "theme": "selale"},
	"1-3": {"title": "Boğumlu Kökler", "sub": "Gün batımında uyanan dev", "theme": "gunbatimi"},
	"1-B": {"title": "Yıldız Koşusu", "sub": "Yalnız rüzgâr kadar hızlılara", "theme": "gece"},
}
const BONUS_BELLS := 6

static func make(id: String) -> LevelData:
	match id:
		"1-1": return _uyanis()
		"1-2": return _selale()
		"1-3": return _kokler()
		_: return _yildiz()

static func _new(id: String, par: float) -> Builder:
	return Builder.new(id, INFO[id].title, INFO[id].sub, INFO[id].theme, par)

# ------------------------------------------------------------------ 1-1
static func _uyanis() -> LevelData:
	var b := _new("1-1", 75.0)
	b.base = 1500.0; b.L.kill_y = 1350.0
	b.L.start = Vector2(-280, 0)
	b.box(-640, -480, -900, 1500, 0)
	var g := b.pen(-480, 0)
	# Çayır: yürü, zıpla
	b.hint(-150, 0, "move")
	g.flat(560).hump(480, -64).coins(7).flat(120)
	b.hint(g.x - 60, g.y, "jump")
	g.step(-58).flat(200).coins(3).step(-58).flat(420)
	b.walker(g.x - 160, g.y, 90)
	b.ledge(g.x - 330, g.y - 98, 120); b.row(g.x - 365, g.y - 124, 3)
	b.ledge(g.x - 170, g.y - 190, 112); b.row(g.x - 204, g.y - 216, 3)
	b.island(g.x - 40, g.y - 285, 200, 80); b.bell(g.x + 70, g.y - 320, 0); b.hint(g.x - 330, g.y - 98, "double")
	g.step(60).flat(220)
	# Büyük yokuş: yuvarlan, kütüğü kır, rampadan uç
	b.hint(g.x - 70, g.y, "roll")
	g.ease(680, 350).coins(10).flat(140)
	b.brk(g.x - 20, g.y)
	g.flat(80).ramp(232, -124).coins(4)
	b.arc(g.x + 20, g.y - 60, 470, 110, 9)
	var lip := g.y
	g.step(300).flat(480)                      # alt yol: sakin çukur
	b.row(g.x - 420, g.y - 26, 6); b.walker(g.x - 260, g.y, 110); b.heart(g.x - 440, g.y - 30)
	b.spring(g.x - 50, g.y, -1010)
	g.step(lip + 30.0 - g.y).flat(460)
	b.check(g.x - 330, g.y)
	b.shrine(g.x - 130, g.y, "dash")
	b.hint(g.x - 30, g.y, "dash")
	g.gap(300).flat(240); b.arc(g.x - 540, g.y - 60, 300, 60, 7)
	b.walker(g.x - 100, g.y, 80)
	g.hump(440, -96).coins(6).flat(120)
	# Kök mağarası: üstten geç ya da deliğe dal
	g.set_thick(150.0)
	var cx := g.x
	var cy := g.y + 430.0
	g.flat(240)
	b.row(g.x + 64, g.y + 40, 1); b.row(g.x + 64, g.y + 100, 1); b.row(g.x + 64, g.y + 160, 1)
	g.gap(136).flat(200).hump(420, -70).coins(6).flat(260)
	b.spitter(g.x - 130, g.y); b.flyer(g.x - 500, g.y - 150)
	var ex := g.x
	g.gap(128)
	g.set_thick(-1.0)
	var c := b.pen(cx, cy); c.mat = 1; c.thick = 700.0
	c.flat(380).hump(360, -50).coins(5).flat(300).hump(240, 40).flat(ex + 128.0 - cx - 1280.0).end()
	b.back(cx - 6, ex + 134, g.y + 60, cy + 60)
	b.brk(cx + 170, cy, 36, 130); b.box(cx + 144, cx + 200, g.y + 120, cy - 130); b.bell(cx + 70, cy - 34, 1); b.row(cx + 40, cy - 90, 3)
	b.snail(cx + 830, cy, 90); b.hint(cx + 620, cy, "snail")
	b.spring(ex + 64, cy, -1080); b.row(ex + 64, cy - 150, 1); b.row(ex + 64, cy - 220, 1); b.row(ex + 64, cy - 290, 1)
	b.door(cx + 1130, cy, "a")
	# Rüzgâr Yolu
	g.flat(300)
	b.check(g.x - 200, g.y); b.hint(g.x - 50, g.y, "stream")
	g.ease(760, 430).coins(10).flat(340)
	var sx := g.x - 230
	var sy := g.y - 24
	b.stream(sx, sy, [Vector2(0, 0), Vector2(180, -14), Vector2(360, -130), Vector2(400, -330), Vector2(250, -420), Vector2(150, -290), Vector2(320, -170), Vector2(620, -330), Vector2(840, -620), Vector2(1060, -720)], 430.0, 16)
	# Gök adaları (üst yol)
	b.island(sx + 1150, sy - 600, 340, 130); b.row(sx + 1200, sy - 630, 6)
	b.island(sx + 1600, sy - 650, 220, 110); b.bell(sx + 1710, sy - 686, 2); b.flyer(sx + 1540, sy - 700, 20, 30)
	b.island(sx + 1950, sy - 560, 300, 120); b.row(sx + 1990, sy - 590, 6)
	b.arc(sx + 2260, sy - 600, 420, 60, 8)
	# Gölet: sekerek ya da yüzerek geç
	b.hint(g.x - 40, g.y, "skim")
	b.water(g.x, g.x + 560, g.y + 16, g.y + 170)
	b.row(g.x + 60, g.y - 6, 10, 48.0)
	g.step(170).flat(560); b.row(g.x - 420, g.y - 30, 7, 48.0)
	g.step(-170).flat(260); b.snail(g.x - 110, g.y, 70)
	# Yaprak köprü
	for i in 4: b.leaf(g.x + 90 + i * 140, g.y - 10 - i * 14)
	b.arc(g.x + 60, g.y - 80, 520, 30, 8)
	b.flyer(g.x + 300, g.y - 120, 110)
	g.gap(600, -50).flat(320)
	b.check(g.x - 240, g.y)
	b.walker(g.x - 60, g.y, 60)
	# Son iniş
	g.ease(720, 330).coins(12).flat(100).ramp(208, -96).coins(4)
	b.arc(g.x + 10, g.y - 60, 330, 90, 7)
	g.step(140).ease(500, 90).coins(6).flat(860)
	b.goal(g.x - 520, g.y)
	b.box(g.x, g.x + 160, g.y - 900, 1500, 0); g.end()
	b.bonus_room(1000, -2600, "a")
	return b.done()

# ------------------------------------------------------------------ 1-2
static func _selale() -> LevelData:
	var b := _new("1-2", 80.0)
	b.base = 1900.0; b.L.kill_y = 1750.0
	b.L.start = Vector2(-240, 0)
	b.box(-640, -480, -900, 1900, 0)
	var g := b.pen(-480, 0)
	g.flat(560).ease(460, 210).coins(7)
	b.walker(20, 0, 60)
	# Nehir: hızlıysan üstünden sek, yavaşsan dal
	b.water(g.x, g.x + 760, g.y + 14, g.y + 220, 40.0)
	b.row(g.x + 60, g.y - 8, 14, 48.0)
	g.step(220).flat(300).hump(240, -60).coins(5).flat(220); b.heart(g.x - 90, g.y - 34)
	g.step(-220).flat(260)
	b.check(g.x - 180, g.y)
	# Şelale tırmanışı: arkasında gizli oyuk
	var fx := g.x
	var fy := g.y
	b.plat(fx - 40, fy - 130, 0, 70, 4.4)
	b.ledge(fx - 190, fy - 230, 120); b.row(fx - 224, fy - 256, 3)
	b.plat(fx - 60, fy - 340, 70, 0, 5.0, 0.25)
	b.fall(fx + 150, fy - 470, fy + 4, 190)
	g.flat(250).coins(4)                        # şelalenin arkasına giriş
	b.box(fx + 40, fx + 250, fy - 470, fy - 120, 1)
	b.back(fx + 40, fx + 256, fy - 130, fy + 10)
	b.bell(fx + 215, fy - 34, 0)
	g.step(-470).flat(360)
	b.walker(g.x - 170, g.y, 90)
	b.check(g.x - 300, g.y)
	# Süzülme tapınağı ve büyük vadi
	b.shrine(g.x - 60, g.y, "glide")
	g.flat(150); b.hint(g.x - 60, g.y, "glide")
	var vx := g.x
	var vy := g.y
	b.draft(vx + 330, vx + 500, vy - 330, vy + 640, 340.0)
	b.draft(vx + 960, vx + 1130, vy - 420, vy + 640, 360.0)
	b.arc(vx + 20, vy - 40, 330, 40, 6); b.row(vx + 415, vy - 60, 1); b.row(vx + 415, vy - 130, 1); b.row(vx + 415, vy - 200, 1)
	b.island(vx + 620, vy - 40, 230, 130); b.spitter(vx + 770, vy - 40); b.row(vx + 660, vy - 66, 3)
	b.island(vx + 1190, vy - 420, 200, 100); b.bell(vx + 1290, vy - 456, 1); b.row(vx + 1045, vy - 260, 1); b.row(vx + 1045, vy - 330, 1)
	b.flyer(vx + 1240, vy - 90, 50, 20)
	# Vadi tabanı: su yolu
	g.step(640).flat(260).coins(4)
	b.water(g.x, g.x + 700, g.y + 14, g.y + 190, 70.0)
	b.snail(g.x - 130, g.y, 70)
	g.step(190).flat(700); b.row(g.x - 600, g.y - 40, 10, 50.0)
	g.step(-190).flat(420); b.spring(g.x - 60, g.y, -1120); b.row(g.x - 60, g.y - 200, 1); b.row(g.x - 60, g.y - 280, 1); b.row(g.x - 60, g.y - 360, 1)
	b.ledge(g.x - 60, g.y - 330, 120); b.spring(g.x - 60, g.y - 330, -1120)
	g.step(-640 + 40).flat(460)
	b.check(g.x - 360, g.y)
	# Çan çiçekleri: kalın sesten inceye
	b.hint(g.x - 220, g.y, "chime")
	g.flat(520)
	b.ledge(g.x - 400, g.y - 100, 104); b.ledge(g.x - 200, g.y - 180, 104)
	b.chime(g.x - 200, g.y - 206, "melodi", 0, 3)
	b.chime(g.x - 480, g.y - 26, "melodi", 1, 3)
	b.chime(g.x - 400, g.y - 126, "melodi", 2, 3)
	# Üst raf: melodi kapısının ardında çan
	b.box(g.x - 60, g.x + 240, g.y - 330, g.y - 160, 1)
	b.ledge(g.x - 120, g.y - 262, 72)
	b.box(g.x - 60, g.x + 240, g.y - 520, g.y - 480, 1); b.box(g.x + 216, g.x + 240, g.y - 484, g.y - 330, 1)
	b.back(g.x - 60, g.x + 236, g.y - 490, g.y - 320)
	b.gate(g.x - 30, g.y - 330, "melodi", 28, 150)
	b.bell(g.x + 150, g.y - 366, 2); b.row(g.x + 30, g.y - 356, 3)
	# Zamanlı kapı: anahtar + yokuş + hız
	g.flat(330)
	b.hint(g.x - 200, g.y, "timer"); b.switch_(g.x - 60, g.y - 24, "hiz", 3.2)
	g.ease(700, 300).coins(10).flat(180)
	b.gate(g.x - 40, g.y, "hiz", 28, 260)
	b.box(g.x - 60, g.x + 16, g.y - 700, g.y - 260, 1)
	# Yavaş yol: kapı kaçtıysa basamaklar yukarıdan aşar
	b.ledge(g.x - 150, g.y - 100, 100); b.ledge(g.x - 290, g.y - 200, 100)
	b.plat(g.x - 180, g.y - 420, 0, 130, 5.0, 0.0, 110); b.plat(g.x - 180, g.y - 640, 0, 60, 4.0, 0.3, 90)
	g.flat(120).ramp(240, -130).coins(4)
	b.arc(g.x + 10, g.y - 70, 420, 120, 9)
	# Akıntı geçidi
	var y2 := g.y
	b.stream(g.x + 60, y2 - 110, [Vector2(0, 0), Vector2(200, -130), Vector2(460, -120), Vector2(640, 40), Vector2(860, 60), Vector2(1080, -120), Vector2(1320, -160)], 400.0, 14)
	g.step(230).flat(240); b.spring(g.x - 40, g.y, -900); b.walker(g.x - 160, g.y, 50)
	b.plat(g.x + 170, g.y - 150, 90, 0, 5.0); b.plat(g.x + 480, g.y - 190, 0, 90, 4.6, 0.4); b.leaf(g.x + 690, g.y - 190); b.leaf(g.x + 830, g.y - 220)
	b.flyer(g.x + 330, g.y - 300, 70); b.row(g.x + 640, g.y - 250, 6)
	g.gap(960, -200).flat(300)
	b.check(g.x - 180, g.y); b.door(g.x - 50, g.y, "b")
	# Son koşu: çağlayan göl
	g.ease(820, 400).coins(12)
	b.water(g.x, g.x + 640, g.y + 14, g.y + 170, 60.0); b.row(g.x + 60, g.y - 8, 11, 50.0)
	g.step(170).flat(640); b.spring(g.x - 60, g.y, -760)
	g.step(-170).flat(180).hump(420, -80).coins(6).flat(860)
	b.goal(g.x - 520, g.y)
	b.box(g.x, g.x + 160, g.y - 900, 1900, 0); g.end()
	b.fall(vx + 80, vy + 20, vy + 646, 90)
	b.bonus_room(1000, -3200, "b")
	return b.done()

# ------------------------------------------------------------------ 1-3
static func _kokler() -> LevelData:
	var b := _new("1-3", 120.0)
	b.base = 1700.0; b.L.kill_y = 1550.0
	b.L.start = Vector2(-240, 0)
	b.box(-640, -480, -900, 1700, 0)
	var g := b.pen(-480, 0)
	g.flat(520).waves(720, -74, 2).coins(10).flat(160)
	b.walker(560, 0, 60); b.spitter(g.x - 60, g.y)
	# Dikenli çukurlar: hızla aş
	g.step(46).flat(150); b.thorn(g.x - 75, g.y, 140); g.step(-46).flat(220)
	b.arc(g.x - 390, g.y - 60, 190, 60, 5); b.snail(g.x - 110, g.y, 60)
	g.step(46).flat(240); b.thorn(g.x - 120, g.y, 230); g.step(-46).flat(260)
	b.arc(g.x - 520, g.y - 70, 280, 80, 7)
	b.check(g.x - 170, g.y)
	# Oyuk gövde: duvardan duvara tırman
	var tx := g.x
	var ty := g.y
	g.flat(420)
	b.box(tx + 60, tx + 124, ty - 860, ty - 120, 2)
	b.back(tx + 90, tx + 330, ty - 860, ty + 10, 2)
	b.hint(tx + 20, ty, "wall")
	for i in 6: b.row(tx + (165 if i % 2 == 0 else 255), ty - 130 - i * 105, 1)
	b.leaf(tx + 210, ty - 300, 72); b.leaf(tx + 210, ty - 560, 72)
	b.box(tx - 150, tx + 60, ty - 700, ty - 560, 2)
	g.step(-760).flat(120)
	# Gövdenin tepesi: sol dalda çan
	b.ledge(tx - 10, ty - 860, 130); b.bell(tx - 50, ty - 896, 0)
	g.flat(300); b.check(g.x - 250, g.y); b.flyer(g.x - 40, g.y - 90, 60)
	# Vızvız zinciri: düşmandan düşmana sek
	for i in 4: b.flyer(g.x + 150 + i * 170, g.y - 10 - (i % 2) * 30, 14, 8, 3.0); 
	b.arc(g.x + 60, g.y - 90, 720, 20, 9)
	b.draft(g.x + 250, g.x + 420, g.y - 200, g.y + 560, 320.0); b.draft(g.x + 640, g.x + 790, g.y - 200, g.y + 560, 320.0)
	var ox := g.x
	var oy := g.y
	g.step(560).flat(880).coins(8); b.walker(g.x - 600, g.y, 100); b.spitter(g.x - 340, g.y); b.bell(g.x - 830, g.y - 34, 1); b.snail(g.x - 160, g.y, 70)
	g.step(-560).flat(300)
	b.check(g.x - 200, g.y)
	# Kök kaydırağı ve Rüzgâr Yolu
	g.ease(900, 520).coins(14).flat(260)
	b.stream(g.x - 140, g.y - 24, [Vector2(0, 0), Vector2(200, -20), Vector2(420, -160), Vector2(500, -400), Vector2(380, -560), Vector2(560, -700), Vector2(860, -640), Vector2(1100, -560)], 450.0, 16)
	b.thorn(g.x + 40 + 60, g.y + 46, 110); g.step(46).flat(200); g.step(-46).flat(200)
	b.walker(g.x - 100, g.y, 70)
	g.hump(500, -110).coins(6).flat(120); b.spitter(g.x - 50, g.y)
	b.leaf(g.x + 100, g.y - 30); b.leaf(g.x + 250, g.y - 70); b.plat(g.x + 430, g.y - 90, 80, 0, 4.4)
	b.flyer(g.x + 250, g.y - 180, 90)
	b.island(g.x - 260, g.y - 470, 300, 120); b.row(g.x - 200, g.y - 496, 6)
	b.island(g.x + 190, g.y - 520, 180, 100); b.bell(g.x + 280, g.y - 556, 2)
	b.island(g.x + 480, g.y - 430, 200, 100); b.door(g.x + 580, g.y - 430, "c")
	g.gap(620, -60).flat(420)
	b.check(g.x - 260, g.y); b.heart(g.x - 140, g.y - 34)
	# Boğum'un çanağı
	var ax := g.x
	var e := b.gate(ax + 20, g.y, "boss_in", 32, 420); e.st = 1; e.t = -1.0
	b.hint(ax - 80, g.y, "boss")
	g.flat(80).ease(420, 230).flat(420).ease(420, -230).flat(80)
	b.L.boss = {"x0": ax + 40, "x1": g.x - 40, "y0": g.y - 700.0, "cx": (ax + g.x) * 0.5}
	b.ent(Ent.BOSS, (ax + g.x) * 0.5 + 120, g.y + 230, {"gy": g.y + 230}).hp = 4
	b.gate(g.x - 20, g.y, "boss_out", 32, 420)
	b.box(ax - 8, ax + 48, g.y - 1100, g.y - 420, 2); b.box(g.x - 48, g.x + 8, g.y - 1100, g.y - 420, 2)
	g.flat(960); b.row(g.x - 860, g.y - 26, 8)
	b.goal(g.x - 520, g.y)
	b.box(g.x, g.x + 160, g.y - 1100, 1700, 0); g.end()
	b.bonus_room(1000, -3200, "c")
	return b.done()

# ------------------------------------------------------------------ 1-B
static func _yildiz() -> LevelData:
	var b := _new("1-B", 48.0)
	b.base = 3600.0; b.L.kill_y = 3400.0
	b.L.start = Vector2(-300, 0)
	b.box(-640, -480, -900, 3600, 0)
	var g := b.pen(-480, 0)
	g.flat(420).ease(900, 520).coins(16).flat(100).ramp(240, -120).coins(4)
	b.arc(g.x + 20, g.y - 70, 560, 150, 12)
	g.gap(520, 160).ease(640, 300).coins(10).waves(1200, -80, 3).coins(16)
	b.brk(g.x + 200, g.y); b.brk(g.x + 420, g.y)
	g.flat(600)
	b.stream(g.x - 40, g.y - 26, [Vector2(0, 0), Vector2(240, -20), Vector2(480, -200), Vector2(460, -430), Vector2(240, -460), Vector2(220, -260), Vector2(480, -120), Vector2(800, -160), Vector2(1050, -420), Vector2(1400, -520), Vector2(1700, -380)], 380.0, 26)
	g.flat(260); b.water(g.x, g.x + 1300, g.y + 14, g.y + 190, 120.0); b.row(g.x + 60, g.y - 8, 24, 50.0); b.bell(g.x + 650, g.y + 130, 0)
	g.step(190).flat(1300); b.spring(g.x - 60, g.y, -840)
	g.step(-190).flat(300)
	b.check(g.x - 180, g.y)
	g.ease(900, 520).coins(14).flat(60).ramp(260, -150).coins(4)
	b.bell(g.x + 330, g.y - 330, 1); b.arc(g.x + 20, g.y - 80, 640, 190, 12)
	g.gap(560, 200).ease(700, 260).coins(10).flat(200).hump(500, -120).coins(8)
	b.flyer(g.x + 160, g.y - 40, 10); b.flyer(g.x + 330, g.y - 60, 10); b.flyer(g.x + 500, g.y - 60, 10)
	g.gap(660, 40).ease(800, 420).coins(12).flat(100)
	b.stream(g.x, g.y - 26, [Vector2(0, 0), Vector2(260, -30), Vector2(520, -240), Vector2(760, -500), Vector2(1040, -520), Vector2(1240, -380)], 420.0, 14)
	b.island(g.x + 1330, g.y - 300, 260, 110); b.bell(g.x + 1460, g.y - 336, 2)
	g.flat(520).waves(1200, -90, 3).coins(18).ease(600, 160).coins(8).flat(900)
	b.goal(g.x - 520, g.y)
	b.box(g.x, g.x + 160, g.y - 900, 3600, 0); g.end()
	return b.done()
