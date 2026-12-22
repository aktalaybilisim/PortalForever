# Travel: a mage goes to a far zone (WoW Forever)

What we found out about Scroll of Liminal Passage, the player search and group invites on WoW Forever 1.60.1, and what
`Travel.lua` / `TravelUI.lua` do with it. Written in December 2026 from the game's public UI code (branch `forever`,
1.60.1.71427), client data, other addons and their probe logs. **Tried in the game so far:** the search (Hillsbrad
Foothills: 50 players, 14 of them in Tarren Mill). Whether the scroll and the teleport were tried is not known. The open
points are in the last section.

## The scroll

| | |
|---|---|
| Item / spell | 213548 / 434752, 1 second cast, stacks to 5, no cooldown or level in the client data |
| Where from | the mage's Comprehension books ("Study" bundles); it can be traded |
| Target | a member of your own party; in a raid only your own group of 5 |
| Distance | any, other continent too; no flight path needed |
| Both sides | must be in an **inn with an innkeeper** (seen in the game, December 2026). Tents, campfires and the Cozy Sleeping Bag do not count (on the bag, aura 1331671, `IsResting()` still says true) |

- **It is a summon, not a teleport.** When the cast ends the game asks the *mage* "accept the summon?"
  (`CONFIRM_SUMMON`, 2 minutes). `C_SummonInfo.ConfirmSummon()` may be called by an addon.
- Nothing tells an addon that the player said yes in the game's own popup. The loading screen of the trip does
  (`LOADING_SCREEN_DISABLED`). In combat, or where `PlayerCanTeleport()` is false, the popup's Accept is greyed out: the
  key waits then too.
- **A target who is not resting:** the cast still ends as a success (`UNIT_SPELLCAST_SUCCEEDED`), then the red line
  "Invalid target" comes. No scroll is used up.
- Whether another player rests cannot be read by an addon. The town they stand in can (see below).

## The player search (/who)

The search itself is in `Who.lua`: one at a time, for this window or for the city of a customer (`Ask.lua`).

- `C_FriendList.SendWho(filter, origin, { classIDs = {}, raceIDs = {}, uiMapIDs = { map } })` works only from a click or
  a typed command. It answers in about 0.2 s with **50 players at most**.
- `WhoInfo.area` holds the **subzone** ("Camp Mojache"), not the zone. Logs from a Forever client for Feralas show
  5 to 13 of 50 players in Camp Mojache. So players in an inn town can be listed first.
- The text filter is `z-"Feralas"` (the prefix is the global `WHO_TAG_ZONE`); the map filter does not depend on the
  language.
- The game's own Who window (`LFGWhoListFrame`) opens on every `WHO_LIST_UPDATE`. While our search is on its way it
  does not listen to that event, and it does again one frame after the answer. A Who window the player has open is left
  alone.
- The server makes you wait between two searches. Sources say 5 to 15 seconds. We wait 5 and obey the game's own
  message (`WHO_COOLDOWN`) when it names a longer time.

## Whispers and invites

- A whisper is allowed from code, except while the game locks chat (`C_ChatInfo.InChatMessagingLockdown`).
- Forever names have a surname ("First Surname"). `WhoInfo.fullName` is used unchanged as the whisper's target.
- Somebody who is in a group cannot be invited, so nobody is asked while we are in one.
- The invite's popup is the player's to accept: an addon that hides it declines the invite.
- `C_PartyInfo.LeaveParty` has no restriction. We still do it from a key press only.

## Fair to strangers

These are fixed in the code, not settings:

- one click, one whisper, to one player, with at least 5 seconds between two;
- the same player is not asked again for an hour, also after a relog (`PortalForeverDB.travel.asked`);
- at most 10 players within an hour, whoever they are, counted from the same list; `Travel.whyNot` says when the next may
  be asked;
- who answers "no" or "stop" leaves the list and is never asked again (`PortalForeverDB.refused`). Who wrote that to a
  portal invite of ours is in the same record;
- no whisper when it would be pointless: no scroll in the bags, or already in a group;
- nobody on our ignore list, the game's own one (`C_FriendList.IsIgnored`) or the blacklist is listed;
- we invite a player ourselves only after they answered, once a minute at most.

## What the addon does

1. **Zone**: `/pf go feralas`, the scroll icon on the bar, "Travel to a zone..." on the Portals tab, or Ctrl + left
   click on the minimap icon. The window lists the zones with an inn for our faction (`ns.TRAVEL_ZONES`).
