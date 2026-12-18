#!/bin/sh
# Registers the B48 helper with Chrome so links from the Bitrix24 app window open in the
# default browser. macOS only. Run once: sh native/install.sh   (sh native/install.sh --remove to undo)
set -e

NAME=com.b48.open_url
EXT_ID=jnmmhnpnfgcmjldifleldjklcakdfibn
SRC="$(cd "$(dirname "$0")" && pwd)/b48-open-url"
DEST_DIR="$HOME/Library/Application Support/B48"
DEST="$DEST_DIR/b48-open-url"

# Chrome and Chromium-based browsers that read NativeMessagingHosts from these folders
HOSTS="
$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts
$HOME/Library/Application Support/Google/Chrome Beta/NativeMessagingHosts
$HOME/Library/Application Support/Chromium/NativeMessagingHosts
"

if [ "$1" = "--remove" ]; then
  echo "$HOSTS" | while IFS= read -r dir; do [ -n "$dir" ] && rm -f "$dir/$NAME.json"; done
  rm -rf "$DEST_DIR"
  echo "B48 helper removed."
  exit 0
fi

mkdir -p "$DEST_DIR"
cp "$SRC" "$DEST"
chmod 755 "$DEST"

echo "$HOSTS" | while IFS= read -r dir; do
  [ -n "$dir" ] || continue
  [ -d "$(dirname "$dir")" ] || continue   # that browser is not installed
  mkdir -p "$dir"
  cat > "$dir/$NAME.json" <<EOF
{
  "name": "$NAME",
  "description": "B48: open links from the Bitrix24 app window in the default browser",
  "path": "$DEST",
  "type": "stdio",
  "allowed_origins": ["chrome-extension://$EXT_ID/"]
}
EOF
  echo "Registered: $dir/$NAME.json"
done
echo "Done. Reload B48 on chrome://extensions."
