# FIRIL – Rüzgârın Tohumu

Godot 4.6.1 ile yazılmış, özgün 2B platform oyunu. Karakter, dünya, çizimler, müzik ve bölümler bu proje için üretildi.

![Açılış ekranı](docs/ekran/acilis.webp)

## Ekran görüntüleri

| | |
|---|---|
| ![1-1 Uyanış Yamaçları](docs/ekran/uyanis-yamaclari.webp) 1-1 Uyanış Yamaçları | ![1-2 Şelale Geçidi](docs/ekran/selale-gecidi.webp) 1-2 Şelale Geçidi |
| ![1-3 Boğumlu Kökler](docs/ekran/bogumlu-kokler.webp) 1-3 Boğumlu Kökler | ![Boss Boğum](docs/ekran/bogum-boss.webp) Boss: Boğum |
| ![1-B Yıldız Koşusu](docs/ekran/yildiz-kosusu.webp) 1-B Yıldız Koşusu | ![Dolap](docs/ekran/dolap.webp) Dolap (kostümler) |

Dokunmatik düğmeler, Android emülatöründe:

![Android dokunmatik düğmeler](docs/ekran/android-dokunmatik.webp)

## Çalıştırma

Godot 4.6.1 ile klasörü açıp F5'e basın ya da:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

| Eylem | Klavye | Dokunmatik |
|---|---|---|
| Koş | A / D veya ← / → | Ok düğmeleri |
| Zıpla, çift zıpla, duvardan sek | Boşluk veya W | Yukarı ok |
| Yuvarlan, kay | S veya ↓ | Sarmal |
| Rüzgâr atılımı (1-1'de açılır) | Shift veya K | Çift ok |
| Etkileşim, süzülme | E veya L | E |
| Mola | Esc veya P | II |

Tuşlar ayarlardan değişir. Oyun kolu desteklenir ama gerçek bir kolla denenmedi.

## İçerik

- Bir dünya (Yeşil Vadiler): 1-1 Uyanış Yamaçları, 1-2 Şelale Geçidi, 1-3 Boğumlu Kökler (boss) ve 6 çanla açılan 1-B Yıldız Koşusu.
- Diğer beş dünya haritada "yapım aşamasında" görünür. İçerikleri yoktur.

## Klasörler

| Yol | Görev |
|---|---|
| `scripts/sim` | Fizik ve kurallar. Çizimden bağımsız, saniyede 120 adım, belirlenimci |
| `scripts/levels` | Bölümler ve bölüm kurma dili |
| `scripts/view` | Çizim, kamera, parçacık |
| `scripts/ui` | Menüler, gösterge, dokunmatik düğmeler, uygulama akışı |
| `scripts/core` | Kayıt, girdi, ses |
| `tools` | Görsel/ses üretimi, derleme, ölçüm |
| `tests` | Otomatik testler ve bölüm kayıtları |

## Görsel ve ses değiştirme

- **Görsel:** `assets/art/ad.svg` yanına aynı adla `ad.png` koyun, oyun PNG'yi kullanır. SVG'ler `tools/art.py` ile üretilir.
- **Ses:** `assets/audio/ad.ogg` dosyasını aynı adla değiştirin. `s_` efekt, `a_` ortam, `m_` müziktir. Her müziğin `_a`, `_b`, `_c` katmanları aynı uzunlukta olmalıdır. Hız arttıkça katmanlar eklenir.
- **Yazı tipleri:** Grandstander ve Alegreya Sans (OFL, lisansları `assets/fonts` içinde).

## Test

```bash
tests/run.sh
```

Fizik, kayıt, dört bölümün baştan sona bitirilmesi ve rastgele girdiyle arazi taşması sınanır. Bir bölümü ya da fiziği değiştirirseniz bitirme kaydını yeniden üretin:

```bash
tools/solve_all.sh
```

Android ve iOS için: [docs/MOBIL.md](docs/MOBIL.md)