2. **Search**: a click on a zone. Only players in an inn town are listed; the others are counted in the header.
3. **Ask**: one button per player sends `msg.travelAsk`. What they whisper back is not taken as a customer's request.
4. **Invite**: their answer turns the button into **Invite**. Their own invite is accepted by the player.
5. **One key** (`Travel.step`, before every service step, with the service on or off): use the scroll on them, accept the
   summon, and, once there, leave the group. After each press the button does nothing for a moment, because a key press
   clicks twice and the second click must not use another scroll.
6. On arrival the host gets `msg.travelThanks` once.

A stuck customer's scroll (the older feature) uses the same "accept the summon" step.

## The window

`TravelUI.lua` only shows what `Travel.lua` knows. It decides nothing about who may be asked.

- **Band on top:** the one-key button, the next thing to do in words, the four steps (done ones ticked, the current one
  lit), the number of scrolls and whether we rest.
- **Left page:** one page per continent. Each zone has its levels and inn towns. Zephras Isle belongs to no continent
  and stands at the end of both. The page turns to the zone of a new search, after that the player turns it. Levels and
  continents are the `ZONES` table in `TravelUI.lua` (from Navigator Forever). A zone missing there asks
  `C_Map.GetMapLevels`.
- **Right side:** the chosen zone with its own map as the header, then the players: class, level, place, and a button or
  the state (waiting, answered, invited, invited you, in their group). Their invite is read from `PARTY_INVITE_REQUEST`.
- **Under the list:** what just happened, and below it in orange why nobody can be asked now. That line is
  `Travel.whyNot` for anybody, so a new rule there (a limit on whispers) shows its reason with no change in the window.
- **Whisper text:** a sheet that opens over the list, with the whole text, its length and how it will look when sent.
- **Art:** only the game's own: the portrait frame's stone, the spellbook's parchment, list rows, class icons, the
  zone's map tiles, and the red buttons of the addon's other windows. `art` and `artPart` ask `C_Texture.GetAtlasInfo`
  first. A missing piece becomes a plain colour, so no green square can appear.

## The inn towns

From QuestieDB's Forever innkeepers, checked against wowhandbook.com's list of 58 hubs. Mount Hyjal was on it and is
left out: the scroll said "Invalid target" in Cradle of Tranquility and Mourning's Rest. The list is not checked in the
game everywhere, so the addon learns too (`PortalForeverDB.travel.places`): a town where the scroll did not reach two
players and never reached one is taken out, and a town it reached once stays. The names are English: on a
client in another language the search works, only the "inn town" group is missing. The name of the town in
Shen'dralas is not known.

## Other addons that do this

Liminal Passage - Mage Teleport Helper, LiminalFinder, Passage, Portaxi, LLPN, PortalRoulette, and the library
LibSharedScrollsNetwork-3.0 (players who run it offer themselves as targets). We use none of their code.

## Still to be checked in the game

1. Does the search open no window and write nothing in chat? Does Social > Who work as usual afterwards?
2. How long is the real pause between two searches?
3. Is a player under "May be in the inn" really reachable, and does the scroll work on them?
4. After the cast: does the button say "Accept the teleport", does one press accept it, and is **one** scroll gone?
   Does an empty popup stay on the screen?
5. In the player's inn: the thank-you goes out once, and the button offers "Leave the group".
6. A host on another **layer** (another copy of the zone): do you land next to them?
7. The towns both sides use (Ratchet, Booty Bay, Gadgetzan, Everlook, Cenarion Hold, Light's Hope Chapel, Dalaran): are
   they under "May be in the inn"? If not, the game names the inn's place differently: add it to `ns.TRAVEL_ZONES`.
8. Accept the teleport in the game's own popup once: does the button go on after the loading screen?
9. A fight with the window open: it should close and come back after the fight.
10. How the window looks: the paintings under the metal frame, the stretched rows and buttons, the zone's map in the
    header, long names, typing a long whisper, the scroll bar, the icon on the bar in all three sizes.
11. The line of the player who invited us: does it say "Invited you!", and does that go away when the invite is declined?

## Sources

- https://github.com/Gethe/wow-ui-source (branch `forever`): FriendList, SummonInfo and PartyInfo API documentation,
  `LFGWhoListFrame`, the `CONFIRM_SUMMON` popup
- PortalRoulette, `docs/FOREVER-PROBE.md`; Portaxi, `docs/INN_HOP_PLAN.md`
- https://wowhandbook.com/classes/mage/liminal-passage
- QuestieDB (Forever innkeepers)
