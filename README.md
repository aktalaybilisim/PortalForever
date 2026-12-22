<p align="center"><img src="media/PortalForever_logo.png" width="320" alt="Portal Forever"></p>

# Portal Forever

**English** | [Türkçe](README.tr.md)

A mage's shop for World of Warcraft. Portal Forever watches city chat for people who want a portal, water, food or a lockbox opened. It invites them at once, whispers them and
fills the trade window, and keeps track of every tip. One button (or one key) always does the next thing: open the right portal, conjure, open the
trade or use a scroll.

**[Open the interactive guide](https://aktalaybilisim.github.io/PortalForever/)**: try a whole sale step by step, then see the flow,
the invite rules, every click and every command on one page.

**Works with all three games:**

| Game | Client | Download |
|---|---|---|
| **WoW Forever** | 1.60 (interface 16001) | `PortalForever-<version>.zip` |
| **WoW Classic Era** | 1.15 (interface 11509) | `PortalForever-<version>.zip` |
| **Retail WoW** (Midnight) | 12.x (interface 120107) | `PortalForever-<version>.zip`, see [Retail](#retail-midnight) |

Version 0.5.17. Everything runs inside the game. There is no desktop program and nothing goes to the internet.

---

## Contents

1. [Features](#features)
2. [Installation](#installation)
3. [Quick start](#quick-start)
4. [The whole sales process, step by step](#the-whole-sales-process-step-by-step)
5. [Services](#services)
6. [The bar](#the-bar)
7. [The main window](#the-main-window)
8. [Advertising](#advertising)
9. [Commands](#commands)
10. [Settings](#settings)
11. [Message templates](#message-templates)
12. [What the game does not allow](#what-the-game-does-not-allow)
13. [Troubleshooting](#troubleshooting)
14. [Retail (Midnight)](#retail-midnight)
15. [For developers](#for-developers)

---

## Features

- **Spots requests** in Trade, General, Services / LookingForGroup / World, Say / Yell, whispers and group chat:
  "WTB port to Org", "LF mage water", "need a portal to UC?", "stuck no hs", "LF lockpick"…
  It ignores adverts, group searches and warlock summons. It ignores cities you cannot open, such as an Alliance
  city when you are a Horde mage.
- **Instant invite**: a request is invited as soon as it is seen, and one whisper tells the player the city, the
  price and where you stand. If they did not say a city, it asks where they want to go. One setting changes
  that: ask in a whisper first whether the player is in your city, look them up with /who first, or send every invite with
  your key. A whisper that only asks the price ("50s?", "how much?") gets the price message.
- **One-key button**: the portal for the players in your group, conjuring when stock is low, opening the trade, or
  using a scroll. You bind it to a key, for example Space.
- **Portal, water and food buttons.** The portal to the city you are standing in is disabled, so you cannot open it
  by mistake. The buttons never cast the self teleport.
- **Trade filling**: water and food stacks go into the trade window by themselves.
- **A mark over your head**: when a group forms while the service is on, the first press of the one-key button puts
  a raid target icon (a star by default) over your head, so customers find you in the crowd.
- **Map pin**: the invite whisper ends with a map pin to where you stand
  ("I'm here: [Map Pin Location] - look for the star over my head!"). A click on it puts the pin on their map.
- **Options page**: Portal Forever is listed under Esc > Options > AddOns, with buttons into its own window.
- **Tip tracking**: today, this session, all time, the last 14 days and the last tips with names.
- **Gift for big tips**: a player who puts at least 50 silver in the trade gets a stack of water and a stack of food
  added to the same trade.
- **Water only for mana users**: warriors and rogues get food in place of water.
- **Stuck players**: with *Scroll of Liminal Passage* you go to a player who has no hearthstone and open the portal
  next to them.
- **Travel to a far zone** (WoW Forever): pick a zone, ask a player resting there for a short invite, and the one-key
  button takes you to them with *Scroll of Liminal Passage*. See [Travel](#travel-to-a-far-zone-wow-forever).
- **Lockboxes**: with *Scroll of Khadgar's Unlocking* you open lockboxes up to level 125 through the trade window.
- **Adverts** with clickable portal links, a real countdown and a reminder. The city you stand in is left out of
  the list.
- **Open-portal advert**: while your portal stands, the horn (or a click on the countdown) calls more customers:
  "Portal to Undercity is open for 42 more sec! Want in?" (left click: the advert channel, right click: yell). Who
  comes joins the open portal, no second one is cast.
- **On-screen alert** in big letters for every new request, and when a player names their city later.
- **Portal chat window**: your customers' whispers (theirs and yours), group chat and the addon's own lines go to a
  "Portal" window of the addon's own, so General stays clean. Other whispers stay where they were. It opens
  right above the bar, as wide as the bar, when the service goes on and closes when it goes off. Drag it anywhere; near
  the bar it snaps on, above it or under the buttons, and moves with it. Size it by its corner (by its top edge above the bar),
  scroll with the wheel, click a name to whisper, **A-** / **A+** for the text size, **Copy** to copy the chat as plain text (Ctrl+C); right-click it for **Clear the chat**. The chat bubble on the bar switches the Portal chat on and off (grey: off, whispers stay in the game's chat). (Version 0.5.8 could also put it in the game's chat as a tab;
  that tab kept the game's "new whisper tab" from opening, so it is gone and the window is used.) Off in Settings or with `/pf chat`. With Chattynator, which shows
  the chat in windows of its own, the Portal window is not opened: these lines stay in Chattynator's windows.
- **Housekeeping**: served players are removed from the group with your next key press 10 seconds after they went through the portal (45 seconds after a trade), and quiet whisper tabs are closed. In a customer's own group, where you are not the leader, you leave by yourself 5 seconds after they tipped and went through, once nobody else in it waits for you; without a tip, your one key leaves it.
- **Customers in a group**: an invite cannot reach a player who is in a group already, so the addon asks to join theirs (WoW Forever and retail) and whispers them that it did. Their leader decides; an invite that comes back is yours to accept. A group or raid led by another mage is left at once, and nobody there is whispered. While the service is on, group invites of other mages are declined too, except of friends, your guild, customers and who you just wrote to (Settings tab, "Stay out of other mages' groups").
- **English and Turkish interface**: a new install is in English. Switch on the Settings tab or with `/pf lang tr`;
  a popup offers to reload the interface. In Turkish, the letters the game fonts lack (ş ğ ı) are written as s g i; `/pf harf` switches them
  back on.

## Installation

1. Copy the `PortalForever` folder (the one with `PortalForever.toc` in it) to
   `World of Warcraft\_forever_\Interface\AddOns\` (WoW Forever), `_classic_era_\Interface\AddOns\` (Classic Era)
   or `_retail_\Interface\AddOns\` (retail). It is the same folder for all three; each game loads its own build.
2. Start the game, or restart it if it was running. The game only finds new files, the logo among them, when it
   starts, so `/reload` is not enough after a fresh install.
3. On the character screen, under AddOns, make sure **Portal Forever** is ticked.

## Quick start

1. Go to a capital city (Orgrimmar, Undercity, Thunder Bluff, Stormwind, Ironforge or Darnassus).
2. Type `/pf` to open the window, then press **Service: OFF** on the Sales tab to turn the service on. The bar
   appears.
3. Bind a key to the one-key button: Esc > Key Bindings > Portal Forever > *Next action*.
4. Press the horn on the bar to post your advert in Trade.
5. Whenever the bar says **Ready**, press your key.

---

## The whole sales process, step by step

```
chat line ──> detection ──> queue ──> invite + whisper ──> player joins
                                                              │
     ┌────────────────────────────────────────────────────────┘
     v
 next action (one key) ──> portal / conjure / trade / scroll ──> tip counted ──> thank-you ──> removed from group
```

### 1. A request appears in chat

The addon reads Trade, General, the service channels, Say / Yell, whispers and party / raid chat. **Channels...**
(Settings or Advert tab) lists Say, Yell and every channel you are in, each with a **Listen** and an **Advert** box,
so you pick what is read and where the advert goes; whispers have their own box on the Settings tab. By default
public channels are read only while you are in a capital; whispers are read everywhere.

While you are **AFK** (the game's flag: `/afk`, or five minutes without touching anything) the service pauses: new
requests are not taken and nobody is invited, so no one waits in your group for a portal that will not come. Chat
says "AFK" when it starts, and the service goes on as soon as you move again.

Each line goes through the parser (`Parser.lua`):

- **Rejected**: adverts and group searches (WTS, selling, LFM, tank, healer, guild, recruiting, summon, warlock…),
  and public lines longer than 140 characters.
- **City**: matched by names and nicknames ("org", "ogri", "uc", "tb", "darn", "sw", "if"…). "if" counts only next
  to a portal word, so "what if" is not Ironforge.
- **What they want**: portal, water, food (with an amount: "2 stacks", "40 water"), lockbox, or "come to me / stuck /
  no hs" for a stuck player.
- In a **whisper** the rules are looser: "inv", "sw pls" or "40 water" are enough.

- **From one city to another**: "WTB UC > OG" (also "->", "-", "to", "2") is a portal to Orgrimmar for a player in
  Undercity. "UC > OG" alone may be a mage's advert: it goes on the list with the Invite button only.
- **Your own words**: Settings > **My own words...** adds words in any alphabet for a portal, water, food, asking, an
  invite, "no", sellers' words to skip, and the names of the cities, with ready lists for Russian, Turkish, German, French
  and Spanish. Pick a list or a city on the left; its words are on the right, each on its own: Enter adds what you type,
  a click on a word changes it, its X takes it out. A request known only by them goes on the list; its invite is always
  on your key.

You can try any line with `/pf test <message>`, and your own words at the bottom of their window.

### 2. The player joins the queue

A new row appears on the Sales tab with the name, what they asked for and where it came from. You also get:

- a sound;
- a line in chat with a clickable name;
- a big line in the middle of the screen, for example **"Ali: Portal Undercity"**. If no city was named it says
  "Ali: wants a portal, asking the city".

The same player asking again in public within 2 minutes is ignored. The queue holds at most 25 players.

### 3. Invite and whisper

The request is invited at once: other mages read Trade too. These are not invited by themselves; their row stays, with its
**Invite** button:

- who declined, wrote "stop" or "bot?", or has you on ignore;
- who says they are in another city ("im in org", "from uc", "UC > OG" while you are in Thunder Bluff);
- who has had 2 invites in the last 30 minutes.

One choice on the **Settings** tab changes this:

| Choice | What it does |
|---|---|
| **Invite at once (no key needed)** (default) | The invite goes out as soon as the request is seen. The quick mage gets the customer. |
| **Ask first in a whisper: are you here?** | One whisper before the invite (`askPlace`): "I'm in Orgrimmar ... Are you in Orgrimmar too?" A yes is invited by itself, a no or another city is not. Without an answer in 15 seconds the invite is on your key. Another mage may be quicker. |
| **Look them up with /who first (needs your key)** | Your key searches the player first ("Look up the city: Ali"), one press for each customer: the game allows a search only from your click or key press, and one in 5 seconds. In your city: invited by itself. Somewhere else: not. Not found: the invite is on your key. |
| **I send every invite with my key** | The next invite is on the one-key button, "Invite: Ali (a portal to Undercity)", after the work for the customers in your group. One older than 5 minutes is no longer offered. Who whispers you "inv" is still invited by itself. |

Who says they are in your city, or asks in /say or /yell next to you, is not asked or looked up. With "Convert to raid when
the group is full" ticked, your press on an invite also turns the full group into a raid.

A customer who joins while in another city is offered no portal until they come. With the two "first" choices your next
press removes them after 30 seconds there; with the other two after 2 minutes.

With the invite goes one whisper. It holds the city, your price and a map pin (the `mapPin` text) to where you stand:

| Situation | Whisper |
|---|---|
| City known | `invite`: "Hi Ali! Inviting you for a portal to Undercity. I'm in Orgrimmar. Free, tips welcome :) I'm here: [Map Pin Location] - look for the star over my head!" |
| No city | `whereTo`: "Hi Ali! Inviting you, I'm in Undercity. Where do you want to go? (Org / TB) Free, tips welcome :)", with the pin |
| Stuck player | `remoteInvite`: asks them to wait in an inn and gives the price |
| Lockbox only | `lockbox`: put the box in the bottom trade slot |
| Group full | `full`; a player you pressed for waits and is invited when a place frees up |

The game takes 255 bytes a line. When the whisper is longer, the mark's text goes first, then the price is shortened to
its first words, then the pin is left out and whispered once they join. Texts you wrote yourself are sent as they are.

**Who declines.** On the first decline a small box next to the bar asks "Ali declined the invite. Invite again?" It
closes after 20 seconds or when a fight starts, and comes once per player. **Invite** sends one more. **No**, no answer
or a second decline: they are not invited by themselves, nor offered on the key, for **5 minutes**. Settings has the time
(**Wait after a decline**, 1 to 60 minutes) and the question (**Ask me on the first decline**).

Their row stays in the queue and the **Invite** button is yours:

- **Declined, 4 min**: they declined, and this much of the wait is left. Who wrote "stop", "nvm", "dont invite me" or
  "bot?", or has you on ignore, is not asked about and waits 30 minutes, whatever the setting says.
- **In Orgrimmar** (another city than yours): they said so ("im in org", "from uc"). **Elsewhere?**: they may be, the line
  does not say it clearly. A stuck player you go to with the scroll is invited as before.
- **Not sure**: the line has "invite" in it but may not ask for one ("what was that invite").
- **Invited twice, 12 min**: the limit below is reached.

The wait for another city is 30 minutes. All of them outlive a `/reload`. Apart from the limit they end sooner when the
player whispers you "inv", joins your group, or (for the city) says they are in yours. "inv" in Trade, `/say` or `/yell`
does not end a decline, and a whispered one does so once: who declines again waits for your click.

**The limit.** One player gets at most 2 invites and 4 whispers in 30 minutes by itself, whatever the settings above
say: also who never answers, is in another group, or joins and leaves. Your own press on **Invite** always goes through.
A tip starts the count anew.

**Service off** drops the whispers that still wait and the requests that are not in your group yet. Nobody is invited for
an old request when you switch it on again.

An invite that is not answered within 90 seconds is dropped. If a player who is already in your group asks for a
portal without a city, the city is asked in a whisper too.

When the player names the city later, in a whisper or in party chat, the row is updated and the screen shows
**"Ali >> Orgrimmar"**.

### 4. The player joins the group

The row turns green (**In group**). Then:

- if you have no raid target icon yet, your next press of the one-key button puts it over your head along with
  whatever that press does (the bar says "Portal: Orgrimmar (Ali) + mark (Star)"), so the player can find you among
  the other players (**Mark myself** on the Settings tab, where you also pick the icon). The game lets an addon set
  an icon only from a click, so the mark rides along with your next click instead of a press of its own. Only when
  there is nothing else to press does the bar say "Mark yourself: Star". It happens once per group;
- if the map pin did not fit into the invite whisper and they are not next to you, they get it now (`mapPin`);
- with **Ask for the tip before the portal** on, the invite whisper says so next to the price. When your own text has no
  `{price}` in it, they get the `tipFirst` whisper;
- once they stand next to you, the one-key button offers the trade ("Open trade: Ali" for water, food or a box,
  "Trade for the tip: Ali" for a portal). Until then the bar says "Waiting for them to come for the trade". The game
  lets an addon open a trade only from your click, so it never opens by itself.

### 5. The one-key button does the next thing

`Core.nextAction()` picks the first step that applies, in this order:

| # | Step | The bar says |
|---|---|---|
| - | Your own journey ([Travel](#travel-to-a-far-zone-wow-forever), with the service on or off): use the scroll on the player who invited you, accept the teleport, leave their group | "Go to: Ali (Feralas) [scroll 3]", "Accept the teleport", "Leave the group: Ali" |
| 0 | A lockbox is in the open trade window | "Open the box: click, then click the box in the trade" |
| 1 | A portal for players in the group (not the city you are in, and only once the tip is in if you asked for it first) | "Portal: Orgrimmar (Ali, Veli)" |
| 1b | A stuck player far away: use Scroll of Liminal Passage on them | "Go to: Ali (Tanaris) [scroll 3]" |
| 2 | Not enough water or food for the players waiting: conjure | "Conjure water (20 / 40)" |
| 3 | A water, food or lockbox customer is in the group: open the trade | "Open trade: Ali" |
| 3b | A portal customer has not tipped: open the trade for the tip (after the portal, or before it if you ask for the tip first). Offered once per player. | "Trade for the tip: Ali" |
| 3c | A request waits and your group has room: invite the player | "Invite: Veli (a portal to Orgrimmar)" |
| 3d | A customer in the group uses mana and has no Arcane Intellect: cast it on them (in a rank that lands on their level; not while your mana is below 20%, which you can change; off with **Arcane Intellect** on the Portals tab) | "Arcane Intellect: Ali" |
| 4 | Keep the stock you set ready | "Left water (20), right food (0)": the key or a left click makes water, a right click on the icon or the key food. "Water full (100), make food (0)" once the water you keep ready is there |
| 5 | Waiting: on a tip, a city, a player who wants the city you are in, or a missing scroll | "Waiting for the tip: Ali" |

Click the big icon, click the key cap on the bar, or press your key. All three do the same.

### 6. The portal is cast

When your portal spell goes off:

- every player in the group who wanted that city is marked **Portal open**;
- a countdown under that portal's icon on the bar shows how long it stays open ("45s"), red with tenths in the last
  ten seconds; a click on it calls customers. Next to the small bar it is a small portal icon with the seconds beside
  it;
- if **Write in group chat when the portal is up** is on, one line goes to the group;
- the portal is counted in today's numbers;
- the one-key button then offers "Trade for the tip" to each of them who has not tipped (with **Trade portal
  customers for the tip** on). Their removal from the group waits while the trade window is open.

### 7. Trade and tip

When a trade opens with a player in the queue:

- their water and food stacks are put in (one every 0.3 seconds);
- if they put **50 silver or more** in, the gift (1 water + 1 food stack) is added for anything they are not
  already getting;
- when the trade completes, the tip is the gold you gained during the trade.

The tip is added to today's total and to the tip list. The player gets the `thanks` whisper ("Thank you for the 1g
tip, Ali!").

### 8. Done

A customer the game shows in the portal's city is due to leave the group 10 seconds later; anyone else who wants
nothing more, after 45 seconds (with **Remove a served customer** on). The game lets an addon remove a player only from a click, so it happens with your next press of the
one-key button: the bar adds "+ remove: Ali" to whatever that press does, or says "Remove from group: Ali" when
there is nothing else to press. A press that opens a trade with that same player never removes them. Most players
leave by themselves before that. The row leaves the queue when they leave the group.

**Blacklist.** When a player who did not tip is seen in the portal's city, or got a portal, water, food or a lockbox
opened and leaves the group, chat
says "Ali left without a tip" and a popup asks **Blacklist** or **No**. Nobody is blacklisted without your yes. With
**Whisper to who leaves without a tip** ticked in Settings (off by default) they also get the **Left without a tip**
whisper once, a polite line that a small tip next time would be kind. It goes only to who got something for certain:
water, food or a box in a trade, or a portal they were seen going through, and never with the service off. A
blacklisted player's requests in public chat are passed over.
When they whisper a request or ask the price, they get the **To a blacklisted player who whispers** message once
every 10 minutes: "Sorry Ali, you left without a tip last time, so no service. A tip in a trade clears it." A tip
from them in a trade, in your group or not, takes them off the list. Turn the question off with **Ask about who leaves without a tip** on
the Settings tab; `/pf black <name>` blacklists by hand, `/pf black` (or **Blacklist** on the Sales tab) shows the list, `/pf unblack <name>` forgives
someone.

---

## Services

### Portals
The portals your mage knows to the six capitals. The portal to the city you stand in is never offered: its button
is greyed out and the one-key button skips it. The window shows how many Runes of Portals you carry.

**Runes running out.** Every portal uses one Rune of Portals.
- At 2 runes and again at 1, chat and the middle of the screen say "Rune of Portals: 2 left", with a sound.
  The rune counts on the portal buttons under the bar turn red.
- At 0, portal requests are no longer taken (water, food and lockbox requests still are). The one-key button says
  "Rune of Portals ran out! Cannot open a portal: Ali" for players already in the group. The advert is not sent,
  since it sells portals: a click on the horn prints "Out of Rune of Portals: advert not sent" in red. The portal
  buttons show 0, and the one-key button keeps conjuring water and food.
- Turning the service on with 2 runes or fewer warns you too. Buy runes, or turn **Portal** off on the Settings tab
  to sell only water and food.
- **Reagent Economy (WoW Forever Legacy talent).** With this talent the portals need no rune. At 0 runes the addon
  checks whether the portal spell can still be cast; if it can, it says "No Rune of Portals, but the portals need
  none (Reagent Economy): portal sales go on." in green, and portal requests, the advert and the one-key button work
  as usual. The window shows "Rune of Portals: 0 (not needed)" and the portal buttons show no count. The talent is
  known to stop working after a death until you relog: when the spell needs a rune again, you get a red warning
  ("The portals need runes again!") and portal requests stop until you relog or buy runes. While you still carry
  runes the addon cannot tell whether you have the talent, so the warnings at 2 and 1 still come.

<p align="center"><img src="media/shot_rune_warning.png" alt="The rune warning in the middle of the screen: Rune of Portals: 2 left"></p>
<p align="center"><img src="media/shot_runes_out.png" alt="Out of runes: 0 on the portal buttons, the advert not sent, the one-key button conjures water"></p>

### Water and food
The default is 2 stacks of water and 1 stack of food per customer; a customer who asks for an amount gets that. The
addon conjures with the highest rank you know. It keeps a stock ready (2 stacks of water and 1 of food by default)
and fills the trade window by itself.

### Gift for big tips
On the Portals tab: `[x] At least [0]g [50]s [0]c tip gets [1] stack of water + [1] stack of food as a gift`.
The amount has a box each for gold, silver and copper: for 1 gold write 1 in the gold box, not 100 silver.
The gift goes into the same trade window, so you only press Accept. A player who already gets water receives only
the food, and the other way round.

### Stuck players (Scroll of Liminal Passage)
*"Teleport to a party member. Both you and the target must be resting at an inn or city."*

1. The player writes something like "stuck in Tanaris, hs on cd, any mage port to sw?" or whispers "come".
2. They are invited and asked to wait inside an inn.
3. The Status column shows where they are ("Away: Tanaris").
4. The one-key button uses the scroll on them. If you are not resting yourself, the bar tells you to go into an inn
   first.
5. When you arrive, the row says **Next to you** and they get the `remoteHere` whisper asking for the tip.
6. Once the tip is in (or straight away, if **Ask for the tip on arrival** is off), the one-key button opens their
   portal.

These requests are ignored when the scroll is not in your bags. The game does not tell addons whether the other
player is resting, so if the scroll fails, that is the usual reason. The price shown is `{rprice}`, "1g+ tip" by
default.

### Travel to a far zone (WoW Forever)
The same scroll takes you anywhere a resting player lets you into their group. Open the Travel window with the scroll
icon on the bar (next to the Portal chat button), Ctrl + left click on the small bar's icon (also while the service is
off), **Travel to a zone...** on the Portals tab, Ctrl + left click on the minimap icon, or `/pf go`.

1. Click a zone (or type `/pf go feralas`). The addon searches the players in it and lists those in a town with an
   inn: the scroll reaches nobody else. A town where the scroll did not reach two players is left out from then on.
2. **Ask** whispers that player: "Hi Ali! Are you resting at Camp Mojache in Feralas? Could you invite me briefly so I
   can use Scroll of Liminal Passage to teleport to you? Thank you! :)" The text is under the list and can be changed.
3. Accept their invite. If they answer but do not invite you, their button becomes **Invite**.
4. Stand in an inn and press your one-key button: the scroll is used on them. Press again to accept the
   teleport.
5. When you arrive they get a thank-you, and the next press leaves their group.

It is kept fair to strangers: one click sends one whisper, at most 10 players are asked in an hour, and the same player
not again for an hour. Who answers "no" or "stop" leaves the list and is never asked again, nor is who wrote that to an
invite of yours or is on your ignore list or the game's. Nobody
is asked while you have no scroll or are in a group. The search shows 50 players at most, and the game wants a few
seconds between two searches. What we know about the scroll is in [docs/travel.md](docs/travel.md).

### Lockboxes (Scroll of Khadgar's Unlocking)
*"Magically open a lock of difficulty 125 or lower."*

1. "LF lockpick", "anyone can open my lockbox?" or a whisper with "box" is a lockbox request.
2. The one-key button opens the trade and the player is told to put the box in the bottom slot (*Will not be
   traded*).
3. When the box is in, the one-key button uses the scroll. Then click the box in the trade window yourself; the
   game does not let an addon make that click.
4. When the trade completes, the box counts as opened.

Lockbox requests, and the lockbox part of the advert, are left out when the scroll is not in your bags. The level
(125) is set on the Settings tab.

---

## The bar

```
╭──────────────────────────────────────────────────────────────╮
│ [icon]  Portal: Undercity (Ali)              34g 17s 77c  [X] │
│         ✓ Ready • press Space                  [  Space  ]    │
│                    Next advert 3:52                           │
│ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬───────────────────────────────────────  │
╰──────────────────────────────────────────────────────────────╯
 [Org] [UC] [TB] [Water] [Food] [Horn]
```

<p align="center"><img src="media/shot_bar.png" alt="The bar in the game with the portal, water and food buttons under it"></p>

The same bar on **WoW Classic Era**, on a level 1 mage: no portal or conjure spell is learned yet, so those buttons are grey.

<p align="center"><img src="media/shot_bar_classic.png" alt="The bar on WoW Classic Era, on a level 1 mage with every spell button grey"></p>

- **Big icon**: the next action. When there is nothing to do it shows the logo. A click does the action.
- **Title and status**: what comes next. A green ✓ means it is ready; a grey ⏳ means it is waiting
  ("2 players in the queue").
- **Top right**: what you earned today, and **X**, which stops the service: the bar shrinks to its icon. While the
  service is off, a left click on the icon conjures water and Shift + left click conjures food, for yourself; a right
  click on the icon (or a click on the minimap button) starts the service again and opens the bar. The bar stays on
  screen unless you switch it off in Settings ("Show the one-key bar").
- **-** (left of X): minimizes the bar to its big icon. A click on the icon brings the bar back; your bound key
  keeps doing the next action meanwhile. The choice is kept between logins.
- **Key cap**: shows the key you bound ("Space") or "Click", and does the action too.
- **Progress line**: the advert countdown. It is gold while counting down, blue right after an advert and red when
  it is time.
- **Buttons under the bar**: one per portal, then water, food and the horn.
  - The portal to your current city is greyed out.
  - The numbers in the corners are your runes, water and food.
  - The horn: left click sends the advert to the next chat ticked for adverts in **Channels...** (they take turns,
    one per click), right click yells it. With Shift held,
    it sends the stuck-player advert the same way. Its frame turns red when an advert is due.
- Drag the bar to move it. Right-click it to open the main window.
- Too big, or in the way? The **Bar** tab of the main window sets its **size** (small, medium or large), **locks** its
  position so a stray drag cannot move it, moves it back to the screen center, lines the buttons under the panel
  up **left, center or right**, and sets **how many buttons go in a row** (fewer makes the bar narrower). The
  same from chat: `/pf bar lock`, `/pf bar small`, `/pf bar center`, `/pf bar reset`.

## The main window

Open it with `/pf`, from the addon menu next to the minimap, with a key binding, or from Esc > Options > AddOns >
Portal Forever. That page has the logo, buttons that open a tab of this window (Settings, Sales, Portals, Advert,
Messages) and a button that turns the service on or off.

**Minimap icon.** The Portal Forever icon sits on the edge of the minimap:
- left click opens or closes this window, right click opens the Settings tab;
- **Shift + left click** hides the icon; **Minimap icon** on the Settings tab or `/pf minimap` brings it back;
- **Ctrl + left click** opens the Travel window (WoW Forever);
- drag it to move it round the minimap.

<p align="center"><img src="media/shot_minimap.png" alt="Portal Forever in the addon menu next to the minimap"></p>

The pictures show the English interface (the Turkish one has the same layout); player names are blurred.

**Sales**
<p align="center"><img src="media/shot_sales.png" width="640" alt="Sales tab: earnings, the next action, the queue and the last tips"></p>
<p align="center"><img src="media/shot_blacklist.png" width="640" alt="Sales tab with the Blacklist button pressed: the blacklisted players, each with a Remove button"></p>

**Portals**
<p align="center"><img src="media/shot_portals.png" width="640" alt="Portals tab: portal buttons, portal options, water and food, the big-tip gift"></p>

**Advert**
<p align="center"><img src="media/shot_advert.png" width="640" alt="Advert tab: advert text, price, channel, preview and the stuck-player advert"></p>

**History**
<p align="center"><img src="media/shot_history.png" width="640" alt="History tab: daily totals and the last tips"></p>

**Settings**
<p align="center"><img src="media/shot_settings.png" width="640" alt="Settings tab"></p>

**Messages**
<p align="center"><img src="media/shot_messages.png" width="640" alt="Messages tab: every whisper template"></p>

| Tab | What it has |
|---|---|
| **Sales** | Earnings band with the **Service** switch, the next action, the queue (player, request, status, tip, Invite / Trade / X buttons) and the last 5 tips; the **Blacklist (N)** button shows the blacklist there instead, each name with a **Remove** button. Right-click a row to whisper the player; Shift-click X to also remove them from the group. |
| **Portals** | Portal buttons with labels, runes, water, food and scroll counts, the portal options, water and food amounts, stock to keep, Arcane Intellect for customers with the mana it leaves you, and the big-tip gift. |
| **Advert** | Advert text with a live preview and character count, price, channel, reminder minutes, the send button, and the stuck-player advert with its price and options. |
| **History** | The last 14 days (customers, portals, water, food, earnings), the last 18 tips and a reset button. |
| **Settings** | Automatic actions, removal delay, what you sell, lockbox level, look, channels to listen to, the ignore list and the blacklist, on-screen alerts, the Portal chat window and whisper tabs, and the mark over your head with its eight icons to pick from. |
| **Messages** | Every whisper template, with the list of `{tokens}`. |
| **Bar** | The bar's size, position lock, move to center, the alignment of the buttons under the panel (left, center, right), buttons in a row, and the small (icon only) bar. |

---

## Advertising

The game sends public lines (Trade, General, Say) only on a real click or key press, so adverts are never sent on
their own. Instead the addon does the following:

- builds the text: `{dests}` becomes clickable portal links, or "portals to Orgrimmar / Thunder Bluff" when the
  links would not fit in 255 characters;
- says where the portal starts (the word `{from}`) when the advert goes to a chat channel, as Trade chat is read in every
  capital: "UC 2 [Portal: Orgrimmar]", "portals UC 2 Orgrimmar / Thunder Bluff", "Portal UC 2 Orgrimmar is open for 42 more
  sec!". A said or yelled advert is heard only around you and carries no direction. Take `{from}` out of the text if you
  never want it;
- leaves out the city you are standing in (in Undercity it offers only Orgrimmar and Thunder Bluff);
- adds "+ lockbox opening (up to 125)" when you sell lockboxes and carry the scroll;
- counts down to the next advert (5 minutes by default) and turns the horn red when it is due;
- waits 30 seconds between two adverts so the chat server does not drop you for spam.

There are two adverts:

| Advert | Default text | Send it with |
|---|---|---|
| Normal | `WTS {from}{dests}{conj}{lockbox}! {price}. /w me 'inv' :)` | horn left click (right click: yell), **Send to channel**, `/pf ad` |
| Stuck player | `Stuck somewhere without hearthstone? Wait in an inn, I come to you and open a portal to {dests}. {rprice}. /w me 'come' :)` | Shift + horn click (right: yell), **Send**, `/pf ad2` |

## Commands

`/pf` and `/portalforever` do the same.

| Command | What it does |
|---|---|
| `/pf` | Open or close the window |
| `/pf on` / `/pf off` | Turn the service on or off |
| `/pf ad` | Send the advert |
| `/pf ad2` | Send the stuck-player advert |
| `/pf go [zone]` | Open the Travel window; with a zone ("feralas") or an inn town ("gadgetzan"), search it too (WoW Forever) |
| `/pf bar` | Hide or show the bar |
| `/pf chat` | Switch the Portal chat on or off |
| `/pf confirm` | Switch the second-click check on your own portal on or off |
| `/pf bar lock` / `small` / `medium` / `large` / `left` / `center` / `right` / `reset` | Lock or unlock the bar, size it, line up its buttons, move it back to the screen center |
| `/pf minimap` | Hide or show the minimap icon (Shift + left click on the icon hides it too) |
| `/pf stats` | Earnings and portal count; `/pf stats reset` clears them |
| `/pf config` | Open the Settings tab |
| `/pf ignore <name>` / `/pf unignore <name>` | Ignore a player, or stop ignoring them |
| `/pf black [name]` / `/pf unblack <name>` | Show the blacklist or add a player; take a player off it |
| `/pf clear` | Empty the queue |
| `/pf harf` | Show ş ğ ı as they are, or as s g i |
| `/pf test <message>` | Show how a chat line would be understood |
| `/pf lang en`, `/pf lang tr` | Interface language (English or Turkish); a popup offers the reload it needs |
| `/pf log [n]`, `/pf log clear` | The last things the addon did (invites, removals, trades, whispers, map pin, chat tabs, key presses), with the time. Default 20 lines |

Key bindings (Esc > Key Bindings > Portal Forever): **Next action**, **Open / close the window**, and one
per city (**Portal: Orgrimmar** and so on). A city's key opens that portal for the group (never the self teleport). It does nothing
for a portal you have not learned, for the other faction's cities, or for the city you stand in. In a macro:
`/click PortalForeverActionButton LeftButton 1`, or `/click PortalForeverPortal_OG LeftButton 1` (SW, IF, DN, OG, UC, TB).

## Settings

All settings are saved per account in `PortalForeverDB`. The main defaults:

| Setting | Default | Where |
|---|---|---|
| How players are invited | at once | Settings |
| Auto whisper | on | Settings |
| "Portal open" advert / whisper to who joins the open portal | on / on | Advert / Portals |
| Ask me on the first decline | on | Settings |
| Wait after a decline | 5 min | Settings |
| Listen to public channels only in a capital | on | Settings |
| Remove a served customer after | 45 s | Settings / Portals |
| Same player again after | 120 s | (saved setting) |
| Water / food per customer | 2 / 1 stacks | Portals |
| Stock to keep: water / food | 2 / 1 stacks | Portals |
| Ask for the tip before the portal | off | Portals |
| Trade portal customers for the tip | on | Portals |
| Big-tip gift | on, 50 silver, 1 water + 1 food | Portals |
| Advert reminder | 5 min | Advert |
| Portal links in the advert | on | Advert |
| Stuck players / tip on arrival / price | on / on / "1g+ tip" | Advert |
| Lockboxes / level | on / 125 | Settings |
| Ask about who leaves without a tip (blacklist?) | on | Settings |
| Whisper to who leaves without a tip | off | Settings |
| On-screen alerts | on | Settings |
| Hide the bar, the window and the Portal chat in combat (your key still works; customers' whispers show in the game's chat meanwhile) | on | Settings |
| Mark myself (in a group, while the service is on) | on, star | Settings |
| Portal chat (customer chat out of General, while the service is on) | on | Settings |
| Portal chat as a tab in the game's chat instead of a window of its own | off | Settings |
| Also keep customer chat in General | off | Settings |
| Close quiet whisper tabs after | 45 s, while the service is on (never a Battle.net friend's) | Settings |
| Price `{price}` | "Free, tips welcome" | Advert |

## Message templates

Each ready whisper and advert has three to five versions, and the same one is never sent twice in a row. Hover its box to
see them. **Say it differently each time** on the Messages tab switches this off.

Every whisper can be changed on the Messages tab, and **Reset to default** restores them. A text of your own is sent as you
wrote it. For several versions put ` // ` between them: `Hi {name}! // Hello {name}!`. Each one may be 255 letters long. The
tokens are:

| Token | Becomes |
|---|---|
| `{name}` | the player's first name |
| `{dest}` | the city they asked for |
| `{city}` | where you stand: the capital's name, elsewhere the zone's |
| `{from}` | "UC 2 " in an advert that goes to a chat channel: the city you stand in. Empty in say and yell |
| `{dests}` | the cities you can open (without the one you are in; every one in stuck-player messages) |
| `{service}` | what they asked for, in English ("a portal to Undercity and water") |
| `{price}` | your price |
| `{rprice}` | the stuck-player price |
| `{conj}` | " + lvl 55 water & food": the level of what your highest Conjure Water / Food rank makes, only for what you sell; nothing when neither |
| `{lockbox}` | " + lockbox opening (up to 125)", or nothing |
| `{gold}` | the tip they gave |
| `{pin}` | a map pin link to where you stand |
| `{mark}` | " - look for the star over my head!" while **Mark myself** is on, nothing otherwise |
| `{place}` / `{zone}` | in `travelAsk` only: where that player is ("Camp Mojache in Feralas") / the zone alone |

Templates: `invite`, `askPlace`, `whereTo`, `full`, `tipFirst`, `priceAnswer`, `blacklisted`, `noTip`, `joinAsked`, `inGroup`, `trade`, `thanks`, `portalUp`, `remoteInvite`, `remoteHere`,
`lockbox`, `mapPin`, `ad`, `remoteAd`, `travelAsk`, `travelThanks`. `travelAsk` is changed in the Travel window; `travelThanks` has
no field in a window. An empty template is not sent: clear `mapPin` to stop the map pin whisper.

## What the game does not allow

These are rules of the game, not of the addon:

- **Spells and items need your click or key press.** The addon prepares the one-key button; you press it. This is
  also why the lockbox needs your click in the trade window.
- **Public chat needs your click.** Adverts go out only when you press the horn, a button or `/pf ad`. Whispers and
  group chat are sent by themselves (one every 0.6 s).
- **The buttons cannot change during combat.** After combat they catch up.
- **Other players' resting state is not visible**, so the addon cannot check that a stuck player is in an inn.
- **Fonts**: the game fonts have no ş ğ ı, so they are written as s g i (`/pf harf` to change).
- **New files are read at start-up.** After installing or updating with new files, restart the game.

## Troubleshooting

| Problem | What to do |
|---|---|
| The bar does not show | Check Settings > "Show the one-key bar", or type `/pf bar`. |
| Typing to a customer opens the input box under General, not under the Portal window | Set the game's Options > Social > Chat Style to "IM Style": the input box then opens under the window you clicked last. |
| A green square instead of the logo | Restart the game (new file). |
| A request was not spotted | Try it with `/pf test <message>`. Are you in a capital? Is that channel on in Settings? |
| "Channel not found" for the advert | Tick another chat for adverts in **Channels...**; Trade works only in cities. |
| The trade button does not show | The player must be in the group and close to you. Water, food or lockbox customers need enough stock, or the bar shows "Conjure water" first. A portal customer is offered the trade for the tip once (after the portal, or before it with tip-first); after that use the Trade button on their row. |
| Boxes instead of letters | Type `/pf harf` and `/reload`. |
| No mark over my head | The service must be on and you must be in a group; the mark goes on with your next press of the one-key button. In a raid only the leader or an assistant can set icons. |
| "PortalForever has been blocked from an action only available to the Blizzard UI" | Version 0.3.0 tried to set the mark by itself; this version does it with your key press. Click Ignore and `/reload`. |
| "Interface action failed because of an AddOn" | The chat then says which call the game stopped and the last log lines before it. Send a screenshot of those lines, or the `log` list from `WTF\Account\<account>\SavedVariables\PortalForever.lua` after a `/reload`. `/pf log 50` shows more. |
| The scroll did not work | You and the player must both be inside an inn with an innkeeper. A tent, a campfire or the sleeping bag does not count. No scroll is used up. |
| No scroll icon on the bar, or `/pf go` does nothing | The scroll exists in WoW Forever only. After an update restart the game: the feature came with new files. |

---

## Retail (Midnight)

Retail World of Warcraft has its own build of Portal Forever, in the same download: the game loads it by itself
from the `PortalForever/Retail` folder. The name, the window, the bar,
the commands (`/pf`) and the settings are the same. What is different, because the game is different:

- **Every retail portal**: Silvermoon City, Dornogal, Valdrakken, Oribos, both Dalarans, Boralus / Dazar'alor,
  Shattrath, Stormshield / Warspear, the Vale of Eternal Blossoms, Tol Barad, Theramore / Stonard and the old
  capitals. Only the portals your mage knows get a button (most are learned from a portal trainer), in rows under
  the bar, the busiest cities first. A mage who knows none yet sees them all, grey.
- **Mana Buns** in place of water and food: retail has one Conjure Refreshment spell. "water", "food", "table" and
  "mana buns" requests all become a Mana Bun request. The big-tip gift is a stack of Mana Buns for 20 gold or more.
- **No Rune of Portals, no lockboxes, no stuck-player service**: retail portals need no reagent, and the scrolls
  are WoW Forever items.
- **The advert goes to Trade (Services)**, the city channel for service adverts.
- **Midnight chat rules**: during a boss encounter, Mythic+ or PvP the game hides chat from addons, so requests are
  not seen then.
- `/pf spells` shows what the game says about each portal being known, for a button that stays grey.

<p align="center"><img src="media/retail_bar.png" alt="The bar in retail: the next action, the portal and Mana Bun buttons and the advert horn"></p>

## For developers

### Files

```
PortalForever/              the addon for all three games (this folder goes into Interface\AddOns)
  PortalForever.toc         interface 16001 and 11509, saved variable PortalForeverDB
  Bindings.xml              key bindings
  Data.lua                  cities, spell and item IDs, defaults, text helpers (ns.T)
  Parser.lua                chat line -> request (no game calls; tested outside the game)
  Core.lua                  queue, invites, whispers, trade, tips, adverts, next action, events, slash commands
  Travel.lua                travel to a far zone: search, whisper, scroll steps (WoW Forever)
  UI.lua                    the bar and the main window
  TravelUI.lua              the Travel window (WoW Forever)
  Media/Logo.tga            128x128 logo (window, addon list, idle bar)
  PortalForever_Standard.toc, Bindings_Standard.xml, Retail/
                            the retail build (interface 120107; Mana Buns, retail portals), read by retail only
retail/test/                tests of the retail build (npm install; npm test)
media/                      large logo for project pages, icon preview
docs/index.html, docs/tr/, docs/guide/
                            the interactive guide on GitHub Pages (English, Turkish; texts in the pages, code in guide/)
tools/
  make_logo.py              draws the logo and the game icon (Python, Pillow, numpy)
  blur_names.ps1            cuts a game screenshot and blurs player names, for these pages
  test/                     syntax check, parser cases, fake-game run
```

### How the parts work together

- **Events** (`Core.lua`): chat lines go to `Parser.parse`, then to `Core.handleRequest`. Roster changes go to
  `Core.onRoster`. Spells cast go to `onSpell`. Trade events go to `onTradeShow`, `snapshotTrade` and
  `finishTrade`. A 1-second ticker drops stale invites, removes served players and closes quiet whisper tabs.
- **After every change** `Core.changed()` calls `UI.refresh()`. That asks `Core.nextAction()` for the next step and
  writes it into the secure buttons' attributes (`type` = spell, item or macro, `spell`, `item`, `unit`,
  `macrotext` for the `/tm` mark). A trade or a mark happens only from such a click, never from an event or a timer. Attributes are
  never changed in combat.
- **Text**: every string shown passes through `ns.T`, which writes ş ğ ı as s g i unless `realLetters` is on.
- **Files** are UTF-8 without a BOM; the game's Lua 5.1 reads them as bytes.

### Tests

```powershell
cd tools\test
npm install
npm test
```

- `check.js` checks the syntax of every Lua file (Lua 5.1 grammar). It then runs `parser_test.lua`: 39 chat lines
  with the request each must give, plus the letter conversion.
- `sim.js` loads the addon into a fake game and walks a water customer, a portal customer and an
  "inv" whisper through to the next action and the bar text, and a whole journey from the search to leaving the group.
- `npm run globals` lists the global names each file uses, which helps spot a missing `local`.

### The logo

The logo belongs to the same family as the TranslateForever logo and is drawn the same way, all in code
(`tools/make_logo.py`, after TranslateForever's `docs/logo/make_logo.py`). It has the same background, the same
glowing medallion (gold and blue ring with gold diamond studs, deep blue disc) and the same title. In the medallion
stands a gold-framed arched doorway with a gold keystone and a golden step, a violet and blue portal swirling in it.

```powershell
python tools\make_logo.py
```

It writes `media/PortalForever_logo.png` (800 px), `media/PortalForever_logo-400.png`, the game icon
`PortalForever/Media/Logo.tga` (128 px, the medallion alone) and `media/icon_preview.png`. The PORTAL / FOREVER title
uses *Felix Titling* (`FELIXTI.TTF`, ships with Windows and Office), thickened, with a gold gradient, dark outline,
shadow and a thin shine on top. After a new `Logo.tga`, restart the game: it reads new files only when it starts.

### Screenshots

The pictures in `media/` are cut from the game's own screenshots (`_forever_\Screenshots`) with the player names
blurred:

```powershell
powershell -File tools\blur_names.ps1 WoWScrnShot.jpg media\shot_sales.png "410,125,880,612" "100,490,160,108"
```

The third argument is the part of the screenshot to keep (x, y, width, height); the fourth is one or more boxes to
blur in the cut picture, separated by `;`.
