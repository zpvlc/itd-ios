#!/usr/bin/env bash
# Сборка .deb и .ipa (требует установленный Theos + iOS toolchain/SDK).
set -euo pipefail
export THEOS="${THEOS:-$HOME/theos}"
cd "$(dirname "$0")"

make package FINALPACKAGE=1

APP=".theos/_/Applications/ItdIOS.app"
rm -rf out
mkdir -p out/Payload
cp -a "$APP" out/Payload/
( cd out && zip -qry ItdIOS.ipa Payload )

echo "IPA: out/ItdIOS.ipa"
ls -1 packages/*.deb | tail -1