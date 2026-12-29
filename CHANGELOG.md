# Changelog

## 1.3.2 (2026-12-29)

For WoW: Forever 1.60.1. Existing settings and logs carry over.

- The gear scan now reads the player's talents, so with ForeverMyBIS or Forever Leveling BiS a Need is judged for their actual spec instead of every spec of the class. It takes at least 10 talent points with more than half in one tree; other builds are still tried as every spec. Feral druids are judged as both cat and bear, and Retribution paladins as Shockadins too where the scoring addon has that build.
- Everyone in the group is scanned again at the first item that drops for a roll after they join, so a player who joined as Feral and switched to Restoration is judged as Restoration. A Need waits up to 10 seconds for that scan, unless the item is wrong for the class anyway. Until it's in, their earlier spec isn't used.
- The stat check for Paladins, Shamans and Druids follows their talents as well, and names the spec: Strength gear is flagged for a Holy Paladin, for example.
- Group members are scanned wherever they are. AntiGrief used to wait until they were within inspect range, but Forever allows inspecting at any distance.
- A gear scan now keeps reading until everything the player wears has loaded, for up to 3 seconds. Right after logging in, a scan could catch only some of their items and treat the other slots as empty.
- The details of everything a scanned player wears are now loaded with the scan. Worn items the game hadn't loaded yet were left out of the upgrade check, so a poor Need could be missed, or a ring or trinket judged against only one of the two worn.
- Upgrades are judged by stats only. Item levels are no longer used, and the **Upgrade margin** option and `/ag margin` are gone.
- AntiGrief has its own stat weights for every spec, used when you have none of the supported scoring addons or pick **AntiGrief's own weights** under Gear scoring (`/ag scoring own`). They're simpler than a scoring addon's, so only clear downgrades are flagged, never above Medium. They replace "Item level only".
- If an item can't be scored, it's no longer called a downgrade. For rings, trinkets and one-handed weapons, both worn items have to be scored first.
- One-handed weapons: with a shield or a held off-hand item, only the main hand is compared. One-handers aren't compared with a two-hander, or an off-hand weapon with a shield.
- `/ag gear <name>` shows the player's spec and talent points, and what each item scores for them instead of its item level.
- `/ag pretend [name] <item>` tries out the alert as if someone in your group rolled Need on the item, including the group announcement (marked "(test)") if you have it on. It says why if something can't be shown, and nothing goes in the log.
- Strength no longer counts as a stat that doesn't suit a Hunter. Survival fights in melee on Forever and uses it.
- With ForeverMyBIS, other players are judged by its own numbers. Your custom weights, talents, race, dungeon Hit setting and tank list no longer affect their level 60 scores.
- With Forever Leveling BiS, a roller whose spec isn't known is no longer tried as its PvP builds, or as end-game builds they're too low level for. Those made poor Needs look better than they were.
- Forever Leveling BiS: expertise on gear is counted (English client).
- Intellect and spell power now count as useful for Retribution Paladins and Enhancement Shamans.

## 1.3.1 (2026-12-11)

For WoW: Forever 1.60.1. Existing settings and logs carry over.

