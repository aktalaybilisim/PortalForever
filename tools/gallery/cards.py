"""Portal Forever's picture cards (CurseForge page and gallery): 1120x560, five of them moving. See gallery.py.

The scenes are crops of the user's own screenshots; src/ keeps the crops. No player's name may be in one: names are
painted over, and the players in the drawn chats are called by their class. The bar is drawn in its own measures
(PortalForever/UI.lua, large size) out of the game's own borders, icons and fonts, with the texts of Core.lua, because the
screenshots with its present look are in Turkish.
"""
import io
import math
import os
import sys

sys.dont_write_bytecode = True
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

import game_art
from gallery import NOTE, ROOT, SHOTS, SRC, Film, card, crop, icon, mouse, part, path, red, render, scene

RETAIL = r"D:\World of Warcraft\_retail_\Screenshots\WoWScrnShot_%s.jpg"
CASC = None


def game():
    global CASC
    CASC = CASC or game_art.Casc("wowf")
    return CASC


# ---- crops -------------------------------------------------------------------------------------------------------
def cover(stamp, box, name, lines=(), patches=()):
    """A scene (505x370 or so) without the names in it. lines: boxes of small text, filled from the pixels above and below.
    patches: (box, dx, dy) is covered with the piece of the scene dx, dy away, with soft edges."""
    to = os.path.join(SRC, name + ".jpg")
    file = SHOTS % stamp
    if not os.path.exists(file):
        if os.path.exists(to):
            return
        sys.exit("no screenshot for %s: %s" % (name, file))
    im = Image.open(file).convert("RGB")
    for x0, y0, x1, y1 in lines:
        rows = Image.new("RGB", (x1 - x0, 2))
        rows.paste(im.crop((x0, y0 - 1, x1, y0)), (0, 0))
        rows.paste(im.crop((x0, y1, x1, y1 + 1)), (0, 1))
        im.paste(rows.resize((x1 - x0, (y1 - y0) * 2), Image.BILINEAR).resize((x1 - x0, y1 - y0)), (x0, y0))
    for b, dx, dy in patches:
        piece = im.crop((b[0] + dx, b[1] + dy, b[2] + dx, b[3] + dy))
        mask = Image.new("L", piece.size, 0)
        mask.paste(255, (5, 5, piece.width - 5, piece.height - 5))
        im.paste(piece, b[:2], mask.filter(ImageFilter.GaussianBlur(3)))
    im.crop(box).resize((1480, 1084), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 60, 2)).save(to, quality=92, optimize=True)


def picture(name, file, inner=True):
    """One of the game's own pictures -> src/<name>.png; an icon without the old frame around it."""
    to = os.path.join(SRC, name + ".png")
    if not os.path.exists(to):
        im = game_art.picture(game().get("Interface\\%s.blp" % file))
        (im.crop((5, 5, 59, 59)) if inner else im).save(to)


def edge(name, rgb):
    """The border of the game's tooltips in the addon's colour (its strip: left, right, top, bottom, four corners) as one
    picture for border-image"""
    to = os.path.join(SRC, "edge_%s.png" % name)
    if os.path.exists(to):
        return
    strip = game_art.picture(game().get("Interface\\Tooltips\\UI-Tooltip-Border.blp")).convert("RGBA")
    at = [strip.crop((16 * i, 0, 16 * i + 16, 16)) for i in range(8)]
    out = Image.new("RGBA", (48, 48))
    for i, xy in ((0, (0, 16)), (1, (32, 16)), (4, (0, 0)), (5, (32, 0)), (6, (0, 32)), (7, (32, 32))):
        out.paste(at[i], xy)
    out.paste(at[2].transpose(Image.ROTATE_270), (16, 0))
    out.paste(at[3].transpose(Image.ROTATE_270), (16, 32))
    r, g, b, a = out.split()
    Image.merge("RGBA", [c.point(lambda v, k=k: int(v * k)) for c, k in zip((r, g, b), rgb)] + [a]).save(to)


cover("120326_143317", (760, 290, 1251, 650), "uc_portal", [(1016, 390, 1096, 403)], [((1078, 542, 1214, 581), 0, -38)])  # Undercity, a real portal
cover("121326_003402", (605, 360, 1110, 730), "uc_hall")  # Undercity
cover("120326_124654", (740, 298, 1245, 668), "tb_pond")  # Thunder Bluff
cover("120326_143317", (760, 325, 1244, 680), "uc_hero", [(1016, 390, 1096, 403)], [((1078, 542, 1214, 581), 0, -38)])  # the same, the portal higher
scene("121526_134310", (480, 60, 1560, 667), "bg_forest")
scene("120626_121953", (440, 40, 1250, 496), "bg_camp")
scene("120726_192008", (120, 60, 840, 465), "bg_fire")
# (src/bg_era.jpg: Durotar, from a Classic Era screenshot, 120426_185011 at 700, 30, 1650, 564)

