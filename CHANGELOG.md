# Changelog

## 0.5.12

- **One download for all three games:** retail had a file of its own, and CurseForge's "Install with CurseForge app"
  button always handed out that one, so WoW Forever and Classic Era players who installed from the page got the
  retail build. There is now a single file for WoW Forever, Classic Era and retail, and
  each game loads its own build from it. Settings and key bindings stay. Reported on CurseForge.
- **No false warning for a young mage (retail):** a mage who knows Conjure Refreshment and no portal yet was told
  "this character knows no portal or Conjure Refreshment" each time the service started. Only a character who knows
  neither is warned now.

## 0.5.11

- **More water and food requests heard:** in Trade or General, "water?", "water 55", "water and food" and "can i get
  water" were not taken as requests, as they say no "wtb" or "mage", so the player was not invited and had no row
  to invite from. A short line made only of water or food words (with a level, an amount, "and" or "pls") now asks,
  and so does "can" or "could"; longer lines and adverts still do not (both builds).

## 0.5.10

- **A tip paid first counts:** a player who tipped in a trade before they were in the queue (they paid, then joined,
  or invited you to their own group, with no whisper between you) was asked about as leaving without a tip. Such a
  tip is now kept for 30 minutes and counted for them once they get a row (both builds).
- **A customer's /say counts:** a player in your group who said only "uc" in /say was not heard, as a bare city
  in a public line is no request. A /say or /yell line from a customer (in the queue or in your group) is now read
  like a whisper, so the city is taken; anyone else's line stays a public one (both builds).
- **Two portals, two countdowns:** with two portals open at once, only the last one's countdown showed and the
  first one was forgotten. Each portal now has its own line above the bar (the soonest to close at the bottom); a
  click on a line calls customers to that portal, and a customer who joins walks into the open portal of their
  city, whichever it is (both builds).
- **Portal chat on the bar:** a chat bubble button at the start of the bar's buttons switches the Portal chat on and off; it is grey
  while off, and whispers and group chat stay in the game's chat then. The Portal window's right-click menu has
  **Clear the chat** (both builds).
- **Copy the Portal chat:** a **Copy** button on the Portal window (and a line in its right-click menu) opens a box
  with the chat as plain text, all selected: Ctrl+C copies it. The text size lines left the right-click menu; **A-** /
  **A+** on the window do it (both builds).
- **Channels, one by one:** a **Channels...** button (Settings and Advert tabs) lists Say, Yell and every channel you
  are in, each with a **Listen** and an **Advert** box. The advert goes to the ticked chats in turn, one per click (the
  game sends a public line only from a click); the Advert tab shows which one is next. Say and Yell are listened to
  apart. The old Trade / General / Services boxes and the one advert channel carry over (both builds).
- **No whisper tabs for customers while the Portal chat is open:** with **Also keep in General** on, the game still
  opened a whisper tab for each customer. The tab is now closed whenever the Portal window is open; whispers from
  friends and Battle.net keep their tabs (both builds).
- **Nobody waits in the group from another city:** Trade chat is heard in every capital, so a player in Thunder
  Bluff can be invited by a mage in Orgrimmar. Such a customer still joins and gets the usual whisper that says
  where you are; if they are still in another city two minutes later, your next key press removes them (the button
  says so). Coming to your city takes the removal back (both builds).
- **No "Inviting you" before "I can't invite you":** a player already in a group got the invite whisper and, a
  moment later, the whisper that says no invite can come. The invite whisper now waits 1.5 seconds and is not sent
  when the game refuses the invite in that time (both builds).

## 0.5.9

- **Whisper tabs open again:** with the Portal chat as a tab in the game's chat (0.5.8), the game's own whisper tabs
  ("New whispers: new tab") stopped opening and whispers and Battle.net messages were hard to find. That tab was a
  chat window of the game, so it did this even with the addon off. The tab option is gone: the Portal chat is always
  the window of its own, and a Portal tab from 0.5.8 is closed once per character at login. The **Into chat**
  button, its title menu line, Settings > **As a chat tab** and `/pf chat tab` are gone with it (both builds).

## 0.5.8

- **Who whispers only "inv" is a portal customer now:** the advert asks for "/w me 'inv'", and a player who did just
  that and never named a city was not counted for the portal you opened. No trade for the tip was offered for them
  and nothing was said when they left without one. Now a customer in your group who named no city takes the portal
  you open: the one-key button offers the trade for the tip, and leaving without one is reported (both builds).