- Pawn scoring works again with current Pawn (2.14). Pawn no longer offers the global AntiGrief checked to see whether Pawn was ready, so Pawn scoring was silently never used and upgrades were judged by item level instead.
- With ForeverMyBIS 0.2.78, a plain dagger or fist weapon is no longer flagged High as "no value" for a caster.
- With ForeverMyBIS, a bear druid is judged as ForeverMyBIS's Feral tank spec, and a druid or paladin whose spec isn't known is also tried as Feral tank or Shockadin.
- Pawn now treats an item within half a point of what the roller wears as even, like ForeverMyBIS and Forever Leveling BiS, so it no longer flags "0% below". Trinkets, relics and items with only armor or weapon damage are no longer flagged "no value" by Pawn.
- A Need that was first judged below your alert level, for example before the roller's gear was scanned, now alerts if a later look finds it worse. The log entry is updated instead of the alert being lost.
- An inspect that comes back with no gear at all (another addon's inspect, or the player moving out of range) is retried instead of being taken as an empty character. This could cause a false "still hasn't equipped it" alarm.
- AntiGrief no longer inspects group members while Blizzard's talent window is showing someone else's talents.
- Group announcements stay within the chat length limit, and an item named in the reason is sent as plain text.
- Hiding the interface (Alt+Z, a cinematic) no longer marks the Gear scoring notice as read.
- Forever Leveling BiS: bonus armor is counted under its own weight, and its item cache is capped.


## 1.3.0 (2026-12-08)

For WoW: Forever 1.60.1. Existing settings and logs carry over.

- The upgrade check can now use [ForeverMyBIS](https://www.curseforge.com/projects/1785363). With ForeverMyBIS installed, a Need is checked against the roller's class, their spec when the game reports it, and their level. If ForeverMyBIS scores the item below what they're wearing in that slot for every spec they could be, it's flagged: Medium, or High when it's 20% or more below.
- With ForeverMyBIS, an item worth nothing to any of the roller's specs is flagged High. Items with only armor or weapon damage, trinkets and relics are never flagged this way. Items within half a point of what the roller wears count as even, not as "not an upgrade".
- New **Gear scoring** option to choose what judges upgrades: Automatic, ForeverMyBIS, Forever Leveling BiS, Pawn or Item level only. Automatic, the default, uses ForeverMyBIS if it's installed, then Forever Leveling BiS, then Pawn, then item level. If the addon you choose isn't installed, item level is used. Also `/ag scoring auto | fmb | flb | pawn | ilvl`, and `/ag status` shows which one is in use.
- [Forever Leveling BiS](https://www.curseforge.com/wow/addons/forever-leveling-bis) is supported as well. Its public API scores items only for your own character, so AntiGrief takes its stat weights for the roller's class, spec and level and scores the item's stats, weapon DPS and speed itself. This is close to its tooltip score but not identical: hit caps, set bonuses, item effects and racial bonuses aren't counted. Items worth nothing to any of the roller's specs are flagged High, with the same exceptions as ForeverMyBIS.
- A one-time notice after logging in explains the new option: which comparison addons are supported, that one has to be installed for AntiGrief to use it, and which one you have. It shows once per account and can be closed with OK, Open settings or Escape.
- Pawn scoring works as before. The "Use Pawn scoring" option is replaced by Gear scoring, and `/ag pawn` by `/ag scoring pawn`. If you had turned Pawn scoring off, Gear scoring starts at Item level only.

## 1.2.1 (2026-12-04)

For WoW: Forever 1.60.1. Existing settings and logs carry over.

- Withdraws the 1.2.0 flag for players 10 or more levels above an item's level requirement. It didn't fire the way it should in real groups, so it's off while it gets reworked. Item level requirements are no longer judged at all, the same as in 1.1.0.

## 1.2.0 (2026-12-03)

For WoW: Forever 1.60.1. Existing settings and logs carry over.

- New High flag for players who have outgrown the item. A Need from someone 10 or more levels above the item's level requirement is flagged High, for example a level 33 rolling on gear from a level 15 dungeon. Players level 50 and up are exempt, because endgame gear spans a narrow level range. Items with no level requirement aren't checked.
- Being under an item's level requirement still doesn't count against anyone, as in 1.1.0.

## 1.1.0 (2026-12-03)

For WoW: Forever 1.60.1. Existing settings and logs carry over.

- An item's level requirement no longer counts against anyone. Needing gear you'll grow into is normal while levelling, so "requires level X, they're level Y" is never flagged now.
- Rolling Need on an item now gets the roller's gear checked first if it hasn't been scanned, or the scan is over 10 minutes old. AntiGrief inspects them straight away, ahead of anyone else waiting, and waits up to 10 seconds for their gear before judging the roll. Players out of range or in combat are judged on what's known, as before, with a "gear not scanned" note. Clear misfits, like plate on a mage, are still flagged at once without waiting.
- When a loot roll window opens, AntiGrief also refreshes the gear of any group member who hasn't been scanned, or whose scan is out of date.

## 1.0.1 (2026-11-28)

No in-game changes.

- Adds the CurseForge project ID to the addon's TOC, so the CurseForge app recognizes installed copies and offers updates.
- New versions are now published to CurseForge automatically alongside each GitHub release.

## 1.0.0 (2026-11-26)

First public release, for WoW: Forever 1.60.1.

- Flags Need rolls on items that don't suit the roller: armor type, weapon skills (including Forever's rogue axes and druid polearms), level requirement, stats and "Equip:" effects, and an upgrade check by item level or Pawn scale.
- Severity levels Low, Medium and High, with an adjustable alert threshold.
- Follows flagged Need wins, and checks about 2 minutes later whether the winner has equipped the item.
- Two sounds: the raid-warning horn when a flagged player wins the item, and an alarm when they still haven't equipped it. Need rolls are silent.
- Private chat alerts and an on-screen banner; optional, rate-limited group announcements.
- Fit report on new drops, a badge under the loot roll window, and item tooltip lines.
- Saved log with a log window (filters, per-player totals) and an "AG Logs" chat tab.
- Repeat counter per dungeon run, an ignore list, and friends and guildmates skipped by default.
- Options panel, minimap button with its own menu, AddOns-menu entry and `/ag` commands.