for n, f in dict(p_org="Spell_Arcane_PortalOrgrimmar", p_uc="Spell_Arcane_PortalUnderCity", p_tb="Spell_Arcane_PortalThunderBluff",
                 water="INV_Drink_18", food="INV_Misc_Food_73CinnamonRoll", coins="INV_Misc_Coin_02", vanish="Ability_Vanish",
                 horn="INV_Misc_Horn_01").items():
    picture(n, "Icons\\" + f)
picture("ready", "RaidFrame\\ReadyCheck-Ready", False)
picture("waiting", "RaidFrame\\ReadyCheck-Waiting", False)
picture("chat", "ChatFrame\\UI-ChatIcon-Chat-Up", False)
picture("fill", "TargetingFrame\\UI-StatusBar", False)
picture("star", "TargetingFrame\\UI-RaidTargetingIcon_1", False)
game_art.save({"int": 10157}, {"scroll": 213548}, {})
edge("gold", (.86, .68, .3))
edge("key", (.36, .64, .82))
edge("due", (1, .25, .2))
edge("dark", (.02, .02, .03))


def pill():
    """The dark plate behind a portal's seconds: the addon's own"""
    to = os.path.join(SRC, "pill.png")
    if not os.path.exists(to):
        Image.open(os.path.join(ROOT, "PortalForever", "Media", "Timer_Pill.tga")).convert("RGBA").save(to)
        Image.open(os.path.join(ROOT, "PortalForever", "Media", "Logo.tga")).convert("RGBA").save(os.path.join(SRC, "logo.png"))


def glow():
    """The portal of the Undercity screenshot alone, on black: laid over another scene with "screen" """
    to = os.path.join(SRC, "portal_glow.png")
    if os.path.exists(to) or not os.path.exists(SHOTS % "120326_143317"):
        return
    im = Image.open(SHOTS % "120326_143317").convert("RGB").crop((826, 402, 990, 566))
    im = im.point(lambda v: max(0, int((v - 34) * 255 / 221)))
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).ellipse((22, 14, 142, 146), fill=255)
    im = ImageChops.multiply(im, Image.merge("RGB", [mask.filter(ImageFilter.GaussianBlur(11))] * 3))
    im.resize((492, 492), Image.LANCZOS).save(to)


pill()
glow()
crop("120326_232954", (601, 189, 1338, 242), "tab_earned")
crop("120326_233006", (592, 330, 1349, 621), "tab_portals")
crop(RETAIL % "121526_092150", (49, 447, 470, 537), "bar_retail")
crop(os.path.join(ROOT, "media", "shot_bar_classic.png"), (11, 11, 505, 113), "bar_era")
crop(os.path.join(SRC, "portal_window.png"), (2, 272, 417, 363), "bar_forever")


def travel():
    """The Travel window (src/travel_ask.png, a screenshot whose names were covered before it came into the repo) without
    its title bar: with class names in the covered places, and as it looks before a zone is picked."""
    if os.path.exists(os.path.join(SRC, "travel_1.png")):
        return
    font = lambda z: ImageFont.truetype(io.BytesIO(game().get("Fonts\\ARIALN.TTF")), z)
    ask = Image.open(os.path.join(SRC, "travel_ask.png")).convert("RGB")
    pick = Image.open(os.path.join(SRC, "travel_pick.png")).convert("RGB")
    ask.paste(ask.crop((400, 36, 470, 66)), (4, 36))  # the lower half of the window's round icon
    d = ImageDraw.Draw(ask)
    for n, who in enumerate("Shaman Warrior Paladin Druid Druid Hunter Mage Priest Rogue Shaman".split()):
        y = 282 + 30.3 * n
        d.rectangle((334, y, 500, y + 23), fill=ask.getpixel((512, int(y + 11))))
        d.text((341, y + 12), who, font=font(16), fill=(235, 235, 235), anchor="lm")
    ask.crop((12, 36, 884, 640)).save(os.path.join(SRC, "travel_2.png"))
    first = ask.copy()
    first.paste(pick.crop((150, 40, 700, 112)), (150, 40))  # the header: step 1
    first.paste(pick.crop((298, 130, 892, 470)), (298, 130))  # the right page: nothing picked yet
    first.paste(pick.crop((298, 540, 892, 580)).resize((594, 170)), (298, 470))
    row = ask.crop((20, 604, 279, 637))  # the picked zone's line: plain parchment, dark letters like its neighbours
    first.paste(row, (20, 397))
    d = ImageDraw.Draw(first)
    d.text((30, 408), "Swamp of Sorrows", font=font(16), fill=(62, 40, 22), anchor="lm")
    d.text((270, 408), "35-45", font=font(13), fill=(110, 74, 42), anchor="rm")
    first.paste(ask.crop((28, 383, 44, 396)), (28, 416))
    d.text((46, 423), "Stonard", font=font(13), fill=(110, 74, 42), anchor="lm")
    first.crop((12, 36, 884, 640)).save(os.path.join(SRC, "travel_1.png"))


