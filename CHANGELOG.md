# Changelog

## Unreleased

- **Hand over supplies on a tip** (Portal section, off by default): a portal-only customer who tips at least the
  big-tip amount below gets water/food only when this is on. Water/food trades keep the existing big-tip gift row
  in the Water and food section.

## 0.5.5

- A short line in Trade or General with only a portal word and one city ("port uc", "uc portal") is taken as a
  request, with no "wtb" or "lf" needed; more typos of "portal" are known ("poratl"). An advert naming several cities
  is still left alone (both builds).
- **Portal chat tab:** your customers' whispers (theirs and yours), group chat while the service is on and the
  addon's own lines now go to a "Portal" chat window of their own, made once right above the chat window, so both
  are in sight. General no longer fills up with them; other players' whispers stay where they were. Move it by its
  tab, size it by its corner (drag the tab onto the chat window to dock it there instead). Settings >
  Portal tab or `/pf chat` switches it off (closing the tab does too); "Also keep in General" shows the lines in both.
  With "New whispers: new tab" a customer's whisper tab is closed at once, as their whispers are in the Portal tab.
  When the tab is made, a popup offers one interface reload, so your own chat box keeps working cleanly. In retail's
  chat lockdown (combat, instances) the game keeps the lines from addons: they show in General as usual (both builds).
- **Yell the advert:** a right click on the horn yells the advert, a left click still sends it to the channel set in
  Settings. The yell has its own 30 s pause, so both can go one after the other. With Shift held the horn sends the
  stuck-player advert (left: channel, right: yell); before, that was the right click (both builds; no stuck-player
  advert on retail).
- The bar works like a window: a click on it brings it in front of every other window, a click on another window
  (a vendor, the bags, the map) or on the world puts it back under them. Before, once clicked it stayed over
  everything but the map (both builds).
