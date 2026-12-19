#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
show_error(){ echo; echo 'ERRO: a compilacao nao terminou. Verifica a ligacao a Internet e a mensagem acima.' >&2; }
trap show_error ERR
printf '\n=== Conta de Agua Abrantes - criacao automatica do APK ===\n'
for cmd in curl unzip java; do
 if ! command -v "$cmd" >/dev/null 2>&1; then
  echo "Falta $cmd. A instalar dependencias basicas..."
  sudo apt-get update && sudo apt-get install -y curl unzip openjdk-17-jdk
  break
 fi
done
if ! java -version 2>&1 | grep -Eq 'version "(17|18|19|20|21|22|23|24|25|26)'; then
 echo 'Instalar Java 17...';sudo apt-get update;sudo apt-get install -y openjdk-17-jdk
fi
ROOT="$HOME/.local/share/conta-agua-build"
mkdir -p "$ROOT"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
mkdir -p "$ANDROID_HOME"
if [ ! -f "$ANDROID_HOME/platforms/android-35/android.jar" ] || [ ! -d "$ANDROID_HOME/build-tools/35.0.0" ]; then
 SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
 if [ ! -x "$SDKMANAGER" ]; then
  echo 'A descarregar ferramentas oficiais Android...'
  TOOLZIP="$ROOT/tools.zip"
  curl -fL --retry 3 -o "$TOOLZIP" 'https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip'
  rm -rf "$ROOT/android-cli";mkdir -p "$ROOT/android-cli" "$ANDROID_HOME/cmdline-tools/latest"
  unzip -q "$TOOLZIP" -d "$ROOT/android-cli"
  cp -a "$ROOT/android-cli/cmdline-tools/." "$ANDROID_HOME/cmdline-tools/latest/"
 fi
 echo 'A instalar plataforma e ferramentas Android (com licencas oficiais)...'
 yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --licenses --sdk_root="$ANDROID_HOME" >/dev/null || true
 "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$ANDROID_HOME" 'platforms;android-35' 'build-tools;35.0.0' 'platform-tools'
fi
GRADLE="$ROOT/gradle-8.9/bin/gradle"
if [ ! -x "$GRADLE" ]; then
 echo 'A descarregar Gradle 8.9...'
 curl -fL --retry 3 -o "$ROOT/gradle.zip" 'https://services.gradle.org/distributions/gradle-8.9-bin.zip'
 unzip -q -o "$ROOT/gradle.zip" -d "$ROOT"
fi
printf '\nA compilar APK...\n'
"$GRADLE" --no-daemon :app:assembleDebug
APK='app/build/outputs/apk/debug/app-debug.apk'
if [ ! -s "$APK" ]; then echo 'Nao foi gerado APK' >&2; exit 1; fi
cp "$APK" "$HOME/Conta_de_Agua_Abrantes.apk"
printf '\nSUCESSO! APK criado em: %s\n' "$HOME/Conta_de_Agua_Abrantes.apk"
if command -v xdg-open >/dev/null 2>&1;then xdg-open "$HOME" >/dev/null 2>&1 || true; fi
