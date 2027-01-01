#!/usr/bin/env bash
# 用法：widget_check.sh <apk> <標籤>
# 模擬 Redmi：App 在「強制停止」狀態時重新加入小工具，系統廣播送不到，停在初始版面；
# 開 App、第一個畫面一出來就停掉 App（來不及等廣播），再看小工具有沒有單字。
set -u
APK=$1; L=$2; PKG=$($(ls -d $ANDROID_HOME/build-tools/* | sort -V | tail -1)/aapt2 dump packagename "$APK")
BT=$(ls -d $ANDROID_HOME/build-tools/* | sort -V | tail -1)
JAR=$(ls -d $ANDROID_HOME/platforms/android-* | sort -V | tail -1)/android.jar
H=tool/diag/host; mkdir -p /tmp/h/c /tmp/h/d
javac -source 8 -target 8 -bootclasspath $JAR -d /tmp/h/c $(find $H/src -name '*.java') 2>/dev/null
$BT/d8 --lib $JAR --output /tmp/h/d $(find /tmp/h/c -name '*.class')
$BT/aapt2 link -o /tmp/h/u.apk --manifest $H/AndroidManifest.xml -I $JAR
(cd /tmp/h/d && zip -q /tmp/h/u.apk classes.dex)
$BT/zipalign -f 4 /tmp/h/u.apk /tmp/h/a.apk
keytool -genkeypair -keystore /tmp/h/k.jks -storepass android -keypass android -alias a -dname CN=d -keyalg RSA -validity 999 >/dev/null 2>&1
$BT/apksigner sign --ks /tmp/h/k.jks --ks-pass pass:android --out /tmp/h/host.apk /tmp/h/a.apk
adb install /tmp/h/host.apk | tail -1; adb shell appwidget grantbind --package diag.host
OUT=""
see() { # 重開桌面，讀小工具的文字與看得到的按鈕
  adb shell am start -S -W -n diag.host/.Main --es pkg $PKG "${@:2}" >/dev/null; sleep 3
  adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1
  t=$(adb shell cat /sdcard/u.xml | grep -oE '(text|content-desc)="[^"]+"' | sed -E 's/^[a-z-]+=//' | tr -d '"' | head -12 | paste -sd'|')
  echo "[$L] $1：$t"; OUT="$OUT$1：$t%0A"
}
adb install "$APK" | tail -1
see "1 剛加、沒開過 App" --ez readd true
adb shell am start -W -n $PKG/com.lclab.chineseaudio.MainActivity >/dev/null; sleep 35
see "2 開過 App 35 秒"
adb shell am force-stop $PKG
see "3 刪掉重加（廣播送不到）" --ez readd true
adb logcat -c
adb shell am start -W -n $PKG/com.lclab.chineseaudio.MainActivity | grep -E 'TotalTime' 
adb shell am force-stop $PKG
see "4 開 App 後馬上離開"
adb shell am start -W -n $PKG/com.lclab.chineseaudio.MainActivity >/dev/null; sleep 1; adb shell input keyevent HOME; sleep 20
see "5 再刪掉重加" --ez readd true
adb shell input tap 500 400   # 點小工具（桌面把它放在最上面 1000x500）
for i in $(seq 20); do adb shell dumpsys activity activities | grep -E 'ResumedActivity' | grep -q $PKG && break; sleep 0.3; done
adb shell dumpsys activity activities | grep -E 'ResumedActivity' | grep -q $PKG && OPEN=有 || OPEN=沒有
adb shell input keyevent HOME
see "6 點小工具打開 App（$OPEN 打開）馬上回桌面"
adb logcat -d | grep -E "AndroidRuntime: (FATAL|java|Caused)|小工具" | tail -5
echo "::notice title=小工具 $L::$OUT"
