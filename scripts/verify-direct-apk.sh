#!/usr/bin/env bash
# Prüft eine APK der Variante „direct“: Paket-ID, SDKs, Berechtigungen, Größe
# und Signatur. Genutzt von ci.yml und android-direct-release.yml.
#
#   bash scripts/verify-direct-apk.sh <apk> <sha256-des-zertifikats | unsigned>
set -euo pipefail
export LC_ALL=C

apk=${1:?APK angeben}
cert=${2:?Zertifikats-Fingerabdruck oder „unsigned“ angeben}
sdk=${ANDROID_SDK_ROOT:-${ANDROID_HOME:?ANDROID_HOME fehlt}}

apksigner=$(find "$sdk/build-tools" -name apksigner | sort -V | tail -n 1)
apkanalyzer="$sdk/cmdline-tools/latest/bin/apkanalyzer"
[ -x "$apkanalyzer" ] || apkanalyzer=$(find "$sdk/cmdline-tools" -name apkanalyzer | sort -V | tail -n 1)
test -x "$apksigner"
test -x "$apkanalyzer"

fail() { echo "::error::$apk: $1" >&2; exit 1; }

app_id=$("$apkanalyzer" manifest application-id "$apk")
[ "$app_id" = de.wachbuch.mobile ] || fail "Paket-ID ist $app_id"
[ "$("$apkanalyzer" manifest debuggable "$apk")" = false ] || fail "ist debuggable"
[ "$("$apkanalyzer" manifest min-sdk "$apk")" = 24 ] || fail "minSdk ist nicht 24"
[ "$("$apkanalyzer" manifest target-sdk "$apk")" -ge 36 ] || fail "targetSdk ist kleiner als 36"
[ "$(wc -c < "$apk")" -le 157286400 ] || fail "ist größer als 150 MiB (Grenze des Updaters)"

code=$(sed -n 's/^version: *[0-9.]*+\([0-9]*\).*/\1/p' pubspec.yaml)
[ "$("$apkanalyzer" manifest version-code "$apk")" = "$code" ] || fail "versionCode ist nicht $code"

expected=$(sort <<PERMISSIONS
android.permission.ACCESS_COARSE_LOCATION
android.permission.ACCESS_NETWORK_STATE
android.permission.CAMERA
android.permission.INTERNET
android.permission.POST_NOTIFICATIONS
android.permission.REQUEST_INSTALL_PACKAGES
android.permission.USE_BIOMETRIC
android.permission.VIBRATE
android.permission.WAKE_LOCK
com.google.android.c2dm.permission.RECEIVE
$app_id.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
PERMISSIONS
)
actual=$("$apkanalyzer" manifest permissions "$apk" | sed '/^[[:space:]]*$/d' | sort -u)
diff -u <(printf '%s\n' "$expected") <(printf '%s\n' "$actual") || fail "Berechtigungen weichen ab"

if [ "$cert" = unsigned ]; then
  if "$apksigner" verify "$apk" >/dev/null 2>&1; then fail "ist signiert, erwartet war ohne Signatur"; fi
else
  cert=$(printf '%s' "$cert" | tr -d ': \n' | tr 'A-F' 'a-f')
  [ "${#cert}" -eq 64 ] || fail "erwarteter Fingerabdruck ist kein SHA-256"
  signer=$("$apksigner" verify --verbose --print-certs "$apk")
  printf '%s\n' "$signer"
  actual_cert=$(printf '%s\n' "$signer" | sed -n 's/^.*certificate SHA-256 digest: *//p' | sort -u)
  [ "$actual_cert" = "$cert" ] || fail "falscher Signierschlüssel: $actual_cert"
fi
echo "$apk: in Ordnung"
