# Changelog

## 1.2.2

- Remove the second chat command. `/growlback` is the only command.

## 1.2.1

- Add `/growlback status` and a read-only `/growlback preview` plus a UI button.
- Add local sample emote checks without sending a real reply or altering cooldowns.
- Diagnostic logging now defaults to off for new users; existing preferences are retained.
- Add regression tests and release automation.
- Remove the nearby-emotes option completely. Only emotes addressed to the player's own character can trigger a reply; unrelated emotes are no longer collected for diagnostics. Existing preferences are retained except the obsolete option.
- First public release for WoW Forever 1.60.1.
