# Portal Forever

**Sell portals, water and food as a mage, with one key.** For WoW Forever, WoW Classic Era and retail WoW (Midnight).

One download works in all three games. In retail it sells every retail portal and Mana Buns (retail has no separate water and food) and adverts in Trade (Services).

Portal Forever watches city chat and whispers for players who want a portal, conjured water or food, or a
lockbox opened. It invites them, whispers them, fills the trade window, counts their tips and tells you what to
press next. Every spell and every trade is still your own key press, as the game requires.

## What it does

- **Spots requests** in Trade, General, the service channels, Say / Yell, whispers and group chat ("wtb port to
  org", "LF mage water", "inv sw pls", "40 water"). Adverts and group searches are skipped.
- **Invites and whispers** the player, asks for the city when they did not say it, answers price questions ("50s?"), and tells them when the group is
  full.
- **One key does the next thing**: open the portal for the players in the group, conjure what they need, open the
  trade, put the water and food stacks into it, open a lockbox, go to a stuck player with a Scroll of Liminal
  Passage. Bind it in Esc > Key Bindings > Portal Forever, or use `/click PortalForeverActionButton`. Each city's
  portal can have its own key too.
- **Tips**: counted from the trade, thanked by whisper, kept per day. A big tip can get water and food as a gift in
  the same trade.
- **Finding you**: a raid target icon over your head and a map pin whispered to customers who are not next to you.
- **Blacklist**: when a player takes a portal, water or food and leaves without a tip, you are told and asked
  whether to blacklist them. A blacklisted player who whispers again is told why; a tip in a trade clears it.
- **Housekeeping**: served players are removed from the group with your next key press, quiet whisper tabs are
  closed, the service pauses while you are AFK, and you are warned when your Runes of Portals run low (at 2 and at 1, in the middle of the screen with a sound). Out of runes, portal requests and the advert stop
  while water and food go on. With the Legacy talent Reagent Economy the portals need no rune: the addon sees that the spell can still be cast and keeps selling portals. The bar and the window hide in combat.
- **Adverts**: a ready advert with clickable portal links and your water and food level ("+ lvl 55 water & food"), a reminder when it is time for the next one, and a
  second advert for stuck players.

## What it does not do

The game lets an addon cast a spell, open a trade, set an icon or remove a group member only from your click or key
press. Portal Forever never does those by itself, and it never sends public chat without your click.

## Getting started

1. Install, log in on your mage, and type `/pf on` (or click **Service** on the Sales tab).
2. Bind a key to **Next action** in Esc > Key Bindings > Portal Forever.
3. Stand in a capital, click the horn under the bar to advertise, and press your key when the bar says so.

`/pf` or the minimap icon opens the window, `/pf help` lists the commands. The interface is in English and Turkish (`/pf lang en`,
`/pf lang tr`). All whispers to players are templates you can edit on the Messages tab.

## Feedback

Bugs and ideas: https://github.com/aktalaybilisim/PortalForever/issues. If the game shows "Interface action
failed because of an AddOn", chat names the blocked call and the last actions before it; `/pf log` shows more.

---

## Türkçe

**Büyücüyle portal, su ve yemek satışı, tek tuşla.** WoW Forever, WoW Classic Era ve retail WoW (Midnight) için.

Tek indirme üç oyunda da çalışır. Retail'de bütün retail portallarını ve Mana Bun satar (retail'de ayrı su ve yemek yok), reklamı Trade (Services) kanalına yapar.

Portal Forever şehir sohbetini ve fısıltıları izler; portal, su, yemek isteyen ya da kilitli kutusunu açtırmak
isteyen oyuncuları yakalar. Onları davet eder, fısıldar, takas penceresini doldurur, bahşişlerini sayar ve sıradaki
tuşu söyler. Oyunun kuralı gereği her büyü ve her takas yine sizin tuşunuzla olur.

### Neler yapar

- **İstekleri yakalar**: Trade, General, hizmet kanalları, Say / Yell, fısıltı ve grup sohbetinde ("wtb port to
  org", "LF mage water", "inv sw pls", "40 water"). Reklamlar ve grup aramaları atlanır.
- **Davet eder ve fısıldar**: şehir söylenmediyse sorar, fiyat sorana ("50s?") cevap yazar, grup dolunca haber verir.
- **Tek tuş sıradaki işi yapar**: gruptakilere portal açar, gerekeni üretir, takası açar, su ve yemek yığınlarını
  koyar, kilitli kutu açar, takılan oyuncuya Scroll of Liminal Passage ile gider. Esc > Key Bindings > Portal
  Forever altından **Sıradaki işlem**'e tuş atayın ya da `/click PortalForeverActionButton` kullanın. Her şehrin
  portalına ayrı tuş da atanabilir.
- **Bahşiş**: takastan sayılır, fısıltıyla teşekkür edilir, gün gün tutulur. Büyük bahşişe aynı takasta hediye su
  ve yemek verilebilir.
- **Sizi bulmaları için**: başınızın üstünde raid işareti, yanınızda olmayan müşterilere fısıltıyla harita iğnesi.
- **Kara liste**: portal, su ya da yemek alıp tip vermeden giden olunca size söylenir ve kara listeye alınsın mı
  diye sorulur. Kara listedeki tekrar fısıldayınca nedeni söylenir; trade'de tip verirse listeden çıkar.
- **Düzen**: hizmeti biten oyuncu sonraki tuşunuzla gruptan çıkarılır, sessiz fısıltı sekmeleri kapanır, AFK iken
  hizmet durur, Rune of Portals azalınca (2 ve 1 kaldığında) ekranın ortasında sesli uyarı çıkar. Rune bitince portal
  istekleri ve reklam durur, su ve yemek satışı sürer. Legacy yeteneği Reagent Economy ile portallar rune istemez: eklenti büyünün yapılabildiğini görür ve portal satmaya devam eder. Savaşta çubuk ve pencere gizlenir.
- **Reklam**: tıklanabilir portal bağlantılı, su ve yemek seviyesini söyleyen ("+ lvl 55 water & food") hazır reklam, sıradaki reklamın vakti gelince hatırlatma ve takılan
  oyuncular için ikinci bir reklam.

### Neleri yapmaz

Oyun büyü yapmaya, takas açmaya, işaret koymaya ve gruptan çıkarmaya yalnızca sizin tıklamanız ya da tuşunuzla izin
verir. Portal Forever bunları kendiliğinden yapmaz ve tıklamanız olmadan genel sohbete yazmaz.

### Başlarken

1. Kurun, büyücünüzle girin ve `/pf on` yazın (ya da Satış sekmesinde **Servis**'e tıklayın).
2. Esc > Key Bindings > Portal Forever altından **Sıradaki işlem**'e tuş atayın.
3. Bir başkentte durun, reklam için çubuğun altındaki boruya tıklayın, çubuk söyleyince tuşunuza basın.

`/pf` ya da minimap simgesi pencereyi açar, `/pf help` komutları listeler. Arayüz Türkçe ve İngilizcedir (`/pf lang tr`, `/pf lang en`).
Oyunculara giden bütün fısıltılar Mesajlar sekmesinden değiştirilebilen şablonlardır.

### Geri bildirim

Hata ve öneriler: https://github.com/aktalaybilisim/PortalForever/issues. Oyun "Interface action failed because of
an AddOn" derse sohbet, engellenen çağrıyı ve ondan önceki son işlemleri yazar; `/pf log` daha fazlasını gösterir.
