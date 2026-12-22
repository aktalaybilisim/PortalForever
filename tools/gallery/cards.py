"""Portal Forever's picture cards (CurseForge page and gallery). See gallery.py.

The game pictures are crops of the user's own screenshots; src/ keeps the crops. No character name may be in one: the
players in the drawn chats are called by their class. The bar is drawn here in its own measures (PortalForever/UI.lua,
large size) around the game's real icons, because the screenshots with its present look are in Turkish.
"""
import os
import sys

sys.dont_write_bytecode = True
from PIL import Image, ImageFilter

from gallery import ALL, DARK, HERO, LEFT, NOTE, ROOT, SHOTS, SRC, TOP, crop, page, render, scene

ERA = r"D:\World of Warcraft\_classic_era_\Screenshots\WoWScrnShot_%s.jpg"
RETAIL = r"D:\World of Warcraft\_retail_\Screenshots\WoWScrnShot_%s.jpg"


# ---- crops -------------------------------------------------------------------------------------------------------
def world(path, box, name, blur=()):
    """Like scene(), for the other games' screenshots. blur: boxes (screenshot pixels) that are made unreadable."""
    to = os.path.join(SRC, name + ".jpg")
    if not os.path.exists(path):
        if os.path.exists(to):
            return
        sys.exit("no screenshot for %s: %s" % (name, path))
    im = Image.open(path).convert("RGB")
    for b in blur:
        mask = Image.new("L", im.size, 0)
        mask.paste(255, b)
        im.paste(im.filter(ImageFilter.GaussianBlur(14)), (0, 0), mask.filter(ImageFilter.GaussianBlur(8)))
    os.makedirs(SRC, exist_ok=True)
    im.crop(box).save(to, quality=90, optimize=True)


