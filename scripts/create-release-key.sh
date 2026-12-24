#!/usr/bin/env bash
# Erzeugt einmalig den Signierschlüssel für Staffeta (Android) und die Werte
# für GitHub. Auf dem eigenen Rechner ausführen, nie in der CI oder in der Cloud.
#
#   bash scripts/create-release-key.sh ~/staffeta-schluessel
#
# Der Schlüssel ist nicht ersetzbar: Ohne ihn lässt sich keine installierte App
# mehr aktualisieren. Ordner offline sichern (z. B. USB-Stick im Tresor).
set -euo pipefail
umask 077

target=${1:?Zielordner angeben, zum Beispiel ~/staffeta-schluessel}
command -v keytool >/dev/null || { echo "keytool fehlt (Java-JDK installieren)." >&2; exit 1; }
command -v openssl >/dev/null || { echo "openssl fehlt." >&2; exit 1; }
if git -C "$(dirname "$target")" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Der Zielordner liegt in einem Git-Repository. Bitte einen anderen Ort wählen." >&2
  exit 1
fi
mkdir -p "$target"
store="$target/staffeta-release.jks"
if [ -e "$store" ]; then
  echo "$store gibt es schon; er wird nicht überschrieben." >&2
  exit 1
fi

KEY_PASS=$(openssl rand -hex 24)
export KEY_PASS
keytool -genkeypair -keystore "$store" -storetype PKCS12 -alias staffeta \
  -keyalg RSA -keysize 4096 -validity 10950 \
  -dname "CN=Staffeta, O=Katschko-IT, C=DE" \
  -storepass:env KEY_PASS -keypass:env KEY_PASS
fingerprint=$(keytool -list -v -keystore "$store" -alias staffeta -storepass:env KEY_PASS \
  | sed -n 's/^.*SHA256: //p' | head -n 1 | tr -d ':' | tr 'A-F' 'a-f')

base64 < "$store" | tr -d '\n' > "$target/ANDROID_UPLOAD_KEYSTORE_BASE64.txt"
printf '%s' "$KEY_PASS" > "$target/ANDROID_UPLOAD_KEYSTORE_PASSWORD.txt"
printf '%s' "$KEY_PASS" > "$target/ANDROID_UPLOAD_KEY_PASSWORD.txt"
printf 'staffeta' > "$target/ANDROID_UPLOAD_KEY_ALIAS.txt"
printf '%s' "$fingerprint" > "$target/ANDROID_RELEASE_CERT_SHA256.txt"

cat <<TEXT

Fertig. In $target liegen der Schlüssel und je Wert eine Datei.

GitHub → Wachbuch-Client → Settings → Environments → „android-direct“:
  Secrets:  ANDROID_UPLOAD_KEYSTORE_BASE64, ANDROID_UPLOAD_KEYSTORE_PASSWORD,
            ANDROID_UPLOAD_KEY_ALIAS, ANDROID_UPLOAD_KEY_PASSWORD
  Variable: ANDROID_RELEASE_CERT_SHA256 = $fingerprint

Danach den Ordner offline sichern und die .txt-Dateien von diesem Rechner löschen.
TEXT