travel()

# ---- the addon's own things, drawn -------------------------------------------------------------------------------
GOLD, GREEN, RED = "#dba93d", "#4ccc66", "#e6382e"
CSS = """<style>
.fr{position:absolute;inset:var(--o,0px);border:var(--e,16px) solid #0000;border-image:url(edge_gold.png) 16 stretch}
.bar{position:relative;width:430px;height:100px;text-shadow:1px 1px 0 #000;filter:drop-shadow(0 6px 10px #000b)}
.bar>*{position:absolute;white-space:nowrap}
.bg{inset:3px;background:linear-gradient(#1a2c40,#0a1018 85%);border-radius:4px}
.sq{position:relative;flex:none;background:#05080c}
.sq>u{position:absolute;inset:2px;background-size:cover}
.sq b{position:absolute;font-weight:400;color:#fff;line-height:1;-webkit-text-stroke:3px #000;paint-order:stroke fill}
.cap{position:relative;display:inline-grid;place-items:center;color:#ebf5ff;text-shadow:1px 1px 0 #000;isolation:isolate}
.cap::before{content:"";position:absolute;inset:3px;background:#0a1a29f2;border-radius:4px;z-index:-1}
.cap.down::before{background:#2f6d99}
.chat{position:absolute;padding:12px 18px;font-size:22px;line-height:1.27;text-shadow:1px 2px 0 #000;color:#fff}
.chat::before{content:"";position:absolute;inset:3px;background:#000000c4;border-radius:5px;z-index:-1}
.chat{isolation:isolate}
.w{color:#ff80ff}.p{color:#aaaaff}.a{color:#69ccf0}.t{color:#ffc0c0}.l{color:#71d5ff}.y{color:#ff0}
.big{position:absolute;text-align:center;white-space:nowrap;color:#ff4800;text-shadow:0 2px 0 #000,0 0 8px #000,0 0 18px #000}
.step{position:absolute;text-align:center;font-size:28px;text-shadow:0 2px 4px #000,0 0 10px #000}
.ask{position:absolute;text-align:center;font-size:25px;line-height:1.3;color:#fff;text-shadow:1px 2px 0 #000;isolation:isolate}
.ask::before{content:"";position:absolute;inset:3px;background:#0b0d11f2;border-radius:5px;z-index:-1}
</style>"""


def rim(o=0, e=16, colour="gold"):
    """The addon's frame: a dark ring, then the line"""
    return ('<i class=fr style="--o:%dpx;--e:%dpx;border-image-source:url(edge_dark.png)"></i><i class=fr style="--o:%dpx;--e:%dpx;border-image-source:url(edge_%s.png)"></i>'
            % (o - 2, e, o, e, colour))


