# Portal Forever

**Sell portals, water and food as a mage, with one key.**

Portal Forever watches city chat and whispers for players who want a portal, conjured water or food, or a
lockbox opened. It invites them, whispers them, fills the trade window, counts their tips and tells you what to
press next. Every spell and every trade is still your own key press, as the game requires.

## What it does

- **Spots requests** in Trade, General, the service channels, Say / Yell, whispers and group chat ("wtb port to
  org", "LF mage water", "inv sw pls", "40 water"). Adverts and group searches are skipped.
- **Invites and whispers** the player, asks for the city when they did not say it, and tells them when the group is
  full.
- **One key does the next thing**: open the portal for the players in the group, conjure what they need, open the
  trade, put the water and food stacks into it, open a lockbox, go to a stuck player with a Scroll of Liminal
  Passage. Bind it in Esc > Key Bindings > Portal Forever, or use `/click PortalForeverActionButton`. Each city's
  portal can have its own key too.
- **Tips**: counted from the trade, thanked by whisper, kept per day. A big tip can get water and food as a gift in
  the same trade.
- **Finding you**: a raid target icon over your head and a map pin whispered to customers who are not next to you.
- **Housekeeping**: served players are removed from the group with your next key press, quiet whisper tabs are
  closed, the service pauses while you are AFK, and you are warned when your Runes of Portals run low.
- **Adverts**: a ready advert with clickable portal links, a reminder when it is time for the next one, and a
  second advert for stuck players.

## What it does not do

The game lets an addon cast a spell, open a trade, set an icon or remove a group member only from your click or key
press. Portal Forever never does those by itself, and it never sends public chat without your click.

## Getting started

1. Install, log in on your mage, and type `/pf on` (or click **Service** on the Sales tab).
2. Bind a key to **Next action** in Esc > Key Bindings > Portal Forever.
3. Stand in a capital, click the horn under the bar to advertise, and press your key when the bar says so.

`/pf` opens the window, `/pf help` lists the commands. The interface is in English and Turkish (`/pf lang en`,
`/pf lang tr`). All whispers to players are templates you can edit on the Messages tab.

## Feedback

Bugs and ideas: https://github.com/aktalaybilisim/PortalForever/issues. If the game shows "Interface action
failed because of an AddOn", chat names the blocked call and the last actions before it; `/pf log` shows more.