- **Your own portal asks first** while the service is on: the first click on it is held back ("Your own portal! Click
  again within 3 s to go through"), a second click within 3 seconds goes through. With the service off it works as
  before. `/pf confirm` switches it off or on (both builds).
- A player who asks for water or food without a level and turns out to be above the level you make is told once
  they join: "Heads up: the best I can make is lvl 35 water, below your level. Still want it?" (new "Above your
  level" message in the Messages tab, empty = not sent). WoW Forever / Classic Era.
- A player already in your group who asks for more ("buy water" in group chat, or a whisper) gets an answer where
  they asked: "Got it, Ali: water. I'll open a trade in a moment." Before, a request in group chat was taken but not
  answered (new "Extra request in group" message, empty = no answer; both builds).

## 0.5.4

- The bar comes in front of the world map window when you click it, and goes back under it when you click the map or
  open it (both builds).
- **The bar's X stops the service** instead of hiding the bar: the bar shrinks to its icon, and a click on the icon
  starts the service again. A left click on the minimap button also starts it when it is off.
- The bar is on screen at every login (as its icon while the service is off), unless "Show the one-key bar" is
  switched off in Settings; `/pf bar` switches that setting too.

## 0.5.3

- Whispers name the water and food level you can actually give, not the one asked for: a level 55 player asking a
  mage who makes level 45 water reads "water (lvl 45, the highest I can make)".
- A public request for a higher water or food level than you can make ("WTB water lvl 55") is no longer taken. A
  whisper still is, with the level you give in the reply.

## 0.5.2

- **Water and food by the customer's level:** a level 45 player can't use level 55 water. The level comes from the
  game once they are in your group, or from the request ("lvl 45 water", "level 30", "lv52"). They get the best
  water and food they can use, the bar conjures that rank (for example "Conjure water (lvl 45)"), and the gift for a
  tip follows the same rule. "lvl 45 water" is no longer read as 45 waters. Reported on CurseForge.
- **The city they are in no longer counts as where they want to go:** in "port to UC from Org" or "lf port to TB,
  im in Org", the city after "from" or "in" is skipped, and so is the city you are standing in when more than one
  city is named. Both builds. Reported on CurseForge.
- **Blocked calls in combat fixed:** the once-a-second range check on group members (`CheckInteractDistance`),
  which the game blocks in combat, is no longer made in combat. That was the "The game blocked this call: UNKNOWN()"
  line repeating every second while fighting in a group.
- Chat lockdown (combat, instances): events whose text or names come as secret values are skipped in both builds,
  and whisper tabs are not touched while their target is secret.
- A blocked call is logged with the combat state, what the one-key button was set to and the call stack; chat says
  it at most every 30 seconds and never in combat.
- The spell buttons' transparency is set only when it changes.

## 0.5.1

- **Bar tab** (both builds): size the bar from 50% to 150%, lock its position, move it back to the screen center,
  line the buttons under the panel up left, center or right (center is the new default), and choose how many
  buttons go in a row. Also from chat: `/pf bar lock | scale 50-150 | left | center | right | reset`.

## 0.5.0

- **Retail WoW (Midnight 12.x) support:** a retail build of Portal Forever (`PortalForever-<version>-retail.zip`),
  same name, window and `/pf` commands. Every retail portal (only the ones you know get a button, in rows), Mana
  Buns in place of water and food, adverts to Trade (Services), and the Midnight chat rules respected. No Rune of
  Portals, lockboxes or stuck-player service there. `/pf spells` shows what the game says about each portal.

## 0.4.7

- Messages tab: the labels no longer overlap the boxes. Each label now sits left of its box, and the longer
  explanation shows when you hover the box.
- Sales tab: more room between the Blacklist / All history buttons and the Remove buttons under them.
- A mage who knows no portal yet (below level 40) no longer gets "Out of Rune of Portals!" warnings, and the
  advert is not held back for runes. The advert no longer names SW / IF / Darn when no portal is known.

## 0.4.6

- **Hidden in combat:** the bar and the main window hide while you are in combat and come back after it (the
  game's secure state driver does it, so nothing is blocked). The one-key binding still works. Turn it off on the
  Settings tab: "Hide the bar and window in combat".
- Fixed "BLOCKED: PortalForeverBar:StopMovingOrSizing()": a drag of the bar or the main window that ends in combat
  now finishes after the fight, and no drag starts in combat. The window does not open or close in combat (it holds
  secure portal buttons); a chat line says so.
- **Minimap icon:** left click opens or closes the window, right click opens Settings, Ctrl + left click hides it,
  drag moves it. **Minimap icon** on the Settings tab or `/pf minimap` brings it back.
- **Reagent Economy (WoW Forever Legacy talent):** with 0 Runes of Portals the addon now checks whether the portal
  spell can still be cast. If it can, portal requests, the advert and the one-key button go on, and the window shows
  "Rune of Portals: 0 (not needed)". If the talent stops working (it can after a death, until a relog), a red
  warning says the portals need runes again and portal requests stop.

## 0.4.5

- The Sales tab has a **Blacklist (N)** button: the bottom block then lists the blacklisted players, newest first,
  each with a **Remove** button. `/pf black` opens this view too.

## 0.4.4

- A group member with no row in the queue (a player who invited you, or asked in words that were not caught) who
  takes water or food in a trade without a tip now gets a row, so leaving without a tip is reported and asked about.

## 0.4.3

- Blacklist: when a player who got a portal, water, food or a lockbox opened leaves the group without a tip, chat
  says so and a popup asks whether to blacklist them (never by itself). Public requests from a blacklisted player
  are passed over; a whispered request or price question gets the new
  "To a blacklisted player who whispers" message (once every 10 minutes). A tip in a trade clears it. On/off on the
  Settings tab, `/pf black [name]`, `/pf unblack <name>`.
- The advert and the price answer say the level of your water and food ("WTS ... + lvl 55 water & food"), from the
  highest Conjure Water / Food rank you know, through the new `{conj}` token. An advert left at the old default text
  is updated by itself.
- A whisper that only asks the price ("50s?", "how much?", "is it free?") gets an answer: the new "To a price
  question" message on the Messages tab (empty turns it off). Once a minute per player, not while AFK.
- Common typos of "portal" are understood ("protal", "potal", "portl" and others).
- The Messages tab shows the token help in the tooltip of a "{ }" button, so the extra message fits.

## 0.4.2

- A language change asks in a popup to reload the interface instead of asking you to type `/reload`.
- A minimize button (-) next to the bar's X: only the big icon stays, a click on it brings the bar back. The key
  binding keeps working.
- `/pf bar` while the service is off says the bar shows after `/pf on`, instead of hiding it.

## 0.4.1

- Runs on WoW Classic Era (1.15.9) too: the TOC lists interface 11509 next to 16001. The Scroll of Liminal
  Passage step is a WoW Forever item and does not show on Classic Era.

## 0.4.0

- English interface. A new install is in English; settings saved by an earlier version keep Turkish. Switch on the
  Settings tab or with `/pf lang en` / `/pf lang tr`, then `/reload`.
- MIT license, first public release.

## 0.3.2

- Your raid target icon goes on with your next one-key press (portal, conjure, trade), not a press of its own.
- Served customers are removed from the group with your next one-key press: the game blocks the removal from a
  timer.
- A key binding for each city's portal (Esc > Key Bindings > Portal Forever).
- AFK pause: no new requests and no invites while you are AFK.
- Rune of Portals warnings at 2 and 1 left; at 0 no portal requests are taken and the advert is not sent.
- Action log (`/pf log`): when the game blocks a call, chat shows what the addon did just before.

## 0.3.1

- No automatic trades or icons: the game allows them only from a click, so the one-key button offers them.
- Map pin whisper to a customer who joins the group away from you.
- The big-tip gift threshold in gold, silver and copper boxes.
- Options page under Esc > Options > AddOns.
- New logo.
