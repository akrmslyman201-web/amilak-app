name: Build APK

on:
  workflow_dispatch:
  push:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - name: Generate Android project
        run: flutter create --platforms=android --project-name amilak_alayna --org com.amilak .
      - name: Patch manifest
        run: |
          f=android/app/src/main/AndroidManifest.xml
          sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/><uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/><uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/><uses-permission android:name="android.permission.VIBRATE"/><queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="tel"/></intent><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent></queries><application|' $f
          sed -i 's|android:label="[^"]*"|android:label="عاملك علينا"|' $f
      - name: Add Firebase config
        run: |
          if [ -f google-services.json ]; then
            cp google-services.json android/app/google-services.json
            echo "Firebase config added"
          fi
      - name: Enable Google Services
        run: |
          sed -i '/id("com.android.application")/a\    id("com.google.gms.google-services") version "4.4.2" apply false' android/settings.gradle.kts
          sed -i '/id("com.android.application")/a\    id("com.google.gms.google-services")' android/app/build.gradle.kts
          grep -q google-services android/settings.gradle.kts
          grep -q google-services android/app/build.gradle.kts
      - name: Enable desugaring
        run: |
          f=android/app/build.gradle.kts
          sed -i '/compileOptions {/a\        isCoreLibraryDesugaringEnabled = true' $f
          printf '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n' >> $f
          grep -q isCoreLibraryDesugaringEnabled $f
      - name: Use permanent signing key
        run: |
          if [ -f keystore/release.keystore ]; then
            mkdir -p ~/.android
            cp keystore/release.keystore ~/.android/debug.keystore
          fi
      - name: Disable Android lint
        run: |
          mkdir -p ~/.gradle/init.d
          cat > ~/.gradle/init.d/disable-lint.gradle << 'EOF'
          allprojects {
            tasks.configureEach { t ->
              if (t.name.startsWith('lintVital') || t.name.startsWith('lintAnalyze') || t.name.startsWith('lintReport')) {
                t.enabled = false
              }
            }
          }
          EOF
      - run: flutter pub get
      - name: Generate app icon
        run: dart run flutter_launcher_icons
      - name: Build APK
        shell: bash
        run: flutter build apk --release -t lib/app.dart 2>&1 | tee build.log
      - name: Show errors
        if: failure()
        shell: bash
        run: |
          grep -E "(\.dart:[0-9]+:[0-9]+: Error|^Error|Error: )" build.log | head -8 | while read -r l; do echo "::error::$l"; done || true
          grep -A4 "What went wrong" build.log | head -12 | while read -r l; do echo "::error::$l"; done || true
      - uses: actions/upload-artifact@v4
        with:
          name: app-release
          path: build/app/outputs/flutter-apk/app-release.apk