- **A polite whisper to who leaves without a tip:** "Hi Ali! I got no tip for a portal to Orgrimmar this time. A
  small tip next time would mean a lot, it keeps the portals coming. Safe travels :)". Sent once, and only to who
  got something for certain: water, food or an opened box in a trade, or a portal they were seen going through
  (next to you first, then on another map). Who left the group standing beside you, who answered from another
  city and never came, and a group member who asked for nothing get no whisper; you are still told. The text is
  on the Messages tab ("Left without a tip"); empty switches it off, and so does **Ask about who leaves without a
  tip** (both builds).
- **"You are already in a group":** when an invite fails because the player is in a group already, they now get a
  whisper saying so, once ("Leave it and whisper me 'inv' again, or invite me"). Before, they heard nothing and
  waited. Messages tab, "Already in a group" (both builds).
- **"Press the key to trade" on screen:** the game opens a trade only from a click or key press, so the addon cannot
  open it by itself. When a customer comes within reach, big letters now say "Ali is next to you: press the key to
  trade", once per customer (both builds).
- **Portal chat is a window of its own:** the Portal chat was one of the game's chat windows, so it could land in
  the chat dock next to General and its lines seemed to move there. It is now the addon's own window: customers'
  whispers, group chat and the addon's lines are written into it, it opens when the service goes on and closes when
  the service goes off. Drag it to move, hold its bottom right corner and pull to size it, scroll with the wheel, click a name to whisper,
  and make the text smaller or bigger with **A-** / **A+** at its top. Lines start at the bottom, as in the game's
  chat. The old "Portal" chat tab is closed once per character; no /reload is asked for the window (both builds).
- **...or a tab in the chat, your choice:** the **Into chat** button on the window (or a right click on its title
  line), Settings > **As a chat tab (next to General)**, or `/pf chat tab` and `/pf chat window`. As a tab, the
  Portal chat is in the game's chat: docked next to General, and dragged out
  by its tab like any chat tab. The lines are written into it the same way, so they no longer slip into General.
  A new tab asks for one /reload (a chat window made by an addon marks the chat box until then), so the tab stays
  in place while the service is off instead of being made again each time. Close the tab (right click on it) and
  the Portal chat goes back to its own window (both builds).
- Settings: the channels to listen to are two to a row, so the Chat block has room for its new line.
- Lines that were not taken as a request go to the log (`/pf log`): a whisper or a public line that speaks of a
  portal, a mage, water, food or a city and still was no request (a public one once per player every five
  minutes). A missed request can be found there. Other whispers are not written down (both builds).
- A customer who "inv"s from another capital is no longer counted for the portal you open where you stand, and a
  customer who got water is no longer counted for a portal cast for someone else (both builds).
- Fixed: a right click on a queue row opens a whisper to that player again on WoW Forever and Classic Era, and a
  customer's whisper tab is not closed while you type in it (the game moved both functions).
