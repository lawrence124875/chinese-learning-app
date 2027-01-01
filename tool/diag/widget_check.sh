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
open_app() { adb shell am start -W -n $PKG/com.lclab.chineseaudio.MainActivity >/dev/null; }
adb install "$APK" | tail -1
see "1 剛加、沒開過 App" --ez readd true
open_app; sleep 30; adb shell input keyevent HOME
see "2 開過 App 30 秒"
# 用系統防火牆（/data/system/ifw）完全擋掉送給小工具的廣播＝Redmi 延後送達時的狀態
adb root >/dev/null; sleep 4; adb wait-for-device
printf '<rules><broadcast block="true" log="true"><component-filter name="%s/com.lclab.chineseaudio.WordWidgetProvider"/></broadcast></rules>' $PKG > /tmp/w.xml
adb push /tmp/w.xml /data/system/ifw/w.xml >/dev/null; adb shell 'chown system:system /data/system/ifw/w.xml; chmod 644 /data/system/ifw/w.xml; restorecon /data/system/ifw/w.xml'; sleep 3
adb logcat -c
see "3 刪掉重加（廣播被擋）" --ez readd true
xy=$(adb shell cat /sdcard/u.xml | tr '>' '\n' | grep -E 'text="(Open the app to start|Learn Chinese)' | tail -1 | grep -oE 'bounds="[^"]+"' | grep -oE '[0-9]+' | paste -sd' ' | awk '{print int(($1+$3)/2), int(($2+$4)/2)}')
adb shell input tap $xy
OPEN=沒有; for i in $(seq 25); do adb shell dumpsys activity activities | grep -E 'ResumedActivity' | grep -q $PKG && { OPEN=有; break; }; sleep 0.2; done
[ $OPEN = 沒有 ] && open_app
sleep 1; adb shell input keyevent HOME
see "4 點小工具（$OPEN 打開 App）1 秒後回桌面"
sleep 8; see "5 再過 8 秒"
adb logcat -d | grep -E "AndroidRuntime: (FATAL|java|Caused)|小工具" | tail -5
echo "::notice title=小工具 $L::$OUT"
