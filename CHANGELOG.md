# Changelog

## 0.5.17

- **The Arcane Intellect setting moved to the Portals tab** (under Water and food): on the Settings tab it sat over the
  Chat section.
- **My own words is a word pool now:** the lists and your cities are on the left; the words of the one you pick are on
  the right, each on its own. Type a word and press Enter to add it (several with commas), click a word to change it,
  its X takes it out. A word that is not used (too short, too common, past the 40th) is grey. Words you saved before are
  all there (both builds).

## 0.5.16

- **A customer who joins from another city goes sooner when you want customers in your city:** with "Ask first in a
  whisper" or "Look them up with /who first", who stays in another city is removed with your next press after 30
  seconds, not 2 minutes. Thanks to LootFever for the idea (GitHub PR 4).
- **Arcane Intellect for customers who use mana:** once nothing they wait for is on your key (portal, water, food,
  trade, the next invite), the key casts Arcane Intellect on a grouped customer who uses mana and has none, in a rank
  that lands on their level. Not while your mana is below 20% (you can change it), and switched off with
  **Arcane Intellect** on the Settings tab (WoW Forever and Classic Era).

## 0.5.15

- **The Travel window lists only players in an inn town (WoW Forever):** the scroll reaches nobody else, yet the
  players elsewhere in the zone were listed under them and could be asked. They are now only counted in the header
  ("50 players, 6 in an inn town"). A town where the scroll did not reach two players, and never reached one, is taken
  out of the list, and a zone left with no town goes too.
- **Mount Hyjal is off the Travel list:** the scroll says "Invalid target" in Cradle of Tranquility and Mourning's Rest.
- **The Travel window with the service off:** Ctrl + left click on the small bar's icon (service off, or minimized)
  opens the window without starting the service; it casts nothing. While Ctrl is held the icon turns into the scroll,
  grey when there is none in the bags.
- **"An inn", not "an inn or a city":** the one-key button, the window's tip and the whisper to a stuck player now ask
  for an inn with an innkeeper. Your whisper text changes only if it is still the old default.
- **No error on a click over the game's secure dialogs:** a click on a protected window (such as the SecureTransfer
  confirmation) gave "Attempt to access forbidden object"; such windows are now left alone.

## 0.5.14

- **Shift + left click hides the minimap icon,** as in the other Forever addons; it was Ctrl + left click. The chat says how
  to bring it back: `/pf minimap` or **Minimap icon** on the Settings tab. An icon you have hidden stays hidden (both
  builds).
- **Ctrl + left click on the minimap icon opens the Travel window** (WoW Forever); it was Shift + left click.
- The minimap icon follows the edge of a square minimap, and no longer follows the cursor after it was hidden in the middle
  of a drag (both builds).
- **No blocked action in combat:** a right click on the minimap icon, `/pf config`, `/pf black` and the buttons under
  Options > AddOns tried to open the window in a fight, which the game blocks. Now the chat says to try after the fight, as
  `/pf` did already (both builds).
- **The Portal window comes to the front with the bar:** with the bags open, a click on the bar brought only the bar in
  front and left the window on it behind them. A click on either brings both now, a click elsewhere puts both back under
  your other windows (both builds).
- **A customer who asks again stays on the list:** a request that waited for your click was dropped ten minutes after the
  first time they asked, even when they had just asked again. The ten minutes count from the last time now (both builds).
- **Battle.net whisper tabs stay open:** "Close quiet whisper tabs" took a friend's tab for a quiet one and closed it after
  45 seconds, in the middle of a conversation. Only players' tabs are closed (both builds).
- **"Stay out of other mages' groups" declines the invite on Classic Era too;** there it only left the group afterwards.
- Your raid icon is not compared while the game keeps it from addons: that could raise an error every second (WoW Forever).
- Less work in the background: a public line without a word about portals, water or food is put aside at once; the bags are
  not counted again every second; an item you do not have is looked for once, until your bags change; with the service off
  and the bar hidden nothing is refreshed (both builds).
- Classic Era no longer saves who wrote "stop" for good: that list is for journeys, which only WoW Forever has. The 30
  minutes without an invite stay.

## 0.5.13

- **New: travel to a far zone (WoW Forever).** Pick a zone and the addon searches the players in it, those in an inn town
  first. One click asks one of them in a whisper for a short group invite; once you are in their group, the one-key
  button uses Scroll of Liminal Passage on them, accepts the teleport and then offers to leave the group. It opens from
  the scroll on the bar (next to the Portal chat button), the Portals tab, Shift + left click on the minimap icon or
  `/pf go feralas`, and works with the service off too. Its window is an open book: the zones on the left page, the
  players found on the right one, and the four steps of the journey lit up as you go. One whisper per click, at most 10
  players an hour, and the same player not again for an hour. Who answers "no" or "stop", or is on your or the game's
  ignore list, is never asked again.
