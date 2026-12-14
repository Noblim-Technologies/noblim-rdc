#!/usr/bin/env bash
# Ajustes do projeto Android gerado pelo "flutter create". Rodar depois dos geradores de icone/splash.
set -euo pipefail
M=android/app/src/main

# internet (o release do Flutter nao traz a permissao)
grep -q 'permission.INTERNET' $M/AndroidManifest.xml || \
  sed -i 's#<manifest[^>]*>#&\n    <uses-permission android:name="android.permission.INTERNET"/>#' $M/AndroidManifest.xml

# o cofre seguro exige minSdk 23 ou mais
sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 24/; s/minSdkVersion flutter.minSdkVersion/minSdkVersion 24/' android/app/build.gradle*

# icones alternativos + troca de icone em tempo de execucao
cp -r native/android/res/. $M/res/
f=$(find $M -name 'MainActivity.*' | head -1)
rm "$f"
cp native/android/MainActivity.kt "$(dirname "$f")/MainActivity.kt"
python3 tools/patch_android.py
