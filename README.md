# Twitch-Fenster fürs Xeneon Edge

Zeigt einen Twitch-Livestream als Widget auf dem Corsair Xeneon Edge, auch dort, wo sonst nur **„Fehler #4000“** steht.

![Das Widget in der Größe 2536 × 696, mit einem gemalten Testbild statt eines Streams](doku/widget.png)

> **Testversion.** Geprüft in einem nachgebauten iCUE-Browser, noch auf keinem echten Xeneon Edge. Ob es bei dir läuft oder nicht: Schreib es gern unter [Issues](https://github.com/TwixPi/twitch-fenster-xeneon-edge/issues).

## Einrichten

Du brauchst Windows, iCUE ab 5.47 und Microsoft Edge.

1. `Twitch-Fenster-….zip` aus dem [neuesten Release](https://github.com/TwixPi/twitch-fenster-xeneon-edge/releases/latest) laden und ganz entpacken.
2. `1 Einrichten` doppelklicken. Der Helfer läuft dann und startet künftig mit Windows.
3. In iCUE beim Xeneon Edge über das Plus bei den Widgets die Datei `Twitch-Fenster.icuewidget` auswählen.
4. Im Widget unter „Kanal“ den Twitch-Namen eintragen.

Wieder weg: `Entfernen` doppelklicken und das Widget in iCUE löschen.

## Warum Fehler 4000?

Der Browser in iCUE kann kein H.264 abspielen, Twitch sendet aber fast alles so. Ein Widget allein kann das nicht lösen, darum gibt es einen kleinen Helfer auf dem PC:

```mermaid
flowchart LR
  T[Twitch] --> E["Offizieller Twitch-Player<br>unsichtbar in Edge"]
  E -->|"Bild und Ton, VP8 über WebRTC"| W[Widget in iCUE]
  W -->|Kanal, Antippen| E
```

## Werbung und Abos

Werbung läuft ganz normal, wie auf twitch.tv. Am Player wird nichts verändert. Wer einen Kanal abonniert hat, kann sich mit `2 Bei Twitch anmelden (freiwillig)` direkt bei Twitch anmelden. Dieser Teil ist noch nicht getestet.

## Was der Helfer macht

- Er lauscht nur auf `localhost:38470` und lehnt Anfragen fremder Webseiten ab.
- Er startet Edge mit einem eigenen Profil in `%LOCALAPPDATA%\XeneonTwitch`. Dein normaler Edge bleibt unberührt.
- Ist das Widget nicht zu sehen, beendet er den Player nach etwa 12 Sekunden.
- Er legt eine Verknüpfung in den Autostart. `Entfernen` löscht sie und den Profilordner wieder.
- Der Quelltext ist lesbar: [`helfer/Helfer.ps1`](helfer/Helfer.ps1) und [`helfer/quelle.html`](helfer/quelle.html).

## Gut zu wissen

- Mehrere Twitch-Fenster zeigen immer denselben Kanal.
- Im Test brauchte es rund 4 % CPU und 1,9 GB Arbeitsspeicher.

## Selbst bauen

`bash bauen.sh` unter Windows mit Git Bash und Node. Das Ergebnis liegt in `fertig/`. Zum Testen ohne Gerät gibt es [`werkzeug/icue.py`](werkzeug/icue.py), es braucht `PyQt6-WebEngine==6.9.*`.

## Lizenz

Frei nutzbar, wenn du TwixPi öffentlich nennst, siehe [LICENSE](LICENSE). Kein offizielles Produkt von Twitch oder Corsair.

**English:** iCUE widget for the Corsair Xeneon Edge that shows a Twitch stream where the built-in browser only gives "Error #4000" (no H.264). A small local helper plays the official Twitch player in headless Edge and passes picture and sound to the widget as VP8 over WebRTC. Ads play normally. Not yet tested on a real device.