- **How players are invited is one choice on the Settings tab now:** "Invite at once (no key needed)" is the default, as
  before. "Ask first in a whisper: are you here?" whispers once "I'm in Orgrimmar, are you here too?" and invites on a yes;
  without an answer in 15 seconds the invite is on your one key. "Look them up with /who first (needs your key)" makes your
  key search the player, one press for each: in your city they are invited, somewhere else they are not. "I send every
  invite with my key" is the old auto-invite box switched off (both builds).
- **The texts vary:** each ready whisper and advert has three to five versions now, and the same one is never sent twice in
  a row. Hover a box on the Messages or Advert tab to see them. A text of your own stays as you wrote it; write " // "
  between two versions of it and they take turns. "Say it differently each time" on the Messages tab switches it off. How
  many messages go out does not change (both builds).
- **Another mage's advert is no request:** a line that says "/w me 'inv ...'", as this addon's open-portal advert does, was
  taken as a customer by a second mage with the addon (both builds).
- **Your own words:** Settings > "My own words..." has a line each for portal, water, food, asking, invite, no / stop,
  sellers' words to skip, and the names of the cities, in any alphabet. Ready lists for Russian, Turkish, German, French
  and Spanish can be added with a button (no native speaker has checked them yet: corrections are welcome). A line at the
  bottom shows what the addon makes of a chat line. A request known only by your own words goes on the list and waits for
  your key: no invite or whisper goes out by itself. Asked for on CurseForge (both builds).
- **"WTB UC > OG" is a request:** a way from one city to another is read with ">", "->", "-", "to" and "2". The first city
  counts as where the player is. "UC > OG" with no word that asks may be a mage's advert: it goes on the list, with the
  Invite button only (both builds).
- **"You are already trading" with the next customer:** a trade request to a player who took the portal stayed open in the
  game, and meanwhile nobody could trade with you. It is taken back as soon as that customer is gone, after 5 seconds
  without an answer (Classic Era: 15) or when your key opens the next trade, and the button offers a trade again. A
  request you opened by hand is taken back too. When a customer opens a trade with you in the same moment as you, theirs is
  no longer cancelled as "hanging" (both builds).
- **"wtb portt UC" is read too:** common typing errors of port and portal count as the word (both builds).
- **Trade and General in every language:** the game's channels are known by their number now, not by an English name, so
  they are read in a Russian or German game too. What you ticked in Channels... stays. Idea
  and first version by KirillStub, pull request 1: thank you (both builds).
- **{from} in the advert:** the "UC 2" in front of the portals is a word of its own now. Take {from} out of the advert
  text to send it without. Saved texts keep sending the same line (both builds).
- **Two check boxes for the open portal:** "Portal open" on the Advert tab switches the "Portal to X is open for 42 more
  sec!" advert off, and "Whisper it to who joins the open portal" on the Portals tab the whisper (both builds).
- **No invite after invite:** a player who declined was invited again with each whisper that sounded like a request,
  and again from Trade two minutes later. On the first decline a small box next to the bar now asks you: "Ali declined
  the invite. Invite again?" It goes away by itself after 20 seconds or when a fight starts, and it comes once per
  player. No, no answer or a second decline: nobody is invited by itself for 5 minutes. Settings has both: "Ask me on
  the first decline" and "Wait after a decline" (1 to 60 minutes). The row stays with its Invite button and shows the
  time left ("Declined, 4 min"). An "inv" whispered to you ends the wait, once; "inv" in Trade, /say or /yell does not.
  Who writes "stop", "nvm" or "bot?", or has you on ignore, is not asked about and left alone for 30 minutes. The same
  30 minutes go for a player who says they are in another city ("im in org", "from uc"), or may be ("im in gadgetzan").
  No invite means no "Inviting you" whisper either, `/pf log` says why, and all of it outlives a /reload. "im in org" is
  no longer taken as the city they want, and "port uc to org" read in Orgrimmar no longer as a portal to Undercity.
  Reported on CurseForge (both builds).
- **Stock: left click water, right click food.** While the bar offers water for the stock, a right click on its icon or
  key makes food instead; the key on your keyboard and a left click go on making water. The bar says so: "Left
  water (51), right food (0)". Once the water you keep ready is there (Portals tab, 5 stacks), it says "Water full (100),
  make food (0)" and both make food (WoW Forever and Classic Era).
- **A customer who is in a group already: you ask to join it.** Your invite cannot reach them, so the addon sends the
  game's request to join their group and tells them so in the one whisper they get. Once their leader says yes
  you are in; when the game brings you their invite, it is announced on your screen for you to accept. One request per
  invite, one player at a time, and never while anybody is in your group: then they are told to leave theirs or to invite you, as before. An empty "Asking to join" text
  on the Messages tab switches it off. Classic Era has no such request (WoW Forever and retail).
