#!/bin/sh
# Installation RustDesk préconfigurée InfraS — macOS (Apple Silicon et Intel)
# Usage côté client (une ligne, dans Terminal) :
#   curl -fsSL https://github.com/SylvainLegrand/infras-remote/raw/main/installe-rustdesk-mac.sh | sh
set -eu

REPO="https://github.com/SylvainLegrand/infras-remote/raw/main"
HOST="rd.infras.fr"
KEY="fbIeokWiID6QpasvJr3Q1GfqWaWZ7jiwq0V11H4gg3I="

case "$(uname -m)" in
  arm64)  DMG_NAME="rustdesk-mac-apple-silicon.dmg" ;;
  x86_64) DMG_NAME="rustdesk-mac-intel.dmg" ;;
  *) echo "Architecture non reconnue : $(uname -m)" >&2 ; exit 1 ;;
esac

echo "• Téléchargement de RustDesk ($DMG_NAME)…"
TMPDIR_RD="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_RD"' EXIT
DMG="$TMPDIR_RD/rustdesk.dmg"
curl -fSL --progress-bar "$REPO/$DMG_NAME" -o "$DMG"

echo "• Montage de l'image…"
MNT="$(hdiutil attach "$DMG" -nobrowse -readonly | tail -n1 | cut -f3)"
APP="$(find "$MNT" -maxdepth 1 -name '*.app' -print -quit)"
[ -n "$APP" ] || { echo "Application introuvable dans l'image." >&2 ; exit 1 ; }

DEST="/Applications"
[ -w "$DEST" ] || { DEST="$HOME/Applications" ; mkdir -p "$DEST" ; }

echo "• Installation dans $DEST…"
pkill -x RustDesk 2>/dev/null || true
rm -rf "$DEST/RustDesk.app"
cp -R "$APP" "$DEST/RustDesk.app"
hdiutil detach "$MNT" -quiet

echo "• Configuration du serveur InfraS…"
CONF_DIR="$HOME/Library/Preferences/com.carriez.RustDesk"
CONF="$CONF_DIR/RustDesk2.toml"
mkdir -p "$CONF_DIR"
if [ -f "$CONF" ] && ! grep -q "$HOST" "$CONF" ; then
  cp "$CONF" "$CONF.avant-infras"   # on n'écrase pas silencieusement une autre config
fi
cat > "$CONF" <<EOF
[options]
custom-rendezvous-server = '$HOST'
key = '$KEY'
EOF

echo "• Lancement…"
open "$DEST/RustDesk.app"

echo
echo "Terminé. Accordez les autorisations demandées par RustDesk"
echo "(Enregistrement de l'écran et Accessibilité), relancez l'application si besoin,"
echo "puis communiquez-nous l'ID et le mot de passe affichés."
