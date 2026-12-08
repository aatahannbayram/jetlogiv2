#!/usr/bin/env bash
# Canlı Android APK'sı (Firebase App Distribution için), kalıcı yayın
# anahtarıyla imzalı.
#
#   tool/build_apk.sh        -> build/app/outputs/flutter-apk/app-release.apk
#                               ve ~/Developer/dijigoo-apk/dijigoo-<sürüm>-<no>.apk
#
# Anahtar: ~/.dijigoo-keys/dijigoo-release.jks (repo dışında), alias dijigoo.
# Şifre yalnız macOS Anahtar Zinciri'nde: servis "dijigoo-release-keystore",
# hesap "dijigoo". android/key.properties derleme süresince yazılır, sonra
# silinir. Anahtar ya da şifre kaybolursa uygulama aynı kimlikle bir daha
# güncellenemez: ikisinin de yedeği alınmalı.
#
# Bildirim (FCM) değerleri android/app/google-services.json'dan okunur.
set -euo pipefail
cd "$(dirname "$0")/.."

STORE="${DIJIGOO_KEYSTORE:-$HOME/.dijigoo-keys/dijigoo-release.jks}"
OUT_DIR="${DIJIGOO_APK_DIR:-$HOME/Developer/dijigoo-apk}"
[[ -f "$STORE" ]] || { echo "Anahtar yok: $STORE"; exit 1; }
PW="$(security find-generic-password -s dijigoo-release-keystore -a dijigoo -w)" ||
  { echo "Anahtar Zinciri'nde dijigoo-release-keystore yok."; exit 1; }

props=android/key.properties
[[ -e "$props" ]] && { echo "$props zaten var, elle silin."; exit 1; }
trap 'rm -f "$props"' EXIT
umask 077
cat > "$props" <<EOF
storeFile=$STORE
storePassword=$PW
keyAlias=dijigoo
keyPassword=$PW
EOF
unset PW

gs=android/app/google-services.json
fcm() { python3 -I -c "import json,sys;d=json.load(open('$gs'));print(eval(sys.argv[1]))" "$1"; }

# Yalnız gerçek telefon mimarileri (arm, arm64). x86_64 yalnız emülatörde
# çalışır ve APK'ya ~30 MB ekliyordu; kurye telefonlarının hiçbiri kullanmaz.
flutter build apk --release --no-tree-shake-icons \
  --target-platform android-arm,android-arm64 \
  --dart-define=PANEL_API_BASE=https://api-mobile.dijigoo.com/api/public/v1 \
  --dart-define=AGENCY_API_BASE=https://api-mobile.dijigoo.com/api/portal/v1 \
  --dart-define=LEGACY_API=false \
  --dart-define=FCM_API_KEY="$(fcm "d['client'][0]['api_key'][0]['current_key']")" \
  --dart-define=FCM_APP_ID="$(fcm "d['client'][0]['client_info']['mobilesdk_app_id']")" \
  --dart-define=FCM_MESSAGING_SENDER_ID="$(fcm "d['project_info']['project_number']")" \
  --dart-define=FCM_PROJECT_ID="$(fcm "d['project_info']['project_id']")" \
  "$@"

ver="$(sed -n 's/^version: //p' pubspec.yaml)"
name="dijigoo-${ver%%+*}-${ver##*+}.apk"
mkdir -p "$OUT_DIR"
cp build/app/outputs/flutter-apk/app-release.apk "$OUT_DIR/$name"
echo "Hazır: $OUT_DIR/$name"
