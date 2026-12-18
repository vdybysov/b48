#!/bin/sh
# Собирает B48 как расширение Safari (macOS) и ставит его в ~/Applications/B48.app.
#
#   sh safari/build.sh TEAM_ID     собрать и установить
#   sh safari/build.sh --remove    удалить
#
# TEAM_ID — команда разработчика из Xcode (Settings → Accounts; подойдёт бесплатная
# Personal Team). Можно задать через B48_TEAM. Нужен полный Xcode.
# BUNDLE_ID меняет идентификатор приложения (по умолчанию com.b48.<team>).
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT="$ROOT/safari/build"
APP="$HOME/Applications/B48.app"

if [ "${1:-}" = "--remove" ]; then
  if [ -d "$APP" ]; then
    pluginkit -r "$APP/Contents/PlugIns/B48 Extension.appex" 2>/dev/null || true
    rm -rf "$APP"
  fi
  rm -rf "$OUT"
  echo "Удалено."
  exit 0
fi

TEAM=${1:-${B48_TEAM:-}}
if [ -z "$TEAM" ]; then
  echo "Укажите Team ID: sh safari/build.sh TEAM_ID (Xcode → Settings → Accounts)" >&2
  exit 1
fi
if ! xcrun --find safari-web-extension-converter >/dev/null 2>&1; then
  echo "Нужен полный Xcode: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer" >&2
  exit 1
fi
BID=${BUNDLE_ID:-com.b48.$(echo "$TEAM" | tr 'A-Z' 'a-z')}

rm -rf "$OUT"
mkdir -p "$OUT/ext"
# В Safari идут только файлы расширения (без README, native/, safari/)
cp -R "$ROOT/manifest.json" "$ROOT/popup.html" "$ROOT/popup.js" "$ROOT/icons" "$ROOT/src" "$ROOT/vendor" "$OUT/ext/"
xcrun safari-web-extension-converter "$OUT/ext" --project-location "$OUT" --app-name B48 \
  --bundle-identifier "$BID" --swift --macos-only --no-open --no-prompt --force >/dev/null

# Конвертер собирает id приложения по-своему и не ставит команду расширению.
PROJ=$(find "$OUT/B48/B48.xcodeproj" -maxdepth 1 \( -name project.pbxproj -o -name project.xcproj \) | head -n 1)
python3 -I - "$PROJ" "$BID" "$TEAM" <<'EOF'
import re, sys
path, bid, team = sys.argv[1:]
s = open(path).read()
def app_id(m):
    return m.group(0) if m.group(2).endswith('.Extension') else m.group(1) + bid + m.group(3)
s = re.sub(r'("PRODUCT_BUNDLE_IDENTIFIER": ")([^"]+)(")', app_id, s)       # новый формат Xcode
s = re.sub(r'(PRODUCT_BUNDLE_IDENTIFIER = "?)([^";\n]+)("?;)', app_id, s)  # project.pbxproj
s = re.sub(r'\n[ \t]*"?DEVELOPMENT_TEAM"?\s*[:=][^\n]*', '', s)
s = re.sub(r'(\n([ \t]*)"CODE_SIGN_STYLE": "Automatic",)', r'\1\n\2"DEVELOPMENT_TEAM": "%s",' % team, s)
s = re.sub(r'(\n([ \t]*)CODE_SIGN_STYLE = Automatic;)', r'\1\n\2DEVELOPMENT_TEAM = %s;' % team, s)
open(path, 'w').write(s)
EOF

xcodebuild -project "$OUT/B48/B48.xcodeproj" -scheme B48 -configuration Release \
  -derivedDataPath "$OUT/dd" -allowProvisioningUpdates -quiet build

mkdir -p "$HOME/Applications"
rm -rf "$APP"
ditto "$OUT/dd/Build/Products/Release/B48.app" "$APP"
# Сборочная копия не нужна: иначе Safari видит два B48
rm -rf "$OUT/dd/Build/Products"
open "$APP"
echo "Готово: $APP"
echo "Включите B48 в Safari → Настройки → Расширения и разрешите его на портале."