def unnumbered(name):
    """The portal icons carry the rune count in their lower right corner: that corner is taken from the left one."""
    p = os.path.join(SRC, name + ".png")
    im = Image.open(p).convert("RGB")
    w, h = im.size
    x, y = int(w * .60), int(h * .54)
    patch = im.transpose(Image.FLIP_LEFT_RIGHT).crop((x, y, w, h))
    mask = Image.new("L", patch.size, 0)
    mask.paste(255, (w // 25, h // 25, patch.width, patch.height))
    im.paste(patch, (x, y), mask.filter(ImageFilter.GaussianBlur(w // 50)))
    im.save(p)


scene("121326_003508", (30, 40, 920, 540), "bg_uc")  # Undercity
scene("121326_111002", (330, 30, 1230, 536), "bg_tb")  # Thunder Bluff
scene("120326_124058", (770, 60, 1500, 470), "bg_pond")
scene("120726_192008", (120, 60, 840, 465), "bg_fire")
scene("121526_134310", (480, 60, 1560, 667), "bg_forest")
scene("120626_120453", (300, 60, 1480, 723), "bg_path")
scene("120626_121953", (440, 40, 1250, 496), "bg_camp")
scene("120826_195319", (90, 40, 1180, 653), "bg_beach")
world(SHOTS % "121326_111805", (870, 95, 1520, 460), "bg_org", [(850, 320, 1200, 480)])  # (names far away)
world(RETAIL % "120426_172945", (60, 40, 1260, 715), "bg_ship")
world(ERA % "120426_185011", (700, 30, 1650, 564), "bg_era")

BIG = (228, 228)
TAB = "120326_233006"  # the Portals tab, in English
crop(TAB, (613, 219, 666, 272), "ico_org", BIG)
crop(TAB, (712, 219, 765, 272), "ico_uc", BIG)
crop("121526_111148", (233, 653, 267, 688), "ico_tb", BIG)
for n in ("ico_org", "ico_uc", "ico_tb"):
    unnumbered(n)
crop("121526_111148", (54, 559, 102, 607), "ico_water", BIG)
crop("120726_110407", (39, 570, 98, 630), "ico_food", BIG)
crop("121526_111148", (90, 652, 126, 688), "ico_chat", BIG)
crop("121326_111600", (327, 694, 362, 729), "ico_horn", BIG)  # counts down to the next advert: 3:12
crop(os.path.join(ROOT, "media", "shot_bar.png"), (279, 127, 321, 169), "ico_horn_due", BIG)  # time for it: a red "!"
crop("121726_062807", (1343, 158, 1372, 187), "ico_scroll", BIG)  # Scroll of Liminal Passage
crop("120326_143317", (813, 396, 1002, 522), "portal_open")  # a real portal to Orgrimmar, in Undercity
crop(TAB, (592, 330, 1349, 621), "tab_portals")
crop("120326_232954", (601, 189, 1338, 242), "tab_earned")
# the Portal window over the bar; the players' names were covered before the picture came into the repo
crop(os.path.join(SRC, "portal_window.png"), (2, 272, 417, 363), "bar_forever")
crop(os.path.join(ROOT, "media", "shot_bar_classic.png"), (11, 11, 505, 113), "bar_era")
crop(RETAIL % "121526_092150", (49, 447, 470, 537), "bar_retail")
# the My own words window (0.5.17), without its title bar; a screenshot the user sent, no name in it
crop(r"C:\Users\Sabri AKTALAY\AppData\Local\Temp\claude\29a7eea5530696c8\f90737b5-764d-4329-b193-88d0047e326e\images\21.png",
     (18, 102, 706, 562), "words_window")

# ---- the addon's own things, drawn -------------------------------------------------------------------------------
GOLD, GREEN, RED = "#dba93d", "#4ccc66", "#e6382e"
LEFT = "linear-gradient(0deg,#0d0805b0,#0d080500 18%)," + LEFT  # a darker foot: the corner note stays readable
ORG, UC, TB, WATER, FOOD, INT = "ico_org", "ico_uc", "ico_tb", "ico_water", "ico_food", "ico_int"  # ico_int: game_art.py, spell 10157
CSS = """<style>
.g,.g *{font-family:'Arial Narrow',sans-serif;letter-spacing:0}
.fr{position:absolute;border:1.4px solid #a58a4c;border-radius:3px;box-shadow:0 0 0 1px #05070a,inset 0 0 0 1px #05070a,inset 0 0 0 2px #5a4f35}
.bar{position:relative;width:430px;height:100px;background:linear-gradient(#1b2c40,#0a1018 85%);text-shadow:1px 1px 0 #000;box-shadow:0 8px 22px #000a}
.bar>*{position:absolute;white-space:nowrap}
.sq{position:relative;flex:none;background-size:cover;background-position:center}
.sq b{position:absolute;font-weight:400;color:#fff;line-height:1;text-shadow:1px 0 0 #000,-1px 0 0 #000,0 1px 0 #000,0 -1px 0 #000,1px 1px 1px #000}
.cap{display:inline-grid;place-items:center;background:#0c1a27;border:1.4px solid #5ca3d1;border-radius:3px;box-shadow:0 0 0 1px #05070a,inset 0 0 0 1px #05070a,inset 0 0 0 2px #24465d;color:#fff}
.chat{background:#000000b8;border:2px solid #a58a4c;border-radius:6px;box-shadow:0 0 0 2px #05070a,0 18px 50px #000a;font-size:32px;line-height:1.3;text-shadow:2px 2px 0 #000;color:#fff}
.pin{color:#ff0}.w{color:#ff80ff}.p{color:#76c8ff}.a{color:#69ccf0}.t{color:#ffc0c0}.l{color:#71d5ff}
.big{position:absolute;left:0;right:0;text-align:center;color:#ff5a1e;text-shadow:0 3px 0 #000,0 0 14px #000,0 0 30px #000}
</style>"""


def btn(ico, count="", wait="", red=False, off=False, z=40):
    """One button of the bar: count bottom right (red when it runs low), waiting customers top left in green."""
    s = '<div class="sq g" style="width:%dpx;height:%dpx;background-image:url(%s.png);%s">' % (
        z, z, ico, "filter:grayscale(1) brightness(.5);" if off else "")
    s += '<div class=fr style="inset:-2px;%s"></div>' % ("border-color:#d23c30" if ico == "ico_horn_due" else "")
    if count != "":
        s += '<b style="right:8%%;bottom:7%%;font-size:%.1fpx;%s">%s</b>' % (z * .36, "color:#ff4a3c" if red else "", count)
    if wait != "":
        s += '<b style="left:8%%;top:6%%;font-size:%.1fpx;color:#59ff59">%s</b>' % (z * .42, wait)
    return s + '</div>'


CHECK = '<svg width=13 height=13 viewBox="0 0 13 13" style="vertical-align:-1px;margin-right:9px"><path d="M1.5 7 5 11 11.5 1.5" fill=none stroke=#2fe02f stroke-width=2.2 /></svg>'


def bar(k, ico, title, line, part=1.0, col=GOLD, money="2g 30s", key="SHIFT-F", buttons="", more=""):
    """The addon's bar, k times its size in the game: what comes next, the key, the line to the next advert."""
    return ('<div class=g style="zoom:%s;width:430px"><div class=bar><div class=fr style="inset:0"></div>'
            '<div class=sq style="left:13px;top:13px;width:54px;height:54px;background-image:url(%s.png)"><div class=fr style="inset:-2px"></div></div>'
            '<div style="left:80px;top:13px;font-size:17px;color:#ffe08f">%s</div>'
            '<div style="left:80px;top:40px;font-size:14px;color:#6be66b">%sReady &nbsp;&bull;&nbsp; press %s</div>'
            '<div style="right:62px;top:11px;font-size:14px;color:#fff">%s</div>'
            '<div class=cap style="right:33px;top:9px;width:20px;height:20px;border-color:#a58a4c;color:#ffd24a;font-size:15px">-</div>'
            '<div class=cap style="right:9px;top:9px;width:20px;height:20px;border-color:#a58a4c;background:#5a1010;color:#ffd24a;font-size:14px">X</div>'
            '<div class=cap style="right:12px;top:38px;width:108px;height:30px;font-size:15px">%s</div>'
            '<div style="left:0;right:0;bottom:17px;text-align:center;font-size:12px;color:#ddd">%s</div>'
            '<div style="left:13px;right:13px;bottom:10px;height:5px;background:#05080c"></div>'
            '<div style="left:13px;width:%dpx;bottom:10px;height:5px;background:%s"></div></div>%s%s</div>'
            % (k, ico, title, CHECK, key, money, key, line, 404 * part, col,
               '<div class=row style="gap:8px;justify-content:center;margin-top:10px">%s</div>' % buttons if buttons else "", more))


def under(at, secs, n=7):
    """The countdown of an open portal, under its own button (the at-th of n, from 0)."""
    return '<div class=row style="gap:8px;justify-content:center;margin-top:5px">%s</div>' % "".join(
        '<span style="width:40px;display:grid;place-items:center"><span style="%s">%s</span></span>'
        % ("font-size:19px;line-height:1.15;color:#fff5c7;background:#0a1018e6;border-radius:9px;padding:0 5px;text-shadow:1px 1px 0 #000,-1px -1px 0 #000,1px -1px 0 #000,-1px 1px 0 #000" if i == at else "", secs if i == at else "") for i in range(n))


def key(t, w, h, f):
    return '<span class="cap g" style="width:%dpx;height:%dpx;font-size:%dpx;border-width:3px;border-radius:8px;box-shadow:0 0 0 3px #05070a,inset 0 0 0 3px #24465d,0 12px 30px #000a">%s</span>' % (w, h, f, t)


def tile(svg, z):
    """A square like the bar's buttons, for a step that has no icon of its own."""
    return ('<div class=sq style="width:%dpx;height:%dpx;background:linear-gradient(#1b2c40,#0a1018)"><div class=fr style="inset:-2px"></div>'
            '<svg width=%d height=%d viewBox="0 0 100 100" fill=none stroke=#ffd24a stroke-width=6 stroke-linecap=round stroke-linejoin=round>%s</svg></div>'
            % (z, z, z, z, svg))


TRADE = '<circle cx=34 cy=40 r=17 /><circle cx=34 cy=40 r=8 stroke-width=4 /><path d="M58 34h26m-10-11 11 11-11 11M42 70H16m10-11L15 70l11 11"/><rect x=56 y=58 width=26 height=26 rx=3 />'
LEAVE = '<path d="M54 20H24v60h30M44 50h40m-14-15 15 15-15 15"/>'
NUMBERED = "<span class=lab style='color:#cdbd9f'>%s</span>"
C = {}

# ---- cards -------------------------------------------------------------------------------------------------------
HORDE = lambda a, b, c: btn("ico_chat") + a + b + c + btn(WATER, 60) + btn(FOOD, 20) + btn("ico_horn")

C["01_hero"] = page("bg_uc", HERO, CSS + '''
<img class="abs logo" src=../../../media/PortalForever_logo.png style="left:56px;top:24px;width:620px">
<div class=abs style="left:96px;top:676px;width:1640px"><h1>Sell portals, water and food on one key</h1>
<p class=s style="width:1400px">It finds the customers, invites them, answers them, fills the trade and counts your tips. You press one key.</p></div>
<div class="big g" style="left:880px;right:60px;top:92px;font-size:46px;line-height:1.3;font-family:Marcellus">Priest: &nbsp;Portal Orgrimmar<br>Rogue: &nbsp;Portal Orgrimmar</div>
<div class=abs style="left:940px;top:262px">''' + bar(2.05, ORG, "Portal: Orgrimmar&nbsp; (Priest, Rogue)", "Next advert&nbsp; 3:12", .36,
    buttons=HORDE(btn(ORG, 9, 2), btn(UC, off=True), btn(TB, 9))) + '</div>' + NOTE)


def ask(where, who, says, ico, does, skip=False):
    return ('<div class=row style="height:78px;border-top:1px solid #a07c3a66;%s"><span class=g style="width:1010px;font-size:36px;text-shadow:2px 2px 0 #000;white-space:nowrap">'
            '<span class=%s>[%s] [%s]: %s</span></span><span class=row style="gap:20px;font-size:36px;text-shadow:0 2px 5px #000;%s">%s%s</span></div>'
            % ("opacity:.72;" if skip else "", "w" if where == "Whisper" else "t", where, who, says,
               "color:#cdbd9f" if skip else "color:#ffd24a",
               "".join('<span class=sq style="width:54px;height:54px;background-image:url(%s.png)"></span>' % i for i in ico), does))


C["02_requests"] = page("bg_fire", DARK, CSS + '''<div class=in><h1>It hears your customers</h1>
<p class=s style="width:1640px">Trade, General, Say, Yell, whispers and your group: it reads them all, and knows what each player wants. Other sellers and group searches are passed over.</p></div>
<div class=abs style="left:96px;top:380px;width:1728px">'''
    + ask("Trade", "Priest", "WTB port to uc from org", [UC], "Portal to Undercity")
    + ask("General", "Warrior", "LF mage port", [ORG, UC, TB], "Portal: it asks which city")
    + ask("Whisper", "Hunter", "40 water", [WATER], "2 stacks of water")
    + ask("Trade", "Druid", "WTB 2 stacks of water and food", [WATER, FOOD], "Water and food")
    + ask("Whisper", "Rogue", "how much?", [], "It tells them your price")
    + ask("Trade", "Mage", "WTS portals to SW IF Darn", [], "Skipped: another seller", True)
    + ask("General", "Warrior", "LFM DM need tank and mage", [], "Skipped: a group search", True)
    + '</div>' + NOTE)

C["03_whispers"] = page("bg_org", LEFT, CSS + '''<div class=in><div style="width:720px"><h1>Invited and answered for you</h1>
<p class=s>The player is invited at once, with one whisper: the city, your price and a map pin to you. No city said? It asks.</p>
<p class=s>The whole talk is in a small window of its own, so your chat stays clean.</p>
<p class=s>The texts vary, so it never reads the same twice in a row. Every one can be changed.</p></div></div>
<div class="chat g abs" style="left:850px;top:96px;width:980px;padding:18px 30px 30px;font-size:36px;line-height:1.34">
<div class=row style="justify-content:space-between;color:#ffd100;font-size:30px;margin-bottom:12px"><span>Portal</span><span class=row style="gap:14px;font-size:28px">
''' + "".join('<span style="background:#6d0f0c;border:2px solid #777;border-radius:6px;padding:0 14px">%s</span>' % t for t in ("Copy", "A-", "A+")) + '''</span></div>
<div><span class=a>Portal Forever:</span> [Priest]: Portal Undercity (Trade)</div>
<div class=w>To [Priest]: Hi Priest! Inviting you for a portal to Undercity. I'm in Orgrimmar. Free, tips welcome :) I'm here: <span class=pin>[Map Pin Location]</span></div>
<div class=w>To [Warrior]: Hi Warrior! Inviting you, I'm in Orgrimmar. Where do you want to go? (Undercity / Thunder Bluff) Free, tips welcome :)</div>
<div class=w>[Warrior] whispers: tb pls</div>
<div class=p>[Party Leader] [Mage]: Portal to Undercity is up, click it! Safe travels :)</div>
<div><span class=a>Portal Forever:</span> Priest tipped 1g</div>
<div class=w>To [Priest]: Thank you for the 1g tip, Priest! Have fun :)</div>
</div>
<div class=abs style="left:850px;top:722px">''' + bar(2.28, TB, "Portal: Thunder Bluff&nbsp; (Warrior)", "Next advert&nbsp; 3:12", .36) + '</div>' + NOTE)


def step(n, art, t, s):
    return ('<div style="width:400px"><div class=lab style="color:#cdbd9f;margin-bottom:22px">%s press</div>%s<div class=h2 style="margin-top:32px">%s</div>'
            '<div class=lab style="margin-top:10px">%s</div></div>' % (n, art, t, s))


C["04_one_key"] = page("bg_tb", ALL, CSS + '''<div class=in><h1>One key does whatever comes next</h1>
<p class=s style="width:1290px">You do not choose a spell or look for a name. The bar says what is next and for whom, your key does it.</p></div>
<div class=abs style="right:96px;top:196px">''' + key("SHIFT-F", 330, 110, 54) + '''</div>
<div class="abs row" style="left:96px;top:420px;width:1728px;justify-content:space-between;align-items:flex-start">'''
    + step("1st", btn(UC, 9, 2, z=190), "The portal", "For the players in your group who wait for that city.")
    + step("2nd", btn(WATER, 40, z=190), "The water", "Only what is still missing, in the best rank for their level.")
    + step("3rd", tile(TRADE, 190), "The trade", "It opens with the next customer, water and food go in by themselves.")
    + step("4th", tile(LEAVE, 190), "The goodbye", "Served customers leave the group and make room for the next ones.")
    + '</div>' + NOTE)

C["05_portal"] = page("bg_uc", LEFT, CSS + '''<div class=in><div style="width:760px"><h1>Fill the portal before it closes</h1>
<p class=s>An open portal counts down under its own button on the bar.</p>
<p class=s>The green number on a city is how many in your group wait for it.</p>
<p class=s>Places left? One click on the horn calls more customers for the seconds that remain.</p></div></div>
<img class="shot abs" src=portal_open.png style="left:1100px;top:70px;width:540px;height:360px">
<div class=abs style="left:940px;top:462px">''' + bar(2, TB, "Portal: Thunder Bluff&nbsp; (Hunter)", "Portal to Org open 42 s: click the horn for customers", .7, GREEN,
    buttons=HORDE(btn(ORG, 8, 3), btn(UC, off=True), btn(TB, 8, 1)), more=under(1, "42s")) + '''</div>
<div class="chat g abs t" style="left:940px;top:868px;width:860px;padding:14px 26px;font-size:34px">[Trade] [Mage]: Portal UC 2 Orgrimmar is open for 42 more sec! Want in? /w me 'inv Orgrimmar' :)</div>''' + NOTE)


def slots(items, n=4):
    out = ""
    for i in range(n):
        ico, cnt, name = items[i] if i < len(items) else (None, "", "")
        out += '<div class=row style="gap:20px;height:104px">%s<span style="font-size:32px;color:#fff;text-shadow:2px 2px 0 #000">%s</span></div>' % (
            btn(ico, cnt, z=84) if ico else '<div class=sq style="width:84px;height:84px;background:#05080c"><div class=fr style="inset:-2px;opacity:.6"></div></div>', name)
    return out


GIFT = "<span style='color:#6be66b'>a gift</span>"
C["06_trade"] = page("bg_forest", LEFT, CSS + '''<div class=in><div style="width:780px"><h1>The trade fills itself</h1>
<p class=s>As the trade opens, the water and food this customer asked for are put in, in the best rank their level can use.</p>
<p class=s>Warriors and rogues get no water: they have no use for it.</p>
<p class=s>A tip of 50 silver or more gets a stack of each as a gift, in the same trade.</p></div></div>
<div class="plate g abs" style="left:930px;top:190px;width:890px;padding:26px 36px 34px;background:#0d1218f2;border-color:#a58a4c">
<div style="display:grid;grid-template-columns:1fr 1fr;gap:0 44px">
<div><div class=row style="justify-content:space-between;font-size:38px;color:#ffd24a;margin-bottom:22px">You</div>''' + slots([(WATER, 20, "asked for"), (WATER, 20, "asked for"), (WATER, 20, GIFT), (FOOD, 20, GIFT)]) + '''</div>
<div><div class=row style="justify-content:space-between;font-size:38px;color:#ffd24a;margin-bottom:22px"><span>Priest</span><span style="color:#fff">1g</span></div>''' + slots([]) + '''</div></div></div>''' + NOTE)

C["07_tips"] = page("bg_beach", TOP, CSS + '''<div class=in><h1>Every tip counted</h1>
<p class=s style="width:1560px">A tip is read from the trade itself, thanked with a whisper and added up. You see today, this session and the total, and the last 14 days one by one.</p></div>
<div class="chat g abs" style="left:96px;top:420px;padding:22px 34px;font-size:42px"><div><span class=a>Portal Forever:</span> Priest tipped 1g</div>
<div class=w>To [Priest]: Thank you for the 1g tip, Priest! Have fun :)</div></div>
<div class=lab style="position:absolute;left:96px;top:680px">A day of sales, on the Sales tab:</div>
<img class="shot abs" src=tab_earned.png style="left:96px;top:744px;width:1728px">''' + NOTE)


C["08_blacklist"] = page("bg_path", LEFT, CSS + '''<div class=in><div style="width:780px"><h1>Left without a tip?<br>You decide</h1>
<p class=s>When a customer takes a portal and goes without a tip, you are asked. Nobody is put on the list without your yes.</p>
<p class=s>From then on their requests are passed over, and when they whisper they are told why.</p>
<p class=s>One tip in a trade and they are off the list.</p></div></div>
<div class="plate g abs" style="left:960px;top:200px;width:860px;padding:46px 40px;background:#0b0d11f4;border-color:#a58a4c;text-align:center">
<div style="font-size:42px;line-height:1.35;color:#fff;text-shadow:2px 2px 0 #000">Portal Forever: Rogue left without a tip.<br>Put them on the blacklist?</div>
<div class=row style="gap:40px;justify-content:center;margin-top:40px">'''
    + "".join('<span style="width:300px;height:76px;display:grid;place-items:center;background:linear-gradient(#8e1812,#570a07);border:3px solid #7d6a45;border-radius:8px;color:#ffd100;font-size:38px;text-shadow:2px 2px 0 #000">%s</span>' % t for t in ("Blacklist", "No"))
    + '''</div></div>
<div class="chat g abs" style="left:960px;top:600px;width:860px;padding:22px 30px;font-size:36px"><div class=w>[Rogue] whispers: port uc?</div>
<div class=w>To [Rogue]: Sorry Rogue, you left without a tip last time, so no service. A tip in a trade clears it.</div></div>''' + NOTE)

C["09_runes"] = page("bg_era", "linear-gradient(180deg,#0d0805ea 0%,#0d0805a0 26%,#0d080550 44%,#0d0805c0 66%,#0d0805f0 100%)", CSS + '''<div class=in><h1>Told before the runes run out</h1></div>
<div class=big style="top:262px;font-size:104px">Rune of Portals: 2 left</div>
<div class=abs style="left:0;right:0;top:470px"><div class="row g" style="gap:34px;justify-content:center">'''
    + btn(ORG, 2, red=True, z=150) + btn(UC, off=True, z=150) + btn(TB, 2, red=True, z=150) + btn(WATER, 60, z=150) + btn(FOOD, 20, z=150) + '''</div></div>
<div class=abs style="left:96px;top:728px;width:1728px"><p class=s style="text-align:center;margin:0 auto;width:1500px;text-wrap:balance">In the middle of the screen, with a sound, at two runes and at one. The count on your portals turns red.</p>
<p class=s style="text-align:center;margin:20px auto 0;width:1500px">At zero, portal requests and the advert stop, and water and food go on selling.</p></div>''' + NOTE)


def way(t, s):
    return '<div style="width:530px"><div class=h2>%s</div><div class=lab style="margin-top:12px">%s</div></div>' % (t, s)


C["10_adverts"] = page("bg_camp", ALL, CSS + '''<div class=in><h1>An advert with your portals, in one click</h1>
<p class=s style="width:1640px">It is written for you: where you stand, the portals you can open, your water and food. Players can click the portals in it.</p></div>
<div class="abs row" style="left:96px;top:410px;width:1728px;gap:44px">''' + btn("ico_horn_due", z=190) + '''
<div class="chat g t" style="flex:1;padding:24px 34px;font-size:43px;line-height:1.32">[Trade] [Mage]: WTS UC 2 <span class=l>[Portal: Orgrimmar]</span> <span class=l>[Portal: Thunder Bluff]</span> + lvl 45 water &amp; lvl 35 food! Free, tips welcome. /w me 'inv' :)</div></div>
<div class="abs row" style="left:96px;top:730px;width:1728px;justify-content:space-between;align-items:flex-start">'''
    + way("Left click", "Sends it to the next channel you ticked. At first only Trade is.")
    + way("Right click", "Yells it to everyone around you.")
    + way("Every 5 minutes", "The horn turns red: time for the next one. Nothing is sent without your click.") + '</div>' + NOTE)


def game(n, v, img, lines):
    return ('<div class=plate style="width:552px;padding:30px 32px 34px"><div class=h2>%s</div><div class="lab dim">%s</div>'
            '<img src=%s.png style="display:block;width:484px;height:106px;border:2px solid #a58a4c;border-radius:4px;margin:24px 0 24px">%s</div>'
            % (n, v, img, "".join('<div class=lab style="padding:11px 0;border-top:1px solid #a07c3a55">%s</div>' % t for t in lines)))


C["11_games"] = page("bg_ship", ALL, CSS + '''<div class=in><h1>One download, three games</h1>
<p class=s style="width:1560px">Horde and Alliance. It sells what your mage has learned there, and nothing you cannot cast.</p></div>
<div class=abs style="left:96px;top:350px;width:1728px;display:flex;justify-content:space-between;align-items:stretch">'''
    + game("WoW Forever", "1.60.1", "bar_forever", ["Portals to the six old capitals", "Water and food for their level", "Lockboxes, opened with a scroll", "Stuck players: you go to them"])
    + game("WoW Classic Era", "1.15.9", "bar_era", ["Portals to the six old capitals", "Water and food for their level", "Runes counted, with a warning", "Adverts in Trade"])
    + game("Retail (Midnight)", "12.x", "bar_retail", ["Every portal you know, from Dalaran to Silvermoon City", "Mana Buns", "Adverts in Trade (Services)"])
    + '</div>')

C["12_settings"] = page("bg_pond", TOP, CSS + '''<div class=in><h1>Your words, your amounts, your rules</h1>
<p class=s style="width:1640px">It works as it is. And what you want another way, you change in its window: type /pf.</p></div>
<img class="shot abs" src=tab_portals.png style="left:96px;top:392px;width:1180px">
<div class=abs style="left:1340px;top:384px;width:490px">'''
    + "".join('<div style="padding:15px 0;border-top:1px solid #a07c3a88"><div class=h2 style="font-size:38px">%s</div><div class=lab>%s</div></div>' % t for t in (
        ("Every whisper", "Rewrite it, or leave it empty: then it is not sent."),
        ("The bar", "Small, medium or large, anywhere, or just its icon."),
        ("Your keys", "One for the next thing, one for each city if you like."),
        ("Your language", "English or Turkish.")))
    + '</div>')



# travel_*.png and portal_window.png: screenshots whose player names were covered before they came into the repo
C["13_travel"] = page("bg_camp", LEFT, CSS + '''<div class=in><div style="width:590px"><h1>Travel to a far zone</h1>
<p class=s>Pick a zone and see who is there, the players in a town with an inn first. One click asks one of them for a short invite.</p>
<p class=s>Then it is your key, one press each: use the Scroll of Liminal Passage, accept the teleport, leave their group.</p>
<p class=s style="color:#ffd24a">Only on WoW Forever</p>
<p class=lab style="color:#cdbd9f">Screenshot, the players' names are covered.</p></div></div>
<img class="shot abs" src=travel_ask.png style="left:730px;top:116px;width:1110px">''')

C["18_travel_steps"] = page("bg_camp", ALL, CSS + '''<div class=in><h1>Pick a zone, ask in your own words</h1>
<p class=s style="width:1700px">Each zone with its level and its inn towns. You write the whisper once; name, place and zone fill in by themselves.</p></div>
<img class="shot abs" src=travel_pick.png style="left:96px;top:320px;width:846px">
<img class="shot abs" src=travel_whisper.png style="left:978px;top:320px;width:846px">
<div class=lab style="position:absolute;left:96px;top:996px;color:#cdbd9f">WoW Forever. Screenshots, the players' names are covered.</div>''')


def mouse(right, z=150):
    """A mouse with its left or right button lit."""
    lit = '<path d="%s" fill=#ffd24a stroke=none />' % ("M52 8h8a28 28 0 0 1 28 28v10H52z" if right else "M48 8h-8a28 28 0 0 0-28 28v10h36z")
    return ('<svg width=%d height=%d viewBox="0 0 100 130" fill=none stroke=#cdbd9f stroke-width=5 stroke-linejoin=round>%s'
            '<rect x=12 y=8 width=76 height=114 rx=36 /><path d="M12 46h76M50 8v38"/></svg>' % (z, z * 1.3, lit))


C["14_their_group"] = page("bg_tb", LEFT, CSS + '''<div class=in><div style="width:700px"><h1>In a group?<br>You join theirs</h1>
<p class=s>Your invite cannot reach a player who is in a group. So you ask to join theirs, and they are told in a whisper.</p>
<p class=s>They tipped and went through the portal? You leave their group by yourself, and the next customers are invited.</p>
<p class=s style="color:#ffd24a">WoW Forever and retail</p></div></div>
<div class="chat g abs" style="left:850px;top:110px;width:980px;padding:22px 30px 26px;background:#0c0906ea;font-size:36px;line-height:1.36">
<div class=t>[Trade] [Priest]: WTB port to org</div>
<div style="color:#ffff00">Priest is already in a group.</div>
<div class=w>To [Priest]: Hi Priest! You are in a group already, so I asked to join it. Let me in for a portal to Orgrimmar :)</div>
<div class=w>[Priest] whispers: sure, come in</div>
<div><span class=a>Portal Forever:</span> Priest tipped 1g</div>
<div class=w>To [Priest]: Thank you for the 1g tip, Priest! Have fun :)</div>
<div><span class=a>Portal Forever:</span> Priest tipped and is served: leaving the group.</div></div>
<div class=abs style="left:850px;top:722px">''' + bar(2.28, ORG, "Portal: Orgrimmar&nbsp; (Priest)", "Next advert&nbsp; 3:12", .36) + '''</div>''' + NOTE)


def click(right, ico, count, t, s):
    return ('<div class="plate row" style="width:838px;padding:38px 44px;gap:44px">%s%s<div style="flex:1"><div class=h2>%s</div><div class=lab style="margin-top:10px">%s</div></div></div>'
            % (mouse(right, 120), btn(ico, count, z=160), t, s))


C["15_stock"] = page("bg_pond", ALL, CSS + '''<div class=in><h1>Water on the left click, food on the right</h1>
<p class=s style="width:1600px">While nobody waits, the bar fills your stock for the next customers. You choose with the click what is made first.</p></div>
<div class=abs style="left:480px;top:330px">''' + bar(2.23, WATER, "Left water (40), right food (20)", "Next advert&nbsp; 3:12", .36) + '''</div>
<div class="abs row" style="left:96px;top:640px;width:1728px;justify-content:space-between">'''
    + click(False, WATER, 40, "Left click", "Or your key: water, in the best rank you know.")
    + click(True, FOOD, 20, "Right click", "On the bar's icon or on the key next to it: food.")
    + '''</div><div class=lab style="position:absolute;left:96px;top:948px;color:#cdbd9f">WoW Forever and Classic Era. In retail there is one for both: Mana Buns.</div>''' + NOTE)


def new(art, t, s):
    return ('<div class="plate row" style="width:842px;height:196px;padding:0 34px;gap:32px">%s<div style="flex:1"><div class=h2 style="font-size:38px">%s</div>'
            '<div class=lab style="margin-top:6px;font-size:28px">%s</div></div></div>' % (art, t, s))


JOIN = '<circle cx=34 cy=34 r=13 /><path d="M12 80c0-16 9-26 22-26s22 10 22 26M66 34h24M78 22v24"/>'
TALK = '<path d="M14 20h72v44H46L28 82V64H14z"/><path d="M30 36h40M30 49h26" stroke-width=5 />'
WORDS = '<path d="M16 82 36 20l20 62M23 62h26"/><path d="M62 48h28M76 40v8M86 48c-2 16-12 28-24 34M66 58c4 10 14 20 24 24" stroke-width=5 />'
NO = '<circle cx=50 cy=50 r=34 /><path d="M26 26l48 48"/>'
C["16_new"] = page("bg_beach", DARK, CSS + '''<div class=in><h1>New in 0.5.17</h1></div>
<div class=abs style="left:96px;top:226px;width:1728px;display:flex;flex-wrap:wrap;gap:30px 44px">'''
    + new(btn(INT, z=118), "Arcane Intellect for customers", "Who uses mana gets it, in the rank their level takes. Not under 20% of your mana.")
    + new(tile(WORDS, 118), "Your own words, one by one", "Pick a list, type a word, press Enter. A click changes it, its X takes it out.")
    + new(btn("ico_scroll", z=118), "Travel lists inn towns only", "The scroll reaches only players in a town with an inn. WoW Forever.")
    + new(key("Ctrl", 118, 118, 40), "Travel with the service off", "Ctrl + click on the bar's icon opens it; the icon turns into the scroll.")
    + new(tile(LEAVE, 118), "Away 30 seconds? Off they go", "When you ask first, who stays in another city goes on your key after 30 s.")
    + new(tile(NO, 118), "Nothing blocked in a fight", "In a fight the window stays shut, and the chat says to try after it.")
    + '''</div>''' + NOTE)

C["17_window"] = page("bg_uc", LEFT, CSS + '''<div class=in><div style="width:690px"><h1>Your customers in one window</h1>
<p class=s>Their whispers, the group chat and what the addon heard: in the Portal window, not in between your guild chat.</p>
<p class=s>Below it the one-key bar: what comes next, how long your portal stands, and your runes, water and food.</p>
<p class=s style="color:#cdbd9f;font-size:30px">A screenshot of WoW Forever. The players' names are covered.</p></div></div>
<img class="shot abs" src=portal_window.png style="left:880px;top:72px;width:940px">''')


C["19_words"] = page("bg_org", LEFT, CSS + '''<div class=in><div style="width:700px"><h1>Requests in any language</h1>
<p class=s>A player asks in Russian, Japanese or in short forms of their own? Add their words under Settings &gt; My own words.</p>
<p class=s>Pick a list or a city, type a word, press Enter. A click on a word changes it, its X takes it out.</p>
<p class=s>Ready lists for five languages, and a line to try them on.</p>
<p class=lab style="margin-top:30px;color:#cdbd9f">Screenshot of WoW Forever.</p></div></div>
<img class="shot abs" src=words_window.png style="left:830px;top:150px;width:1000px">''')


def cls(name, lit):
    return ('<div style="width:150px;text-align:center"><img src=%s.png style="width:112px;height:112px;%s">'
            '<div class=lab style="margin-top:6px;font-size:30px;line-height:1.1;color:%s">%s</div></div>'
            % (name, "" if lit else "filter:grayscale(1) brightness(.45)", "#f1e6d0" if lit else "#a99f90", name if lit else name + "<br>no mana"))


C["20_int"] = page("bg_path", ALL, CSS + '''<div class=in><h1>Arcane Intellect for customers who use mana</h1>
<p class=s style="width:1700px">Once nothing they wait for is on your key, the same key buffs them, in the rank that lands on their level.</p></div>
<div class=abs style="left:96px;top:380px">''' + bar(2, INT, "Arcane Intellect: Priest", "Next advert&nbsp; 3:12", .36) + '''</div>
<div class=abs style="left:96px;top:640px;width:860px"><p class=s style="margin:0">Not while your mana is under 20%: you choose the number, next to the setting on the Portals tab.</p>
<p class=lab style="margin-top:20px;color:#cdbd9f">WoW Forever and Classic Era.</p></div>
<div class=abs style="left:1170px;top:400px;width:600px;display:flex;flex-wrap:wrap;gap:26px 75px">'''
    + "".join(cls(c, c not in ("Warrior", "Rogue")) for c in ("Priest", "Druid", "Hunter", "Paladin", "Shaman", "Warlock", "Mage", "Warrior", "Rogue"))
    + '''</div>''' + NOTE)

render(C)
