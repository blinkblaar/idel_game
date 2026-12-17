#!/usr/bin/env bash
# Baut dist/ aus web-src/.
#  Normal (für GitHub Pages): index.html = Spiel mit Manifest + Service Worker, game.html = reines Spiel.
#  APP=1 (für die Android-App):  index.html = Start-Lader, game.html = eingebautes Spiel (läuft offline).
# Die Spieldatei web-src/index.html bleibt unverändert; alles Zusätzliche wird erst hier eingefügt.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf dist && mkdir -p dist
STAMP="$(date +%s)"
VERSION="${BUILD_VERSION:-$(git rev-parse --short HEAD 2>/dev/null || echo "$STAMP")}"
python3 - "$STAMP" <<'PY'
import sys
s = open("web-src/index.html", encoding="utf-8").read()
assert "</head>" in s and "</body>" in s
stamp = "<!--sgv:%s-->" % sys.argv[1]
import re
# Google-Fonts-Links durch lokale Schrift ersetzen (offline nutzbar)
s = re.sub(r'<link[^>]*fonts\.(googleapis|gstatic)\.com[^>]*>', '', s)
s = s.replace("</head>", '<link rel="stylesheet" href="fonts/fonts.css"></head>', 1)
plain = s.replace("</head>", stamp + "</head>", 1)
open("dist/game.html", "w", encoding="utf-8").write(plain)
head = ('<link rel="manifest" href="manifest.webmanifest"><meta name="theme-color" content="#0c1d22">'
        '<link rel="icon" href="icon-192.png">')
sw = ("<script>if('serviceWorker' in navigator){window.addEventListener('load',function(){"
      "navigator.serviceWorker.register('sw.js').catch(function(){});});}</script>")
pwa = plain.replace("</head>", head + "</head>", 1)
i = pwa.rfind("</body>")
open("dist/index.html", "w", encoding="utf-8").write(pwa[:i] + sw + pwa[i:])
PY
cp -r web-src/fonts dist/fonts
cp web-src/manifest.webmanifest web-src/sw.js web-src/icon-192.png web-src/icon-512.png dist/
sed -i "s/__VERSION__/$VERSION/" dist/sw.js
if [ "${APP:-0}" = "1" ]; then
  cp web-src/app-loader.html dist/index.html
  rm -f dist/sw.js dist/manifest.webmanifest
fi
echo "dist gebaut (Version $VERSION, APP=${APP:-0})"
