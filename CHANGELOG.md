# Changelog

## 1.3.0

- Purr at guild members and friends (character and Battle.net friends) instead of growling at them. Can be switched off.
- New page "Players": choose for a single player which emote gets which answer. These lines come before guild, friends and the general answers. Add a player by name or by targeting them.
- Guild members, friends and listed players are answered even if you petted them before.
- `/growlback status` also shows the new settings.
- Checked with simulated tests only; guild, friend list and the new page are not yet confirmed in the game.

## 1.2.2

- Remove the second chat command. `/growlback` is the only command.

## 1.2.1

- Add `/growlback status` and a read-only `/growlback preview` plus a UI button.
- Add local sample emote checks without sending a real reply or altering cooldowns.
- Diagnostic logging now defaults to off for new users; existing preferences are retained.
- Add regression tests and release automation.
- Remove the nearby-emotes option completely. Only emotes addressed to the player's own character can trigger a reply; unrelated emotes are no longer collected for diagnostics. Existing preferences are retained except the obsolete option.
- First public release for WoW Forever 1.60.1.
