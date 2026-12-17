#!/usr/bin/env bash
# Baut dist/ aus web-src/: kopiert das Spiel und ergänzt PWA-Teile (Manifest, Service Worker für Offline).
# Die Spieldatei web-src/index.html bleibt unverändert; die PWA-Tags werden erst hier eingefügt.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf dist && mkdir -p dist
cp web-src/manifest.webmanifest web-src/sw.js web-src/icon-192.png web-src/icon-512.png dist/
VERSION="${BUILD_VERSION:-$(git rev-parse --short HEAD 2>/dev/null || date +%s)}"
sed -i "s/__VERSION__/$VERSION/" dist/sw.js
python3 - <<'PY'
s = open("web-src/index.html", encoding="utf-8").read()
head = ('<link rel="manifest" href="manifest.webmanifest">'
        '<meta name="theme-color" content="#0c1d22">'
        '<link rel="icon" href="icon-192.png">')
sw = ("<script>if('serviceWorker' in navigator){window.addEventListener('load',function(){"
      "navigator.serviceWorker.register('sw.js').catch(function(){});});}</script>")
assert "</head>" in s and "</body>" in s
s = s.replace("</head>", head + "</head>", 1)
i = s.rfind("</body>")
s = s[:i] + sw + s[i:]
open("dist/index.html", "w", encoding="utf-8").write(s)
PY
echo "dist gebaut (Version $VERSION)"
