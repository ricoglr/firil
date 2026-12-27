#!/bin/sh
# Dışa aktarılmış Xcode projesine Godot 4.6 yaşam döngüsü düzeltmesini ekler: tools/ios/patch.sh build/ios
set -e
P="$1"; HERE=$(cd "$(dirname "$0")" && pwd); X="$P/firil.xcodeproj/project.pbxproj"
cp "$HERE/firil_lifecycle.mm" "$P/firil/firil_lifecycle.mm"
grep -q firil_lifecycle "$P/firil/dummy.cpp" || printf '\n#import "firil_lifecycle.mm"\n' >> "$P/firil/dummy.cpp"
sed -i '' 's/lastKnownFileType = sourcecode.cpp.cpp; path = dummy.cpp/lastKnownFileType = sourcecode.cpp.objcpp; path = dummy.cpp/' "$X"
grep -q 'cpp.objcpp; path = dummy.cpp' "$X" || { echo "yama uygulanamadı: $X" >&2; exit 1; }
echo "iOS yaşam döngüsü düzeltmesi eklendi"
