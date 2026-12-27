# Derleme ortamı: kişisel Godot ayarlarını değiştirmemek için yalıtılmış ayar klasörü kullanır.
ROOT=$(cd "$(dirname "$0")/.." && pwd); G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}; REAL=$HOME
SUP="Library/Application Support/Godot"; H="$ROOT/build/home"; mkdir -p "$H/$SUP"; touch "$ROOT/build/.gdignore"
[ -e "$H/$SUP/export_templates" ] || ln -s "$REAL/$SUP/export_templates" "$H/$SUP/export_templates"
[ -e "$H/.android" ] || ln -s "$REAL/.android" "$H/.android"   # adb aynı anahtarı kullansın
JAVA_HOME=${FIRIL_JAVA:-$(/usr/libexec/java_home -v 17)}; export JAVA_HOME
SDK=${ANDROID_HOME:-$REAL/Library/Android/sdk}; KS=$REAL/.android/debug.keystore
cat > "$H/$SUP/editor_settings-4.6.tres" <<X
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$SDK"
export/android/debug_keystore = "$KS"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
X
export GRADLE_USER_HOME="$REAL/.gradle" ANDROID_USER_HOME="$REAL/.android" ADB_VENDOR_KEYS="$REAL/.android/adbkey"
gd() { HOME="$H" "$G" --headless --path "$ROOT" "$@"; }
