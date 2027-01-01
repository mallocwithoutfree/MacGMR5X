#!/bin/zsh
# Builds dist/MacGMRS-<version>.dmg: MacGMRS.app (Release, ad-hoc signed),
# gmr5xprobe CLI, Read Me.txt and licenses.
set -euo pipefail
repo=${0:A:h:h:h}
cd "$repo"
version=$(sed -n 's/^ *MARKETING_VERSION: "\(.*\)"/\1/p' App/project.yml)
work=.build/release-dmg
stage=$work/stage
dmg=dist/MacGMRS-$version.dmg
rm -rf $work && mkdir -p $stage dist

echo "== App (Release)"
(cd App && xcodegen generate --quiet)
xcodebuild -project App/MacGMRS.xcodeproj -scheme MacGMRS -configuration Release \
  -derivedDataPath .build/xcode-release build 2>&1 | tee "$work/xcodebuild.log" | grep -E "error:|BUILD (SUCCEEDED|FAILED)" || true
grep -q "BUILD SUCCEEDED" "$work/xcodebuild.log" || { echo "app build failed"; exit 1; }
app=.build/xcode-release/Build/Products/Release/MacGMRS.app
[[ -d $app ]] || { echo "app build failed"; exit 1; }
codesign --verify --strict $app

echo "== Command-line tool (release)"
swift build -c release --product gmr5xprobe >/dev/null
bin=$(swift build -c release --show-bin-path)

echo "== Stage"
ditto $app $stage/MacGMRS.app
mkdir -p "$stage/Command Line Tools" $stage/Licenses
cp $bin/gmr5xprobe "$stage/Command Line Tools/"
codesign --verify "$stage/Command Line Tools/gmr5xprobe"
sed "s/@VERSION@/$version/g" tools/release/ReadMe.txt > "$stage/Read Me.txt"
cp LICENSE $stage/Licenses/MacGMRS-GPL-3.0.txt
cp .build/checkouts/swift-argument-parser/LICENSE.txt $stage/Licenses/swift-argument-parser-Apache-2.0.txt
ln -s /Applications $stage/Applications

echo "== Disk image"
rw=$work/rw.dmg
hdiutil create -quiet -srcfolder $stage -volname "MacGMRS $version" -fs HFS+ -format UDRW -ov $rw
hdiutil convert -quiet $rw -format UDZO -imagekey zlib-level=9 -ov -o $dmg
hdiutil verify -quiet $dmg
shasum -a 256 $dmg
ls -l $dmg
