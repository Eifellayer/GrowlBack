# Growl Back

<img src="assets/logo.png" alt="Growl Back mascot" width="200">

**Pet the druid. Risk the growl.**

A small World of Warcraft Forever add-on for playful emote reactions. When someone pets your character, Growl Back can answer with `/growl`. You decide how it reacts to other emotes, too.

## Features

- Configurable replies to petting, waves, hugs, pokes and more.
- Purrs at guild members and friends instead of growling, if you like.
- Special answers for single players: pick a name, an emote and the reply.
- Optional animal-form-only growls, roars and purrs.
- Separate cooldowns for petting and other replies, with repeat protection.
- Responds only to emotes directed at your character, not untargeted emotes or interactions between other players.
- English and German localization. Optional local diagnostic log, off by default on fresh installations.
- No external services or dependencies.

<img src="assets/screenshot-chat.png" alt="Chat: a player licks the druid, one second later the druid growls at them" width="640">

## Install & use

Extract the release ZIP so `GrowlBack/GrowlBack.toc` sits under the Forever client's `Interface/AddOns` directory. Enable the add-on in the client. Type `/growlback` to open preferences. `/growlback preview` simulates example emotes without sending anything; `/growlback status` prints settings. `/growlback test` sends a real growl, and `/growlback log` shows the latest local diagnostic entries.

Built for the WoW Forever 1.60.1 client (interface 16001). Compatibility with other editions is not established.

## Deutsch

Streichel mich und ich knurre zurück! Growl Back reagiert auf Emotes anderer Spieler, die unmittelbar deinem Charakter gelten. Du legst die Antworten fest, kannst tierische Laute auf Tiergestalten begrenzen und Pausen einstellen. Gilde und Freunde werden auf Wunsch angeschnurrt statt angeknurrt, und für einzelne Spieler kannst du eigene Antworten festlegen. Emotes ohne Ziel oder zwischen anderen Spielern werden ignoriert. Öffne die Einstellungen mit `/growlback`. Mit `/growlback vorschau` kannst du Beispiel-Emotes ohne echte Chat-Antwort testen. Das Debug-Log bleibt lokal auf deinem Rechner; es kann Spielernamen und auf dich gerichtete sowie eigene Emote-Texte enthalten, wenn du es einschaltest.

## Development and release

The mocked Lua 5.1 tests are in `tests/`. See [release setup](docs/RELEASE.md) and [CurseForge listing](docs/CurseForge-Listing.md). Licensed under [MIT](LICENSE). Original mascot artwork; unofficial project, not affiliated with Blizzard or the Forever client maintainers.
