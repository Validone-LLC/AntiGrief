# AntiGrief

A loot helper for **WoW: Forever**. AntiGrief scans your group's gear and tells you when someone rolls Need on an item that doesn't suit them: a warrior on a caster dagger, a mage on plate, or something far worse than what they already wear.

Alerts are **private by default**. Only you see them, unless you turn on group announcements.

## What it does

- **Flags misfit Need rolls.** It checks the item against the roller's class, armor and weapon skills, stats and the gear they're wearing. If their gear hasn't been scanned yet, it inspects them first. An item's level requirement doesn't count against anyone, because Needing gear you'll grow into is normal while levelling. Each finding is rated Low, Medium or High, and you choose which level alerts you.
- **Follows up on the win.** If the flagged player wins the item, you get a chat line and the raid-warning sound.
- **Checks they equip it.** About 2 minutes after a flagged win, once nobody is fighting, it looks at the winner's gear again. If the item still isn't equipped, you get an alert with an alarm sound.
- **Fit report on new drops.** When an item drops, it lists who in the group it suits and who it doesn't. This one is only in your chat.
- **Shows fit on roll windows and tooltips.** A small badge under the loot roll window and an extra tooltip line show who the item suits.
- **Keeps a log.** Every flag, win and equip check is saved. You can review it in the log window, filter it by player or severity, and see per-player totals.
- **Counts repeats.** A player's second flag in the same dungeon is called out as such.

## A flag is a hint, not proof

There are honest reasons to Need an item that looks wrong: an off-spec set, a friend in the group the item was won for (Bind on Pickup items can be traded for 2 hours), or gear saved to put on after the pull. Talk to people before you kick them. Group announcements are off by default and use neutral wording ("doesn't look like a fit").

## Install

Install it with the CurseForge app, or by hand:

1. Download the zip and extract it into `World of Warcraft\_forever_\Interface\AddOns\`, so that the folder `AddOns\AntiGrief\` contains `AntiGrief.toc`.
2. Restart the game. A `/reload` doesn't pick up a newly added addon.

## Gear scoring

To decide whether a Need is an upgrade for the player rolling, AntiGrief can use a gear comparison addon. You need it installed, not the players you group with.

| Choice | How it judges |
| --- | --- |
| [ForeverMyBIS](https://www.curseforge.com/projects/1785363) (recommended) | Its score for the roller's class, spec and level |
| [Forever Leveling BiS](https://www.curseforge.com/wow/addons/forever-leveling-bis) | Its stat weights for the roller's class, spec and level |
| [Pawn](https://www.curseforge.com/wow/addons/pawn) | Its scales for the roller's class |
| AntiGrief's own weights | Built-in stat weights for the roller's class and spec; simpler, so only clear downgrades are flagged |

The **Gear scoring** option picks one. Automatic, the default, uses ForeverMyBIS if it's installed, then Forever Leveling BiS, then Pawn, then AntiGrief's own weights. If the addon you pick isn't installed, AntiGrief's own weights are used. Item levels are never used.

If the stats of an item can't be compared, it isn't called a downgrade. For rings, trinkets and one-handed weapons, a drop has to be worse than both worn items; next to a shield or a held off-hand item, only the main hand counts. AntiGrief's own weights were set with [ForeverMyBIS](https://forevermybis.com) as the reference.

Except with Pawn, the roller's spec is used when their gear scan shows it: at least 10 talent points, more than half of them in one tree. Everyone is scanned again at the first drop after they join, in case they changed spec. Feral druids are judged as both cat and bear. Otherwise every spec of their class is tried, and the item only counts as worse if it's worse for all of them. Pawn always tries every scale for the class. With a scoring addon, an item worth nothing to any of them is flagged too, except that ForeverMyBIS and Forever Leveling BiS never flag trinkets, relics and items with only armor or weapon damage this way. AntiGrief's own weights don't judge trinkets and relics at all.

Your own ForeverMyBIS settings (custom weights, talents, tank list) aren't used to judge other players. A weight profile you made in Forever Leveling BiS for their spec still is.

Forever Leveling BiS only scores items for your own character, so AntiGrief takes its stat weights for the roller and adds up the item's stats, weapon DPS and speed itself. The result is close to its tooltip score but not identical: hit caps, set bonuses, item effects and racial bonuses aren't counted.

## Commands

`/ag` or `/antigrief` lists everything. The common ones:

| Command | What it does |
| --- | --- |
| `/ag config` | Open the options panel (also in Esc > Options > AddOns) |
| `/ag status` | Settings and scan progress |
| `/ag on` / `/ag off` | Enable or disable |
| `/ag log` | Open the log window |
| `/ag test <shift-click an item>` | Judge an item against your group |
| `/ag pretend [name] <shift-click an item>` | Try out the alert as if someone rolled Need on the item. With group announcements on, the group sees it too, marked "(test)" |
| `/ag scan` | Re-scan the group's gear |
| `/ag gear <name>` | Show a group member's scanned gear and what it scores for them |
| `/ag sev 1-3` | Lowest severity that alerts (1 Low, 2 Medium, 3 High) |
| `/ag ignore <name>` | Never flag this player (again to undo; on its own, lists them) |
| `/ag scoring auto`, `fmb`, `flb`, `pawn` or `own` | Choose what judges upgrades: automatic, ForeverMyBIS, Forever Leveling BiS, Pawn or AntiGrief's own weights |
| `/ag sound`, `screen`, `announce`, `drops`, `minimap`, `tooltip`, `badge`, `friends` | Toggle a setting |
| `/ag history` / `/ag clear` | Full history in an **AG Logs** chat tab, or clear the log |
| `/ag feedback` | Discord link for feedback and bug reports |

The minimap button opens the log and the settings too. Tip: create a chat tab named **AntiGrief** and all of the addon's messages go there.

## Settings worth knowing

- **Minimum severity** (default Medium): lower findings are still logged, just not alerted.
- **Gear scoring** (default Automatic): what judges upgrades, see [Gear scoring](#gear-scoring).
- **Play sound** (default on): the raid-warning horn when a flagged player wins the item, and an alarm when they still haven't equipped it. Need rolls themselves make no sound.
- **Announce to group** (default off): posts a one-line note to party, raid or instance chat, at most one message every 30 seconds.
- **Don't flag friends or guildmates** (default on).

## Language support

Loot messages are read with the game's own strings, so Need detection works in every client language. Item stats are read in every client language. Only the check of an item's "Equip:", "Use:" and "Chance on hit:" lines is English, and other client languages skip it. With Forever Leveling BiS, percentage hit and crit on "Equip:" lines are also only read on English clients.

## Feedback

Bug reports and ideas are welcome on Discord: <https://discord.gg/3GSsbDWWbM> (or type `/ag feedback` in game).

## Support

If AntiGrief saves your loot, you can support its development on [Ko-fi](https://ko-fi.com/validone). It's entirely optional, and every feature stays free.

## License

MIT, see [LICENSE](LICENSE).
