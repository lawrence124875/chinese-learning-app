#!/usr/bin/env bash
# flutter create 產生 android/ 後套用：名稱、背景播放權限與服務、MainActivity、SDK、簽署。
set -euo pipefail
M=android/app/src/main/AndroidManifest.xml
G=android/app/build.gradle.kts

python3 - "$M" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
s = re.sub(r'android:label="[^"]*"', 'android:label="Chinese Audio Cruise"', s, count=1)
if 'FOREGROUND_SERVICE_MEDIA_PLAYBACK' not in s:
    perms = '''
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
'''
    s = re.sub(r'(<manifest[^>]*>)', r'\1' + perms, s, count=1)
    svc = '''
        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback" android:exported="true">
            <intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
            <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter>
        </receiver>
'''
    s = s.replace('</application>', svc + '    </application>')
# TTS 引擎查詢（Android 11+ 套件可見性）＋ https 連結
if '<queries>' not in s:
    s = s.replace('</manifest>', '''    <queries>
        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
    </queries>
</manifest>''')
# audio_service 與通知共用一個 MainActivity（英文 App 第十四版教訓）
m = re.search(r'<activity\b[^>]*android:name="\.MainActivity"[^>]*>', s, re.S)
if m and 'singleTask' not in m.group(0):
    tag = re.sub(r'android:launchMode="[^"]*"', 'android:launchMode="singleTask"', m.group(0))
    s = s.replace(m.group(0), tag, 1)
open(p, 'w', encoding='utf-8').write(s)
PY

MA=$(find android/app/src/main -name MainActivity.kt | head -1)
sed -i 's/import io.flutter.embedding.android.FlutterActivity/import com.ryanheise.audioservice.AudioServiceActivity/; s/FlutterActivity()/AudioServiceActivity()/' "$MA"

python3 - "$G" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
s = re.sub(r'compileSdk\s*=\s*flutter\.compileSdkVersion', 'compileSdk = 36', s)
s = re.sub(r'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 24', s)
if 'lclab_release_signing' not in s:
    s = 'import java.util.Properties\nimport java.io.FileInputStream\n\n' + s
    s = s.replace('android {', '''// lclab_release_signing
val keyProps = Properties()
val keyFile = rootProject.file("key.properties")
if (keyFile.exists()) keyProps.load(FileInputStream(keyFile))

android {''', 1)
    s = s.replace('    buildTypes {', '''    signingConfigs {
        create("release") {
            if (keyFile.exists()) {
                storeFile = file(keyProps["storeFile"] as String)
                storePassword = keyProps["storePassword"] as String
                keyAlias = keyProps["keyAlias"] as String
                keyPassword = keyProps["keyPassword"] as String
            }
        }
    }
    buildTypes {''', 1)
    s = re.sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
               'signingConfig = if (keyFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")', s)
open(p, 'w', encoding='utf-8').write(s)
PY

# 有上傳金鑰（Secrets）才寫 key.properties；沒有就用除錯金鑰（測試用）
if [ -n "${ANDROID_KEYSTORE_BASE64:-}" ]; then
  echo "$ANDROID_KEYSTORE_BASE64" | base64 -d > android/app/upload-key.jks
  printf 'storePassword=%s\nkeyPassword=%s\nkeyAlias=%s\nstoreFile=upload-key.jks\n' \
    "$ANDROID_KEYSTORE_PASSWORD" "$ANDROID_KEY_PASSWORD" "$ANDROID_KEY_ALIAS" > android/key.properties
  echo "SIGNING=upload" >> "$GITHUB_ENV"
else
  echo "SIGNING=debug" >> "$GITHUB_ENV"
fi
echo "Android 設定完成"
