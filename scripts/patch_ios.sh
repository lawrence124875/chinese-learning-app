#!/usr/bin/env bash
# flutter create 產生 ios/ 後套用：bundle id、最低 iOS、背景音訊、顯示名稱。
set -euo pipefail
PLIST=ios/Runner/Info.plist
PB=/usr/libexec/PlistBuddy
BUNDLE_ID=com.lclab.chineseaudio
MIN_IOS=15.0
ruby -e "require 'xcodeproj'" 2>/dev/null || sudo gem install xcodeproj --no-document
ruby <<RUBY
require 'xcodeproj'
proj = Xcodeproj::Project.open('ios/Runner.xcodeproj')
proj.targets.each do |t|
  t.build_configurations.each do |c|
    c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '${MIN_IOS}'
    c.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = t.name == 'Runner' ? '${BUNDLE_ID}' : '${BUNDLE_ID}.RunnerTests'
  end
end
proj.build_configurations.each { |c| c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '${MIN_IOS}' }
proj.save
RUBY
setp() { $PB -c "Delete :$1" "$PLIST" 2>/dev/null || true; $PB -c "Add :$1 $2 $3" "$PLIST"; }
setp CFBundleDisplayName string "Learn Chinese: Audio Cruise"
$PB -c "Delete :UIBackgroundModes" "$PLIST" 2>/dev/null || true
$PB -c "Add :UIBackgroundModes array" "$PLIST"
$PB -c "Add :UIBackgroundModes:0 string audio" "$PLIST"
setp ITSAppUsesNonExemptEncryption bool false
plutil -lint "$PLIST"
if [ -f ios/Podfile ]; then
  sed -i '' -E "s/^#? *platform :ios, '[0-9.]+'/platform :ios, '${MIN_IOS}'/" ios/Podfile
fi
echo "iOS 設定完成"