def btn(ico, count="", wait="", low=False, off=False, z=40, colour="gold"):
    """One button of the bar: the count bottom right (red when it runs low), waiting customers top left in green."""
    return ('<div class=sq style="width:%dpx;height:%dpx;%s"><u style="background-image:url(%s.png);%s"></u>%s%s%s</div>'
            % (z, z, "opacity:.35;" if off else "", ico, "filter:grayscale(1)" if off else "", rim(-3 * z // 40, 12 * z // 40, colour),
               '<b style="right:8%%;bottom:8%%;font-size:%.1fpx;%s">%s</b>' % (z * .36, "color:#ff4040" if low else "", count) if count != "" else "",
               '<b style="left:8%%;top:8%%;font-size:%.1fpx;color:#59ff59">%s</b>' % (z * .42, wait) if wait != "" else ""))


def cap(t, w, h, f, down=False, colour="key"):
    return '<span class="cap%s" style="width:%dpx;height:%dpx;font-size:%.1fpx">%s%s</span>' % (" down" if down else "", w, h, f, t, rim(0, 12, colour))


def bar(k, ico, title, line="Next advert&nbsp; 3:12", part=.36, col=GOLD, money="2g 30s", ready=True, say="", down=False, below=""):
    """The addon's bar, k times its size in the game: what comes next, the key, the line to the next advert."""
    status = '<img src=%s.png style="width:14px;height:14px;vertical-align:-2px">&nbsp; %s' % (
        "ready" if ready else "waiting", say or "Ready &nbsp;&bull;&nbsp; press SHIFT-F")
    return ('<div style="zoom:%s;width:430px"><div class=bar><div class=bg></div>%s<div style="left:13px;top:13px">%s</div>'
            '<div style="left:80px;top:15px;font-size:17px;line-height:1.1;color:%s">%s</div><div style="left:80px;top:42px;font-size:14px;line-height:1.1;color:%s">%s</div>'
            '<div style="right:62px;top:12px;font-size:14px;line-height:1.1">%s</div><div style="right:33px;top:9px;color:#ffd100">%s</div><div style="right:9px;top:9px">%s</div>'
            '<div style="right:12px;top:38px">%s</div><div style="left:0;right:0;bottom:16px;text-align:center;font-size:12px;line-height:1.1;color:#d9d9d9">%s</div>'
            '<div style="left:13px;right:13px;bottom:10px;height:5px;background:#0009"></div>'
            '<div style="left:13px;width:%.1fpx;bottom:10px;height:5px;background:linear-gradient(#fff3,#0000 40%%,#0005),%s"></div></div>%s</div>'
            % (k, rim(), btn(ico, z=54), "#ffe08f" if ready else "#b8b8b8", title, "#6be66b" if ready else "#bfbfbf", status, money,
               cap("-", 20, 20, 13, colour="gold"), cap("X", 20, 20, 13, colour="gold"), cap("SHIFT-F", 108, 30, 14, down), line, 404 * part, col, below))


def row(org="", uc="", tb="", org_n=9, tb_n=9, w=60, f=20, pills=(), low=False, horn="3:12"):
    """The buttons under the bar in Undercity, and the seconds of the open portals under their buttons."""
    out = "".join((btn("chat"), btn("scroll", 4), btn("p_org", org_n, org, low), btn("p_uc", off=True), btn("p_tb", tb_n, tb, low), btn("water", w),
                   btn("food", f), btn("horn", horn)))
    for at, secs in pills:
        out += ('<span style="position:absolute;left:%dpx;top:50px;width:80px;height:26px;display:grid;place-items:center;background:url(pill.png) center/100%% 100%%;'
                'font-size:20px;line-height:1;color:#fff5c7;-webkit-text-stroke:3px #000;paint-order:stroke fill">%s</span>' % (28 + 48 * at - 20, secs))
    return '<div style="position:relative;display:flex;gap:8px;justify-content:center;margin-top:10px">%s</div>' % out


def at(x, y, html, more=""):
    return '<div class=abs style="left:%.1fpx;top:%.1fpx;%s">%s</div>' % (x, y, more, html)


def chat(x, y, w, h, lines, title=False, size=22):
    """A chat window; with title: the addon's own Portal window. lines: (class, text)"""
    top = ""
    if title:
        top = ('<div class=row style="justify-content:space-between;color:#ffd100;font-size:20px;margin:-3px 0 3px"><span>Portal</span><span class=row style="gap:5px">%s</span></div>'
               % "".join(red(t, 25) for t in ("Copy", "A-", "A+")))
    return '<div class=chat style="left:%dpx;top:%dpx;width:%dpx;height:%dpx;font-size:%dpx">%s%s%s</div>' % (
        x, y, w, h, size, rim(0, 16), top, "".join('<div class=%s>%s</div>' % l for l in lines))


def big(x, y, w, size, text, alpha=1):
    return '<div class=big style="left:%dpx;top:%dpx;width:%dpx;font-size:%dpx;opacity:%.2f">%s</div>' % (x, y, w, size, alpha, text)


def step(text, y, x=440, w=640):
    return '<div class=step style="left:%dpx;top:%dpx;width:%dpx">%s</div>' % (x, y, w, text)


def fades(t, a, b, end):
    """Comes at a, starts to go at b, is gone at end"""
    return part(t, a, a + .25) * (1 - part(t, b, end))


PF = "<span class=a>Portal Forever:</span> "
C = {}

# ---- cards -------------------------------------------------------------------------------------------------------
LOGO = '<img src=../../../media/PortalForever_logo.png style="display:block;width:330px;height:330px;margin:-60px 0 -14px 4px;mix-blend-mode:screen;mask-image:linear-gradient(90deg,#0000 2%,#000 14%,#000 86%,#0000 98%),linear-gradient(#0000 6%,#000 16%,#000 95%,#0000);mask-composite:intersect">'
C["01_hero"] = card("Portals, water, food", "Sell them all on one key.", "For mages, on three games.", scene="uc_hero.jpg", light=1.35, note=NOTE,
    art=CSS + big(440, 56, 640, 34, "Priest:&nbsp; a portal to Orgrimmar") + at(478, 368, bar(1.34, "p_org", "Portal: Orgrimmar&nbsp; (Priest, Rogue)"))).replace("<h1>", LOGO + '<h1 style="font-size:42px">')


def heard(where, who, says, ico, does, skip=False):
    return ('<div class=row style="height:45px;border-top:1px solid #a07c3a55;font-size:25px;white-space:nowrap;text-shadow:1px 2px 0 #000;%s"><span class=%s style="width:560px">[%s] [%s]: %s</span>'
            '<span class="row gold" style="gap:9px;%s">%s%s</span></div>'
            % ("opacity:.65" if skip else "", "w" if where == "Whisper" else "t", where, who, says, "color:#cdbd9f" if skip else "",
               "".join(icon(i, 34) for i in ico), does))


C["02_requests"] = card("It hears your customers", "It knows a buyer from a seller, in Trade, General, whispers and more.", kind="top", scene="bg_fire.jpg", note=NOTE,
    art=CSS + '<div class=abs style="left:84px;top:176px;width:952px">'
    + heard("Trade", "Priest", "WTB port to org from uc", ["p_org"], "Portal to Orgrimmar")
    + heard("General", "Warrior", "LF mage port", ["p_org", "p_tb"], "It asks which city")
    + heard("Whisper", "Hunter", "40 water", ["water"], "2 stacks of water")
    + heard("Say", "Druid", "WTB water and food", ["water", "food"], "Water and food")
    + heard("Whisper", "Rogue", "how much?", [], "It tells your price")
    + heard("Trade", "Mage", "WTS portals to SW IF Darn", [], "Skipped: another seller", True)
    + heard("General", "Warrior", "LFM DM need tank and mage", [], "Skipped: a group search", True) + '</div>')


def sale(t):
    """A line in Trade, and what happens by itself until the bar waits for the key"""
    end = 1 - part(t, 7.6, 7.95)
    say = [("t", "[Trade] [Warrior]: LFM DM need tank and healer"), ("t", "[Trade] [Mage]: WTS portals to SW IF Darn")]
    if t >= .7:
        say = say[1:] + [("t", '<span style="background:#ffd10033">[Trade] [Priest]: WTB port to org</span>')]
    if t >= 4.1:
        say = say[1:] + [("y", "Priest joins the party.")]
    x = chat(452, 46, 612, 80, say) + big(440, 137, 640, 30, "Priest:&nbsp; a portal to Orgrimmar", fades(t, 1.2, 4.2, 4.8))
    talk = []
    if t >= 1.4:
        talk.append(("n", PF + "[Priest]: a portal to Orgrimmar (Trade)"))
    if t >= 2.1:
        talk.append(("w", "To [Priest]: Hi Priest! Inviting you for a portal to Orgrimmar. I'm in Undercity. Free, tips welcome :)"))
    x += chat(452, 184, 612, 178, talk, True)
    if t < .7:
        b = bar(1.3, "logo", "Ready, waiting for requests", ready=False, say="Service on &nbsp;&bull;&nbsp; listening to channels")
    elif t < 4.4:
        b = bar(1.3, "logo", "Waiting for the customer to join...", ready=False, say="1 in queue")
    else:
        b = bar(1.3, "p_org", "Portal: Orgrimmar&nbsp; (Priest)")
    return card("Invited and answered", "One line in Trade, and the invite and the whisper go out by themselves.", "Every text can be changed. The talk has a window of its own.",
                scene="uc_hall.jpg", light=1.3, art='%s<div style="opacity:%.2f">%s%s</div>' % (CSS, max(.0, end) if t > 7.5 else part(t, 0, .2), x, at(478, 378, b)), note=NOTE)


C["03_whispers"] = Film(sale, 8, 5.5, fps=10, colours=160)

PRESS = (1.1, 3.0, 4.9, 6.8)


def key(t):
    """The same key four times: portal, water, trade, goodbye"""
    n, now = sum(t >= p + .25 for p in PRESS), sum(t >= p + .95 for p in PRESS)  # what is done; what the bar offers
    down = any(p <= t < p + .3 for p in PRESS)
    money = "3g 30s" if n >= 3 else "2g 30s"
    what = [("p_org", "Portal: Orgrimmar&nbsp; (Priest)"), ("water", "Conjure water (20 / 40)"), ("coins", "Open trade: Priest"), ("vanish", "Remove from group: Priest")]
    b = bar(1.4, *what[now], money=money, down=down) if now < 4 else bar(1.4, "logo", "Ready, waiting for requests", money=money, ready=False, say="Service on &nbsp;&bull;&nbsp; listening to channels")
    does = ["Press your key", "1. The portal opens", "2. The missing water is made", "3. The trade opens", "4. Served: out of the group"][n]
    grow = part(t, PRESS[0] + .25, PRESS[0] + .8) * (1 - part(t, 8.2, 8.6))
    z = 235 * grow
    x = at(470, 48, b) + step(does, 208, 400, 540)
    x += '<img class=abs src=portal_glow.png style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;mix-blend-mode:screen">' % (730 - z / 2, 355 - z / 2, z, z)
    x += at(484, 420, cap("SHIFT-F", 188, 62, 30, down))
    for i, (ico, count) in enumerate((("water", "+20"), ("coins", "1g"), ("vanish", ""))):
        p = PRESS[i + 1] + .25
        a = fades(t, p, p + 1.2, p + 1.5)
        if a:
            x += at(1000, 330 - 30 * part(t, p, p + 1.4), icon(ico, 76, "<u>%s</u>" % count), "opacity:%.2f" % a)
    return card("One key for the work", "The bar says what comes next and for whom. Your key does it.", "One press, one thing. No spell to choose, no name to look for.",
                scene="uc_hall.jpg", light=1.35, art=CSS + x, note=NOTE)


C["04_one_key"] = Film(key, 8.8, 1.8, fps=10, colours=160)


def portal(t):
    """The seconds run, a click on the horn calls the next customer"""
    left = 42 - int(t)
    mx, my = path(t, [(0, 1010, 330), (.5, 1010, 330), (1.5, 958, 188), (2.3, 958, 188), (3.2, 1010, 330)])
    down = 1.8 < t < 2.1
    b = bar(1.12, "water", "Left water (20), right food (20)", "Portal to Org open %d s: click the horn for customers" % left, left / 60.0, GREEN,
            below=row(org_n=8, tb_n=8, w=20, pills=[(2, "%ds" % left)], horn="1:%02d" % (18 - int(t))))
    x = at(522, 40, b)
    lines = []
    if t >= 2.0:
        lines.append(("t", "[Trade] [Mage]: Portal UC 2 Orgrimmar is open for 40 more sec! Want in? /w me 'inv Orgrimmar' :)"))
    if t >= 3.9:
        lines.append(("w", "[Rogue] whispers: inv Orgrimmar"))
    if t >= 5.1:
        lines.append(("w", "To [Rogue]: Portal to Orgrimmar is up, click it!"))
    if lines:
        x += '<div style="opacity:%.2f">%s</div>' % (1 - part(t, 7.6, 7.9), chat(452, 376, 612, 138, lines))
    return card("Fill the open portal", "Its seconds run under its button. One click on the horn calls more customers.", "They walk through the same portal: one rune, more tips.",
                scene="uc_portal.jpg", light=1.35, art=CSS + x + mouse(mx, my + (3 if down else 0), 54), note=NOTE)


C["05_portal"] = Film(portal, 8, 5.6, fps=10, colours=160)

GIVE = [(.8, "water", "asked for"), (1.1, "water", "asked for"), (1.4, "food", "asked for"), (3.3, "water", "a gift"), (3.6, "food", "a gift")]


def trade(t):
    """The trade window: what was asked for, the tip, the gift"""
    a = part(t, .2, .45) * (1 - part(t, 5.0, 5.3))
    left = right = ""
    for i in range(5):
        when, ico, why = GIVE[i]
        full = t >= when
        left += '<div class=row style="height:56px;gap:14px">%s<span style="font-size:23px;color:%s">%s</span></div>' % (
            icon(ico, 48, "<u>20</u>") if full else '<span class=b style="--z:48px;--i:none"></span>', "#6be66b" if i > 2 else "#fff", why if full else "")
        right += '<div class=row style="height:56px"><span class=b style="--z:48px;--i:none"></span></div>'
    tip = '<span style="color:#ffd100">1g</span>' if t >= 2.5 else ""
    head = 'class=row style="justify-content:space-between;font-size:26px;height:40px;color:#ffd100"'
    x = ('<div class="shot abs" style="left:%dpx;top:40px;width:560px;height:374px;opacity:%.2f"><div style="background:#0d1016f2;width:528px;height:342px;padding:10px 24px;display:grid;grid-template-columns:1fr 1fr;gap:0 26px;text-shadow:1px 2px 0 #000">'
         '<div><div %s>You</div>%s</div><div><div %s><span>Priest</span>%s</div>%s</div></div></div>' % (484, a, head, left, head, tip, right))
    if t >= 5.2:
        x += '<div style="opacity:%.2f">%s</div>' % (fades(t, 5.2, 7.5, 7.9), chat(452, 190, 612, 106, [("n", PF + "Priest tipped 1g"), ("w", "To [Priest]: Thank you for the 1g tip, Priest! Have fun :)")]))
    say = "What they asked for goes in" if t < 2.4 else "They put in a tip" if t < 3.2 else "A gift for a good tip" if t < 5.1 else "Counted and thanked"
    return card("The trade fills itself", "Water and food go in, in the best rank for their level.", "A tip of 50 silver or more gets a gift in the same trade.",
                scene="tb_pond.jpg", light=1.1, art=CSS + x + (step(say, 430) if .3 < t < 7.7 else ""), note=NOTE)


C["06_trade"] = Film(trade, 8, 4.3, fps=10, colours=160)

C["07_tips"] = card("Every tip counted", "Today, this session and in all, and the last 14 days one by one.", kind="top", scene="bg_forest.jpg", note=NOTE,
    art=CSS + '<div class="abs lab gold" style="left:0;right:0;top:206px;text-align:center">A day of sales, on the Sales tab</div>'
    '<img class="shot abs" src=tab_earned.png style="left:70px;top:246px;width:980px;height:100px">'
    + chat(214, 380, 692, 88, [("n", PF + "Priest tipped 1g"), ("w", "To [Priest]: Thank you for the 1g tip, Priest! Have fun :)")], size=25))

C["08_blacklist"] = card("No tip?<br>You decide", "You are asked, and nobody is on your list without your yes.", "One tip in a trade, and they are off it.",
    scene="bg_era.jpg", light=.8, note=NOTE,
    art=CSS + '<div class=ask style="left:474px;top:92px;width:580px;height:160px;padding-top:26px">%sPortal Forever: Rogue left without a tip.<br>Put them on the blacklist?<div class=row style="gap:22px;justify-content:center;margin-top:14px">%s%s</div></div>'
    % (rim(), red("Blacklist", 44, style="width:190px"), red("No", 44, style="width:190px"))
    + chat(474, 296, 580, 112, [("w", "[Rogue] whispers: port to uc?"), ("w", "To [Rogue]: Sorry Rogue, you left without a tip last time, so no service. A tip in a trade clears it.")]))

C["09_runes"] = card("Before the runes run out", "A warning in the middle of the screen, with a sound, at two runes and at one.", kind="top", scene="bg_era.jpg", light=.9, note=NOTE,
    art=CSS + big(0, 232, 1120, 58, "Rune of Portals: 2 left") + '<div class="abs row" style="left:0;right:0;top:330px;gap:26px;justify-content:center">'
    + btn("p_uc", 2, low=True, z=88) + btn("p_tb", 2, low=True, z=88) + btn("water", 60, z=88) + btn("food", 20, z=88) + '</div>'
    '<div class="abs small" style="left:0;right:0;top:444px;text-align:center;margin:0">At zero, portals stop. Water and food go on selling.</div>')


def way(t, s):
    return '<div style="width:300px"><div class="lab gold" style="font-size:28px">%s</div><div class=lab style="font-size:23px;margin-top:4px">%s</div></div>' % (t, s)


C["10_adverts"] = card("Your advert, in one click", "Written for you, with links to your portals.", kind="top", scene="bg_camp.jpg", note=NOTE,
    art=CSS + at(76, 208, btn("horn", '<span style="color:#ff3333">!</span>', z=104, colour="due"))
    + chat(212, 200, 832, 122, [("t", "[Trade] [Mage]: WTS UC 2 <span class=l>[Portal: Orgrimmar]</span> <span class=l>[Portal: Thunder Bluff]</span> + lvl&nbsp;45 water &amp; lvl&nbsp;35 food! Free, tips welcome. /w me 'inv' :)")], size=29)
    + '<div class=abs style="left:76px;top:362px;width:968px;display:flex;justify-content:space-between">' + way("Left click", "To the next channel you ticked, Trade at first")
    + way("Right click", "Yelled to everyone around you") + way("A red horn", "Time for the next one: every 5 minutes, on your click") + '</div>')


def client(n, v, img, lines):
    return ('<div style="width:310px"><div class="lab gold" style="font-size:29px;white-space:nowrap">%s <span style="font-size:20px;color:#cdbd9f">%s</span></div>'
            '<img class=shot src=%s.png style="width:310px;height:82px;border-width:8px;margin:10px 0 8px">%s</div>'
            % (n, v, img, "".join('<div style="font-size:23px;line-height:1.2;padding:7px 0;border-top:1px solid #a07c3a55;text-shadow:0 2px 4px #000">%s</div>' % t for t in lines)))


C["11_games"] = card("One download, three games", "Horde and Alliance. It sells what your mage has learned.", kind="top", scene="bg_forest.jpg",
    art='<div class=abs style="left:70px;top:186px;width:980px;display:flex;justify-content:space-between">'
    + client("WoW Forever", "1.60.1", "bar_forever", ["Portals to the six old capitals", "Water, food, Arcane Intellect", "Lockboxes, travel, stuck players"])
    + client("Classic Era", "1.15.9", "bar_era", ["Portals to the six old capitals", "Water, food, Arcane Intellect", "A warning when runes run low"])
    + client("Retail", "Midnight, 12.x", "bar_retail", ["Every portal you know", "Mana Buns", "Adverts in Trade (Services)"]) + '</div>')

C["12_settings"] = card("Your rules", "Every text, every amount, the bar and its keys. Type /pf.", "It works as it is. English and Turkish.", scene="tb_pond.jpg", light=.8,
    art='<img class="shot abs" src=tab_portals.png style="left:450px;top:146px;width:622px;height:259px;border-width:14px">')

TW, TX, TY = 600, 462, 92  # the Travel window's place in the card; its picture is 872 wide


def far(t):
    """Zone, whisper, invite, key"""
    k = (TW - 32) / 872.0
    spot = lambda x, y: (TX + 16 + (x - 12) * k, TY + 16 + (y - 36) * k)
    zone, first, yes = spot(120, 414), spot(803, 293), (TX + 215, 318)
    mx, my = path(t, [(0, 1030, 490), (.4, 1030, 490), (1.3,) + zone, (1.9,) + zone, (2.9,) + first, (3.4,) + first, (5.0,) + yes, (5.6,) + yes, (6.5, 1030, 490)])
    x = '<img class="shot abs" src=travel_%d.png style="left:%dpx;top:%dpx;width:%dpx;height:%dpx">' % (1 if t < 1.6 else 2, TX, TY, TW, 32 + 604 * k)
    if 3.2 <= t < 6.0:
        x += '<div style="opacity:%.2f">%s</div>' % (part(t, 3.2, 3.4), chat(TX + 14, 400, TW - 28, 108, [
            ("w", "To [Shaman]: Hi Shaman! Are you resting at Stonard? Could you invite me briefly so I can use Scroll of Liminal Passage to teleport to you? Thank you! :)")], size=21))
    if 4.3 <= t < 6.0:
        x += ('<div class=ask style="left:%dpx;top:206px;width:460px;height:142px;padding-top:28px;opacity:%.2f">%sShaman invites you to a group.<div class=row style="gap:18px;justify-content:center;margin-top:16px">%s%s</div></div>'
              % (TX + 70, part(t, 4.3, 4.5), rim(), red("Accept", 42, 5.3 < t < 5.6, "width:170px"), red("Decline", 42, style="width:170px")))
    if t >= 6.0:
        x += '<div style="opacity:%.2f">%s</div>' % (part(t, 6.0, 6.2) * (1 - part(t, 8.3, 8.6)), at(TX + 14, 300, bar(1.33, "scroll", "Go to: Shaman (Swamp of Sorrows)", down=7.2 < t < 7.6)))
    say = "1. Pick a zone" if t < 1.6 else "2. Ask a player who rests there" if t < 4.3 else "3. Accept the invite" if t < 6.0 else "4. Press your key in an inn" if t < 7.6 else "And you are there"
    return card("Travel to a far zone", "The scroll takes you to a player in an inn. This window finds you one.", "Scroll of Liminal Passage,<br>WoW Forever only.", scene="bg_camp.jpg",
                art=CSS + x + step(say, 48, TX, TW) + mouse(mx, my, 50), note="").replace("</div><div class=edge>", '</div><div class=note style="bottom:22px;font-size:15px">%s</div><div class=edge>' % NOTE)


C["13_travel"] = Film(far, 8.8, 3.8, fps=10, colours=160)

C["14_their_group"] = card("In a group? Join theirs", "An invite cannot reach them, so you ask to join, serve them there and leave.", "WoW Forever and retail.", scene="bg_era.jpg", light=.8, note=NOTE,
    art=CSS + chat(452, 62, 612, 248, [("t", "[Trade] [Priest]: WTB port to uc"), ("y", "Priest is already in a group."),
        ("w", "To [Priest]: Hi Priest! You are in a group already, so I asked to join it. Let me in for a portal to Undercity :)"), ("w", "[Priest] whispers: sure, come in"),
        ("n", PF + "Priest tipped 1g"), ("n", PF + "Priest tipped and is served: leaving the group.")], size=24)
    + at(478, 346, bar(1.3, "p_uc", "Portal: Undercity&nbsp; (Priest)")))

C["19_words"] = card("In any language", "Add the words your customers use, one by one.", "Ready lists: Russian, Turkish, German, French, Spanish.", scene="bg_fire.jpg",
    art='<img class="shot abs" src=words_window.png style="left:452px;top:72px;width:616px;height:422px">')


def cls(name):
    lit = name not in ("Warrior", "Rogue")
    return '<div style="width:86px;text-align:center;%s"><img src=%s.png style="display:block;width:64px;height:64px;margin:0 auto 3px;%s"><span style="font-size:20px">%s</span></div>' % (
        "" if lit else "opacity:.6", name, "" if lit else "filter:grayscale(1)", name)


def click(ico, count, t, s):
    return '<div class=row style="gap:16px;width:300px">%s<div><div class="lab gold" style="font-size:27px">%s</div><div class=lab style="font-size:23px">%s</div></div></div>' % (icon(ico, 76, "<u>%s</u>" % count), t, s)


C["20_int"] = card("While nobody waits", "The same key buffs your group and fills your stock.", "Not under 20% mana. WoW Forever and Classic Era.", scene="tb_pond.jpg", light=.55, note=NOTE,
    art=CSS + at(470, 48, bar(1.4, "int", "Arcane Intellect: Priest")) + '<div class=abs style="left:462px;top:210px;width:612px;display:flex;flex-wrap:wrap;gap:8px 18px;justify-content:center;text-shadow:0 2px 4px #000">'
    + "".join(cls(c) for c in ("Priest", "Druid", "Hunter", "Paladin", "Shaman", "Warlock", "Mage", "Warrior", "Rogue")) + '</div>'
    '<div class="abs row" style="left:470px;top:414px;width:600px;justify-content:space-between">' + click("water", 40, "Left click", "Water for your stock") + click("food", 20, "Right click", "Food for your stock") + '</div>')

render(C)
