# Android ve iOS

Gereken: Godot 4.6.1 ve aynı sürümün dışa aktarma şablonları. Android için Android SDK ve JDK 17, iOS için Xcode.
Betikler kişisel Godot ayarlarınıza dokunmaz, `build/home` altında ayrı ayar kullanır.

## Android

```bash
tools/build_apk.sh
```

`build/firil-debug.apk` üretir. Test imzalıdır (arm64 + armv7).

```bash
tools/build_aab.sh
```

`build/firil.aab` üretir. **Anahtar verilmezse test imzası kullanılır ve Google Play bunu kabul etmez.**

### Mağaza imzası

1. Bir kez anahtar oluşturun ve proje dışında yedekleyin:

```bash
keytool -genkeypair -v -keystore ~/firil-upload.jks -alias firil -keyalg RSA -keysize 2048 -validity 10000
```

2. `FIRIL_KEYSTORE`, `FIRIL_KEY_ALIAS` ve `FIRIL_KEY_PASS` ortam değişkenlerini kendi kabuğunuzda tanımlayıp `tools/build_aab.sh` çalıştırın. Parolayı depoya yazmayın.
3. Play Console'da uygulamayı oluşturun, Play App Signing'i açın, AAB'yi iç test kanalına yükleyin.
4. Her yüklemede `export_presets.cfg` içindeki `version/code` değerini artırın. Play'in güncel hedef API şartını yüklemeden önce kontrol edin.

## iOS

```bash
tools/build_ios.sh
```

`build/ios/firil.xcodeproj` üretir. Klasör her seferinde yeniden oluşur, kalıcı değişiklikleri `export_presets.cfg` içinde yapın.

### İmzalama

1. **Hesap:** Kendi iPhone'unuzda denemek için ücretsiz Apple hesabı yeter. TestFlight ve App Store için Apple Developer Program üyeliği gerekir.
2. **Ekip kimliği:** developer.apple.com → Membership sayfasındaki 10 karakterli Team ID. Projeyi onunla üretin:

```bash
TEAM=ABCDE12345 tools/build_ios.sh
```

3. **Bundle ID:** `com.firil.oyun` başkasına aitse `export_presets.cfg` içinde kendinize ait bir kimlikle değiştirin.
4. **Sertifika ve provisioning:** Xcode → Settings → Accounts'tan giriş yapın. Projede *firil* hedefi → Signing & Capabilities → "Automatically manage signing" açık olsun, ekibinizi seçin. Xcode, geliştirme ve dağıtım sertifikalarını ve profilleri kendisi oluşturur.
   Elle yönetecekseniz: developer.apple.com'da App ID, "Apple Distribution" sertifikası ve "App Store Connect" profili oluşturup hedefte seçin.
5. **Cihazda çalıştırma:** iPhone'da Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu'nu açın, Xcode'da cihazı seçip Run'a basın.
6. **App Store:** App Store Connect'te uygulama kaydı açın. Xcode'da hedefi "Any iOS Device" yapın, yapılandırmayı Release seçin, Product → Archive → Distribute App. Her yüklemede `application/version` değerini artırın.
7. Mağaza için ayrıca ekran görüntüleri, gizlilik politikası adresi, yaş derecelendirmesi ve gizlilik beyanı gerekir. Oyun ağ kullanmaz ve veri toplamaz.

### Godot 4.6 iOS yaması

Godot 4.6'da iOS duraklatma ve arka plan bildirimleri oyuna ulaşmıyor ([godotengine/godot#115936](https://github.com/godotengine/godot/issues/115936)). `tools/ios/firil_lifecycle.mm` bunları iletir ve `build_ios.sh` tarafından otomatik eklenir. **Projeyi Godot düzenleyicisinden elle dışa aktarırsanız yama eklenmez**, sonra şunu çalıştırın:

```bash
tools/ios/patch.sh build/ios
```

Godot 4.7'ye geçince önce yamasız deneyin, bildirimler geliyorsa yamayı kaldırın.

### Simülatör

Godot 4.6.1 simülatör kitaplığı yalnızca x86_64'tür ve iOS 26.2 simülatörüne kurulmadı. Rosetta ile iOS 18.2 simülatöründe çalışır:

```bash
xcodebuild -project build/ios/firil.xcodeproj -scheme firil -configuration Debug -sdk iphonesimulator -derivedDataPath build/dd ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO EXCLUDED_ARCHS=arm64 CODE_SIGNING_ALLOWED=NO build
```

Çizim orada yazılımsaldır ve çok yavaştır. Performansı simülatörde değil gerçek cihazda ölçün.

## Cihazda ölçüm

Hata ayıklama sürümü `user://demo.json` bulursa kayıtlı bir bölümü oynar ve her 4 saniyede `FIRIL-FPS` satırı yazar.

```bash
python3 tools/demo.py 1-1 > build/demo.json
```

```bash
adb push build/demo.json /data/local/tmp/demo.json
```

```bash
adb shell "run-as com.firil.oyun mkdir -p files; run-as com.firil.oyun cp /data/local/tmp/demo.json files/demo.json"
```

Oyunu açıp `adb logcat -s godot` ile izleyin. Bitince `files/demo.json` dosyasını silin.

## Denenenler (27 Aralık 2026)

| Sınama | Sonuç |
|---|---|
| Android 15 emülatörü, 4 çekirdek, 2400×1080 | 1-1 baştan sona 51–56 FPS. İlk 4 saniyede 108 ms'lik takılma |
| Android arka plan, süreç öldürme, "Devam et" | Çalışıyor |
| iOS 18.2 simülatörü: açılış, güvenli alan, iki parmakla dokunma | Çalışıyor |
| iOS arka plan, süreç öldürme, "Devam et" düğmesi | Yamayla çalışıyor |
| iOS simülatörde bir çökme | Apple'ın yazılımsal GL işleyicisinde görüldü, gerçek cihazda durumu bilinmiyor |

**Denenmedi:** gerçek telefon ve tablet, düşük/orta seviye Android, pil ve ısınma, titreşim, cihazda ses, iOS 27, mağaza yüklemesi.