- **The portal's direction in Trade chat:** Trade chat is read in every capital, so an advert sent to a chat channel
  now says where the portal starts: "WTS UC 2 [Portal: Orgrimmar] [Portal: Thunder Bluff]" (or "portals UC 2
  Orgrimmar / Thunder Bluff" when the links do not fit), and the open-portal advert reads "Portal UC 2 Orgrimmar
  is open for 42 more sec!". Said or yelled adverts are heard only where you stand and stay as they were ("Portal
  to Orgrimmar is open"). The open-portal text has a new `{route}` tag for this; a text you wrote yourself is kept
  as it is. Asked by a player (both builds).
- **Hand over supplies on a tip** (Portal section, off by default): a portal-only customer who tips at least the
  big-tip amount below gets water/food only when this is on. Water/food trades keep the existing big-tip gift row
  in the Water and food section.

## 0.5.7

- **Call customers to an open portal:** while your portal stands, the horn on the bar (or a click on the countdown)
  sends a new advert, "Portal to Undercity is open for 42 more sec! Want in? /w me 'inv Undercity'": left click to
  the advert channel, right click yelled. The bar's bottom line says so while the portal is open. A player who comes
  for that city joins the open portal: no second portal is offered, they get the "portal is up" whisper and the trade
  for the tip as usual. The text is on the Advert tab ("Portal open"; `{secs}` = seconds left) (both builds).
- **Portal countdown on screen:** once your portal is cast, a line right above the bar shows how long it stays open
  ("Portal to Undercity: 45 s"), yellow from 20 s and red from 10 s, and goes when the portal closes (both builds).
- **No more requests for a portal to the city you stand in:** Trade chat is shared by the capitals, so "port to UC"
  read while you are in Undercity comes from someone in another city, and a portal from here takes nobody there.
  Such a request was taken, the player invited, and the bar waited with "you are already in this city". Now it is
  left alone and the log says why (`/pf log`); water or food asked in the same line is still taken. 0.5.2 only
  skipped your city when the line named another one too ("port to UC from Org") (both builds).
- **How many wait for each portal:** every portal button (on the bar and in the Portals tab) shows a green number in
  its top left corner: the customers in your group who asked for that city. It goes up as they join the group and
  down as each one goes through the portal (the game shows them on another map once it is open) or leaves the
  group; no number when nobody waits. Hover the button to see who they are. Asked by a player (both builds).

## 0.5.6

- **Works with Chattynator:** Chattynator hides the game's chat windows and shows the chat in its own, so the Portal
  chat window was never seen, and your customers' whispers, group chat and the addon's own lines showed nowhere.
  While Chattynator is on, no Portal window is made or used: all of it stays in Chattynator's windows. The setting
  is kept (Settings > Portal tab says why there is no tab), so the window is back when Chattynator is off. Reported
  on CurseForge (both builds).
- **A customer in another city gets no portal until they are with you:** Trade chat is shared by the capitals, so a
  request you read in Orgrimmar may come from Undercity. Such a customer was invited and the one-key button offered
  their portal at once, a rune for nothing. Now the button waits ("Ali is away (Undercity): the portal waits for
  them"), their row shows "Away: Undercity", and the portal is offered once they are in your zone or in sight. The
  invite whispers now say where you are ("I'm in Orgrimmar", the new `{city}` tag); a text you wrote yourself is
  kept as it is. Asked on CurseForge (both builds).
- **Bar sizes: small, medium, large** in place of the 50-150% scale. Medium and small are the large bar at 87% and
  75%, every part in the same proportions, but drawn at whole pixel sizes rather than scaled, so the letters stay
  sharp; every text on the bar now has a dark shadow. A scale you set before becomes the nearest size, and the bar
  stays where it was. Bar tab, or `/pf bar small | medium | large` (both builds).
- **Conjure from the bar's icon while the service is off:** a left click on the icon conjures water, Shift + left
  click conjures food (retail: Conjure Refreshment), so you can make your own without starting the service. A right
  click starts the service and opens the bar; before, a left click did that and a right click opened the main window
  (the minimap button and `/pf` still open it). Moving the icon by dragging never casts (both builds).
- **No lower water and food than you make for their level:** a level 60 player is no longer given level 45 water
  or food left in your bags when you make level 55; the bar conjures level 55 instead. The same for every level: a
  customer gets the rank you conjure for their level (and anything better they can use). When you don't make that
  level yet, they get the best you have, as before. WoW Forever / Classic Era.
- **Water only for mana users:** a warrior or rogue who asks for water (or water and food) gets food only, and the
  gift for a big tip gives them no water. The class comes from the game once they are in your group or in the trade.
  Asked for on CurseForge. WoW Forever / Classic Era (retail's Mana Buns are for everyone).
- **A request that comes while you are in someone else's group** (not the leader) now waits in the queue
  ("Waiting (not leader)") and is invited by itself once that group ends or you become the leader. Before, it said
  "You can't invite" and was never invited (both builds).
- A request left alone now says why in the log (`/pf log`): an ignored or blacklisted player, one served a moment
  ago (a public request is not taken again for 2 minutes), a full queue, or not being in a city (both builds).
- **A player who invites you to their group** now gets the trade for the tip like anyone: when your portal opens,
  a party member with no row becomes a customer of that portal, so the one-key button offers the trade (and leaving
  without a tip is reported). A request whose invite fails with "already in a group" is kept, as they are often
  inviting you; before, it was dropped (both builds).
- A trade that hangs ("You are already trading" with no trade window on screen, for example after a request nobody
  answered) is cancelled by itself, so the next press opens the trade; before, only a /reload helped. Trades opened,
  closed and completed, trade requests and the game's trade errors now go to the log (`/pf log`) (both builds).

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