- **Out of other mages' groups:** while the service is on, a group invite from another mage is declined, as some take you
  into their raid and sell their own portals there. Not declined: friends, your guild, a customer, who you wrote to in the
  last 10 minutes, and who you asked for a journey or a layer. A group or raid led by another mage is left at once, with the
  same exceptions and however you got in: nobody there gets your price or an invite, and you do not ask to join them again
  for 30 minutes. A group from before you switched the service on is left alone. "Stay out of other mages' groups" on the Settings tab switches it off (both builds).
- **Out of a customer's own group by itself:** when a customer invited you into their group, you leave it 5 seconds after
  they tipped and went through the portal, and the requests that waited meanwhile are invited. You stay while somebody in
  it still waits for something or may still take the open portal, without a tip, in a fight, a raid or an instance, and
  with "Kick who is served" off. Who did not tip: your one key leaves their group, where it offered to remove them, which
  only the leader can do (both builds).
- **At most 2 invites and 4 whispers per player in 30 minutes** by itself, whatever happens: no answer, already in
  another group, joining and leaving again. Your own press always works; a tip starts the count anew (both builds).
- **One whisper instead of three:** the invite whisper now holds the city, the price and the map pin of where you stand.
  When it gets longer than the game allows, the price is shortened first. Texts you changed yourself stay. Who joins your group before that whisper has gone out is not told
  "Inviting you" any more: the price or "tip first" and the map pin come in one whisper (both builds).
- **Service off means off:** whispers still waiting are dropped and the requests not yet in your group leave the queue,
  so nothing goes out later and nobody is invited for an old request. Customers in your group stay (both builds).
- **One press, one thing:** a press of the one-key button clicks twice (down and up), and a second passing or a trade
  opening in between could make the second click do the next job too. It no longer can. With "Convert to raid when the
  group is full" ticked the group becomes a raid with your press on an invite, not by itself (both builds).
- **Your mark goes on with a mouse click too:** a click on the one-key button, or a key press with the game's "cast on
  key down" off, did not put the raid target icon over your head, and it was not offered again (both builds).
- **The "left without a tip" whisper is off** unless you tick "Whisper to who leaves without a tip" in Settings, and
  it never goes out with the service off. You are still asked about the blacklist (both builds).
- **A stuck customer's scroll is one key to the end (WoW Forever):** the scroll asks "accept the teleport?" after its
  cast. The one-key button now gives that answer too.
- **The Portal window sits on the bar:** it first opens right above the bar, as wide as the bar. Drag it near the bar
  and it is pulled in, above the bar or under the buttons; it then moves with the bar and takes its width when the
  bar's size changes. Drag it further away to have it free again. Above the bar its top edge sets the height. A window
  you placed before stays where it is until you drag it to the bar (both builds).
- **The portal's countdown is under its icon:** an open portal counts down in big numbers right under its own button on
  the bar ("45s"; the last ten seconds in red, with tenths), each portal under its own, and the Portal window under the
  buttons moves down to make room. A click on it still calls customers. Next to the small bar it is a small portal icon
  with the seconds beside it. It now behaves as the bar does: it stays under your other windows and comes to the front
  with the bar, takes the bar's size and never goes past the edge of the screen (both builds).
- **The Portal window hides in combat too:** with "Hide the bar and windows in combat" on, the Portal window and the
  portal countdowns stayed on screen while the bar was hidden. They now go and come back with it. Customers' whispers
  are shown in the game's chat as well while the window is hidden (both builds).
- **Leaving without a tip is seen at once:** a customer who did not tip is now asked about as soon as the game shows
  them in the portal's city, not only when they leave the group. Seen too: who named another city and took this
  portal, who joined your group after the portal was cast with no whisper, and customers in a raid you made with
  "Convert to raid when the group is full" (both builds).
- **Removed 10 seconds after the portal:** a customer seen in the portal's city is due to leave the group 10 seconds
  later (before, 45 seconds after the cast), with your next press of the one-key button (both builds).
- **Tips from outside the group:** a player who pays after leaving the group is no longer asked about and comes off
  the blacklist; one who paid first is found by the first name too; with the service off, gold traded within 5 minutes
  of your portal counts as a tip. Who tips and leaves in the same second is not asked about any more (both builds).
- **The macro works:** the macro for the one-key button is `/click PortalForeverActionButton LeftButton 1`. Without the last
  two words the game casts nothing while its "cast on key down" is on (both builds).
- **Close the game for this update:** it adds new files, and the game finds those only when it starts. After a /reload the
  addon says so and stays off (both builds).
- **A log worth reading:** `/pf log` was filled by the bar's button settings at every login. They are now written only
  when they change (both builds).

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
