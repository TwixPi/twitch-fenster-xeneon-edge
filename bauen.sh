# Baut fertig/Twitch-Fenster-<version>.zip. Braucht Node (icuewidget-cli von Corsair Labs ueber npx, oder CLI=<pfad>).
set -e; cd "$(dirname "$0")"; V=$(node -p "require('./widget/manifest.json').version"); Z="fertig/Twitch-Fenster-$V"
rm -rf "$Z" "$Z.zip"; mkdir -p "$Z/helfer"; cp paket/* "$Z/"; cp LICENSE "$Z/LICENSE.txt"; cp helfer/Helfer.ps1 helfer/quelle.html "$Z/helfer/"
if [ -n "$CLI" ]; then node "$CLI" package widget -o "$Z/Twitch-Fenster.icuewidget"; else npx -y icuewidget-cli package widget -o "$Z/Twitch-Fenster.icuewidget"; fi
(cd fertig && /c/Windows/System32/tar.exe -a -cf "Twitch-Fenster-$V.zip" "Twitch-Fenster-$V"); ls -la "$Z" "$Z.zip"
