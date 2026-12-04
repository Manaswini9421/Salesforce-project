# -*- coding: utf-8 -*-
"""
Builds docs/EquipCare-360-Presentation.pptx

Design follows the INTERA "Digitizing Water" reference the user supplied:
image-led hero slides, editorial serif display type, teal/green palette,
corner brackets on content slides, and infographic devices (capability wheel,
numbered journey path, layer stack, impact arrows) instead of bullet lists.

Every content slide embeds real screenshots from docs/screenshots/.
Every slide carries its spoken script in the PowerPoint notes pane.
"""
import os
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE
from pptx.oxml.ns import qn
from pptx.oxml import parse_xml
from PIL import Image
import math

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "docs", "screenshots")
OUT = os.path.join(ROOT, "docs", "EquipCare-360-Presentation.pptx")

# ---------------------------------------------------------------- palette
NAVY     = RGBColor(0x0F, 0x2A, 0x33)
NAVY_2   = RGBColor(0x16, 0x3B, 0x47)
TEAL     = RGBColor(0x0F, 0x6E, 0x7A)
TEAL_LT  = RGBColor(0x1C, 0x93, 0xA1)
TEAL_PL  = RGBColor(0xD6, 0xE8, 0xEA)
GREEN    = RGBColor(0x4E, 0x7F, 0x3E)
GREEN_LT = RGBColor(0x6F, 0xA8, 0x55)
WHITE    = RGBColor(0xFF, 0xFF, 0xFF)
MIST     = RGBColor(0xF2, 0xF5, 0xF6)
GREY     = RGBColor(0x5A, 0x6B, 0x72)
GREY_LT  = RGBColor(0x8C, 0x9A, 0xA0)
LINE     = RGBColor(0xD7, 0xDE, 0xE1)
AMBER    = RGBColor(0xC8, 0x7A, 0x2B)

SERIF = "Georgia"
SANS  = "Segoe UI"

W, H = 13.333, 7.5          # 16:9 in inches
M = 0.72                     # page margin

prs = Presentation()
prs.slide_width = Inches(W)
prs.slide_height = Inches(H)
BLANK = prs.slide_layouts[6]

_counter = {"n": 0}


# ---------------------------------------------------------------- helpers
def set_alpha(shape, alpha):
    """alpha 0..1 -> transparency on a solid fill"""
    solid = shape.fill._xPr.find(qn("a:solidFill"))
    clr = solid.find(qn("a:srgbClr"))
    clr.append(parse_xml(
        '<a:alpha xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'val="%d"/>' % int(alpha * 100000)))


def rect(slide, x, y, w, h, fill=None, line=None, lw=1.0, shape=MSO_SHAPE.RECTANGLE,
         alpha=None, rot=None):
    s = slide.shapes.add_shape(shape, Inches(x), Inches(y), Inches(w), Inches(h))
    s.shadow.inherit = False
    if fill is None:
        s.fill.background()
    else:
        s.fill.solid()
        s.fill.fore_color.rgb = fill
        if alpha is not None:
            set_alpha(s, alpha)
    if line is None:
        s.line.fill.background()
    else:
        s.line.color.rgb = line
        s.line.width = Pt(lw)
    if rot is not None:
        s.rotation = rot
    s.text_frame.text = ""
    return s


def text(slide, x, y, w, h, runs, size=14, font=SANS, color=GREY, bold=False,
         align=PP_ALIGN.LEFT, anchor=MSO_ANCHOR.TOP, spacing=1.18, italic=False,
         space_after=0, caps=False):
    """runs: a string, or a list of (text, {overrides}) tuples, or list of paragraphs
       where each paragraph is a string or list of runs."""
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
    tf.vertical_anchor = anchor

    paras = runs if isinstance(runs, list) and runs and isinstance(runs[0], list) else [runs]
    for i, para in enumerate(paras):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align
        p.line_spacing = spacing
        p.space_after = Pt(space_after)
        chunks = para if isinstance(para, list) else [(para, {})]
        for t, ov in chunks:
            r = p.add_run()
            r.text = t.upper() if (caps or ov.get("caps")) else t
            f = r.font
            f.name = ov.get("font", font)
            f.size = Pt(ov.get("size", size))
            f.bold = ov.get("bold", bold)
            f.italic = ov.get("italic", italic)
            f.color.rgb = ov.get("color", color)
    return tb


def brackets(slide, color=TEAL, dark=False):
    """INTERA-style corner brackets, top-left and bottom-right."""
    c = color
    t = 0.045
    L = 0.62
    rect(slide, M - 0.30, M - 0.30, L, t, fill=c)
    rect(slide, M - 0.30, M - 0.30, t, L, fill=c)
    rect(slide, W - M + 0.30 - L, H - M + 0.30 - t, L, t, fill=c)
    rect(slide, W - M + 0.30 - t, H - M + 0.30 - L, t, L, fill=c)


def logo(slide, dark=False):
    text(slide, W - M - 2.3, H - 0.62, 2.3, 0.3,
         [("EQUIP", {"bold": True}), ("CARE ", {}), ("360", {"color": TEAL_LT, "bold": True})],
         size=11.5, color=WHITE if dark else NAVY, align=PP_ALIGN.RIGHT)


def pagenum(slide, dark=False):
    _counter["n"] += 1
    text(slide, M - 0.3, H - 0.62, 0.8, 0.3, "%02d" % _counter["n"],
         size=11.5, font=SERIF, color=TEAL_LT if dark else GREY_LT)


def notes(slide, body):
    slide.notes_slide.notes_text_frame.text = body


def shot(name):
    p = os.path.join(SHOTS, name)
    if not os.path.exists(p):
        raise SystemExit("MISSING SCREENSHOT: " + name)
    return p


def pic_cover(slide, path, x, y, w, h):
    """Crop-to-fill, like CSS object-fit:cover."""
    iw, ih = Image.open(path).size
    tgt, src = w / h, iw / ih
    pic = slide.shapes.add_picture(path, Inches(x), Inches(y), Inches(w), Inches(h))
    if src > tgt:
        c = (1 - tgt / src) / 2
        pic.crop_left = c
        pic.crop_right = c
    else:
        c = (1 - src / tgt) / 2
        pic.crop_top = c
        pic.crop_bottom = c
    return pic


def pic_card(slide, path, x, y, w, h, caption=None, cap_h=0.34, border=True):
    """Contain-fit a screenshot inside a bordered card, centred, with a caption."""
    box_h = h - (cap_h if caption else 0)
    rect(slide, x, y, w, box_h, fill=WHITE, line=LINE, lw=0.75)
    iw, ih = Image.open(path).size
    pad = 0.07
    aw, ah = w - 2 * pad, box_h - 2 * pad
    scale = min(aw / iw, ah / ih)
    pw, ph = iw * scale, ih * scale
    slide.shapes.add_picture(path, Inches(x + (w - pw) / 2), Inches(y + (box_h - ph) / 2),
                             Inches(pw), Inches(ph))
    if caption:
        text(slide, x, y + box_h + 0.07, w, cap_h, caption, size=9.5, color=GREY_LT,
             align=PP_ALIGN.CENTER, spacing=1.1)


def eyebrow(slide, x, y, s, color=TEAL, w=8.0):
    text(slide, x, y, w, 0.26, s, size=11, color=color, bold=True, caps=True)


def title(slide, x, y, s, size=38, color=NAVY, w=None, h=1.0, align=PP_ALIGN.LEFT):
    text(slide, x, y, w or (W - 2 * M), h, s, size=size, font=SERIF, color=color,
         spacing=1.06, align=align)


def rule(slide, x, y, w, color=TEAL, th=0.028):
    rect(slide, x, y, w, th, fill=color)


def new(dark=False):
    s = prs.slides.add_slide(BLANK)
    rect(s, 0, 0, W, H, fill=NAVY if dark else WHITE)
    return s


def source_note(slide, s, y=None):
    text(slide, M, y if y is not None else H - 0.98, W - 2 * M, 0.3, s,
         size=9, color=GREY_LT, italic=True)


# ================================================================ SLIDE 1
def s_hero_title():
    s = new(dark=True)
    pic_cover(s, shot("part9/9.1-executive-dashboard-all-regions.jpg"), 0, 0, W, H)
    rect(s, 0, 0, W, H, fill=NAVY, alpha=0.965)
    rect(s, 0, 0, W, 0.10, fill=TEAL)

    text(s, M, 2.05, W - 2 * M, 0.3, "SALESFORCE PLATFORM · CAPSTONE PROJECT",
         size=12, color=TEAL_LT, bold=True, align=PP_ALIGN.CENTER)
    title(s, M, 2.55, "EQUIPCARE 360", size=66, color=WHITE, align=PP_ALIGN.CENTER)
    rule(s, W / 2 - 0.9, 3.72, 1.8, TEAL_LT)
    text(s, W / 2 - 4.6, 3.98, 9.2, 0.9,
         "Servicing the installed base — a CRM for industrial equipment\n"
         "manufacturers who sell a machine once and maintain it for ten years.",
         size=16, color=RGBColor(0xC2, 0xD4, 0xD9), align=PP_ALIGN.CENTER, spacing=1.35)

    for i, (n, l) in enumerate([("17", "Objects"), ("11", "Flows"), ("20", "Apex classes"),
                                ("6", "LWCs"), ("89", "Tests · 96%")]):
        x = 2.05 + i * 1.86
        text(s, x, 5.35, 1.7, 0.5, n, size=30, font=SERIF, color=WHITE, align=PP_ALIGN.CENTER)
        text(s, x, 5.88, 1.7, 0.3, l, size=10.5, color=TEAL_LT, align=PP_ALIGN.CENTER, caps=True)

    text(s, M, 6.62, 6.0, 0.3, "[ Your name ]  ·  [ Student ID ]  ·  [ Batch ]",
         size=11.5, color=RGBColor(0x8F, 0xA8, 0xB0))
    logo(s, dark=True)
    notes(s, SCRIPT[0])
    return s


# ================================================================ SLIDE 2
def s_problem():
    s = new()
    brackets(s)
    eyebrow(s, M, M, "The problem · why this system exists")
    title(s, M, M + 0.34, "A machine\nsells once.\nThen it has to be\nkept alive for\nten years.", size=33, w=4.45, h=3.0)
    text(s, M, M + 3.42, 4.45, 1.9,
         "For an equipment manufacturer the sale is the small part. Everything that "
         "decides whether the customer stays — uptime, response time, spare parts, the "
         "renewal — happens afterwards, and it happens on systems that were never joined up.",
         size=13, color=GREY, spacing=1.42)

    cards = [
        ("01", "Downtime is the cost that dwarfs everything",
         "Siemens put unscheduled downtime at ~11% of annual revenue across the world's "
         "500 largest companies. MaintainX's 2024 survey puts an average hour of unplanned "
         "downtime near $25,000.",
         "part6/6.6-EQ-1009-critical-health.jpg"),
        ("02", "Nobody can see the installed base",
         "Without data on what is installed where, service teams sell reactively. "
         "Bain-sourced research puts realised installed-base service revenue at only "
         "10–25% of its potential.",
         "part9/9.10-cross-filter-uncovered-machines.jpg"),
        ("03", "Service history lives in four places",
         "Breakdowns in email, visits on paper, contracts in a spreadsheet, parts counted "
         "by hand. The information exists — it is simply not joined to the machine.",
         "part7/7.2-machine-timeline-EQ-1001.jpg"),
        ("04", "The renewal is missed, not lost",
         "Infosys BPM: when an OEM cannot say what is installed where, the buyer goes to "
         "whoever answers first. The contract is not competed away — it is forgotten.",
         "part6/6.5-renewal-opportunity-EQ-1001-60000.jpg"),
    ]
    x0, y0, cw, ch = 5.42, M + 0.18, 3.52, 2.78
    for i, (n, hd, bd, img) in enumerate(cards):
        x = x0 + (i % 2) * (cw + 0.30)
        y = y0 + (i // 2) * (ch + 0.26)
        pic_cover(s, shot(img), x, y, cw, 1.12)
        rect(s, x, y, 0.52, 0.34, fill=TEAL)
        text(s, x, y + 0.045, 0.52, 0.3, n, size=12, font=SERIF, color=WHITE, align=PP_ALIGN.CENTER)
        text(s, x, y + 1.24, cw, 0.5, hd, size=12.5, font=SERIF, color=NAVY, spacing=1.12)
        text(s, x, y + 1.80, cw, 1.0, bd, size=9.8, color=GREY, spacing=1.32)

    source_note(s, "Sources: Siemens, The True Cost of Downtime 2024 · MaintainX, 2024 State of "
                   "Industrial Maintenance · Bain, via industry summary · Infosys BPM. "
                   "Vendor and consulting studies — directional, not audited.")
    logo(s)
    pagenum(s)
    notes(s, SCRIPT[1])
    return s


# ================================================================ SLIDE 3
def s_who():
    s = new()
    rect(s, 0, 0, W, 2.62, fill=NAVY)
    eyebrow(s, M, 0.62, "Who actually has this problem", color=TEAL_LT)
    title(s, M, 0.96, "Six sectors, one operating pattern.", size=32, color=WHITE, h=0.8)
    text(s, M, 1.86, 10.0, 0.6,
         "Every one of these sells a capital asset that then runs for a decade on someone "
         "else's site — and bills for keeping it running.",
         size=13, color=RGBColor(0xA9, 0xC2, 0xC8), spacing=1.3)

    sectors = [
        ("Industrial air\ncompressors", "Continuous-duty assets. An hour down stops the whole plant line."),
        ("CNC machine\ntools", "High-value, precision. Degradation shows in the output before it shows in a fault."),
        ("Pumps &\nmotors", "Thousands of units spread thin across sites. Visibility is the whole problem."),
        ("Diesel\ngensets", "Standby assets. They must work the one day a year they are needed."),
        ("Packaging\nmachinery", "Line-integrated. A single failure idles everything downstream."),
        ("Medical imaging\nequipment", "Contract-heavy and regulated. Every service event has to be evidenced."),
    ]
    cw = (W - 2 * M - 5 * 0.22) / 6
    for i, (nm, bd) in enumerate(sectors):
        x = M + i * (cw + 0.22)
        rect(s, x, 2.18, cw, 0.88, fill=TEAL if i % 2 == 0 else TEAL_LT)
        text(s, x + 0.14, 2.32, cw - 0.28, 0.66, nm, size=12, font=SERIF, color=WHITE,
             align=PP_ALIGN.CENTER, spacing=1.14)
        text(s, x, 3.22, cw, 1.3, bd, size=10, color=GREY, spacing=1.34, align=PP_ALIGN.CENTER)

    rect(s, M, 4.68, W - 2 * M, 0.022, fill=LINE)
    text(s, M, 4.95, 3.1, 0.45, "The shared pattern", size=16, font=SERIF, color=NAVY)
    pattern = [
        ("One asset, long life", "The record that matters is not the order. It is the machine, and it lives for years."),
        ("Many child events", "Readings, visits, parts, cases and contracts all hang off that one asset."),
        ("Money meets field data", "Commercial terms sit beside field data — and not everyone may see both."),
        ("Reactive by default", "Without a system, you learn about the problem when the customer phones."),
    ]
    pw = (W - 2 * M - 3.4 - 3 * 0.26) / 4
    for i, (hd, bd) in enumerate(pattern):
        x = M + 3.4 + i * (pw + 0.26)
        rect(s, x, 4.95, 0.045, 1.5, fill=GREEN)
        text(s, x + 0.2, 4.95, pw - 0.2, 0.4, hd, size=11.5, color=NAVY, bold=True)
        text(s, x + 0.2, 5.33, pw - 0.2, 1.1, bd, size=9.8, color=GREY, spacing=1.32)

    text(s, M, 6.6, W - 2 * M, 0.4,
         "EquipCare 360 is modelled on that pattern — not on a single company.",
         size=13.5, font=SERIF, color=TEAL, italic=True)
    logo(s)
    pagenum(s)
    notes(s, SCRIPT[2])
    return s


# ================================================================ SLIDE 4  (capability wheel)
def s_answer():
    s = new()
    rect(s, 0, 0, W, H, fill=MIST)
    brackets(s)
    eyebrow(s, M, M - 0.18, "The answer")
    title(s, M, M + 0.16, "Six moves. One outcome.", size=32, h=0.6, align=PP_ALIGN.CENTER)

    cx, cy, r = W / 2, 3.86, 1.34
    rect(s, cx - r, cy - r, 2 * r, 2 * r, fill=WHITE, line=TEAL, lw=1.75, shape=MSO_SHAPE.OVAL)
    text(s, cx - 1.1, cy - 0.82, 2.2, 0.26, "ONE MACHINE", size=10.5, color=TEAL,
         bold=True, align=PP_ALIGN.CENTER, caps=True)
    text(s, cx - 1.18, cy - 0.46, 2.36, 1.1, "ITS WHOLE LIFE.\nIN ONE PLACE.",
         size=19, font=SERIF, color=NAVY, align=PP_ALIGN.CENTER, spacing=1.12)

    left = [("01", "Model it once", "17 objects with the machine at the centre; every relationship "
                                    "type chosen for what it means.", TEAL),
            ("02", "Automate declaratively", "11 Flows an administrator can retune \u2014 thresholds, "
                                             "routing, renewals \u2014 with no developer.", TEAL_LT),
            ("03", "Compute in Apex", "20 classes for what Flow cannot reach: health scoring, "
                                      "AMC pricing, repeat-failure detection.", TEAL)]
    right = [("04", "Surface it", "6 Lightning Web Components putting one machine\u2019s whole "
                                  "history on a single screen.", GREEN),
             ("05", "Secure it", "Four layers \u2014 object, field, record and code \u2014 each one "
                                 "asserted by a test.", GREEN_LT),
             ("06", "Measure it", "17 reports and 2 dynamic dashboards that read back what "
                                  "actually happened.", GREEN)]

    rows = [1.86, 3.26, 4.66]
    cw = 4.18
    for i, (n, hd, bd, col) in enumerate(left):
        y = rows[i]
        rect(s, M, y, cw, 1.22, fill=WHITE, line=LINE, lw=0.75)
        rect(s, M + cw - 0.62, y + 0.30, 0.62, 0.62, fill=col, shape=MSO_SHAPE.ROUNDED_RECTANGLE)
        text(s, M + cw - 0.62, y + 0.44, 0.62, 0.32, n, size=13, font=SERIF, color=WHITE,
             align=PP_ALIGN.CENTER)
        text(s, M + 0.22, y + 0.18, cw - 1.0, 0.3, hd, size=13.5, font=SERIF, color=NAVY,
             align=PP_ALIGN.RIGHT)
        text(s, M + 0.22, y + 0.52, cw - 1.0, 0.66, bd, size=9.6, color=GREY,
             align=PP_ALIGN.RIGHT, spacing=1.3)
        rect(s, M + cw, y + 0.60, cx - r - (M + cw), 0.018, fill=LINE)

    rx = W - M - cw
    for i, (n, hd, bd, col) in enumerate(right):
        y = rows[i]
        rect(s, rx, y, cw, 1.22, fill=WHITE, line=LINE, lw=0.75)
        rect(s, rx, y + 0.30, 0.62, 0.62, fill=col, shape=MSO_SHAPE.ROUNDED_RECTANGLE)
        text(s, rx, y + 0.44, 0.62, 0.32, n, size=13, font=SERIF, color=WHITE,
             align=PP_ALIGN.CENTER)
        text(s, rx + 0.78, y + 0.18, cw - 1.0, 0.3, hd, size=13.5, font=SERIF, color=NAVY)
        text(s, rx + 0.78, y + 0.52, cw - 1.0, 0.66, bd, size=9.6, color=GREY, spacing=1.3)
        rect(s, cx + r, y + 0.60, rx - (cx + r), 0.018, fill=LINE)

    text(s, M, 6.44, W - 2 * M, 0.4,
         "Declarative first, coded only where that cannot reach, and proved by opening it.",
         size=12.5, font=SERIF, color=TEAL, italic=True, align=PP_ALIGN.CENTER)
    logo(s); pagenum(s); notes(s, SCRIPT[3])
    return s


# ================================================================ SLIDE 5  (journey path)
def s_how():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "How I built it")
    title(s, M, M + 0.16, "Five passes over the same org.", size=32, h=0.7)
    text(s, M, M + 0.92, 8.6, 0.5,
         "Each pass only started once the one before it could be demonstrated in the org — "
         "not once it had deployed without an error.",
         size=12.5, color=GREY, spacing=1.35)

    steps = [
        ("01", "Model", "12 custom objects, 5 standard, 1 custom metadata type. Relationship "
                        "types argued one at a time.", TEAL),
        ("02", "Configure", "Fields, formulas, roll-ups, 8 validation rules, record types, "
                            "Dynamic Forms, list views.", TEAL_LT),
        ("03", "Automate", "11 Flows, 1 approval process, then Apex only where Flow genuinely "
                           "could not reach.", GREEN),
        ("04", "Secure", "Minimum-access profile, 7 permission sets, OWD Private, sharing rules, "
                         "WITH USER_MODE.", TEAL),
        ("05", "Prove", "89 tests, 17 reports read back against SOQL, every screen opened as the "
                        "user who owns it.", GREEN_LT),
    ]
    y_base = 4.38
    ys = [0.0, -0.62, 0.0, -0.62, 0.0]
    xs = [M + 0.5 + i * 2.44 for i in range(5)]
    for i in range(4):
        rect(s, xs[i] + 0.52, y_base + ys[i] + 0.30, 1.92, 0.022, fill=LINE)
    for i, ((n, hd, bd, col), dy) in enumerate(zip(steps, ys)):
        x, y = xs[i], y_base + dy
        rect(s, x, y, 0.64, 0.64, fill=col, shape=MSO_SHAPE.OVAL)
        text(s, x, y + 0.16, 0.64, 0.34, n, size=14, font=SERIF, color=WHITE,
             align=PP_ALIGN.CENTER)
        rect(s, x + 0.26, y + 0.62, 0.12, 0.18, fill=col, shape=MSO_SHAPE.ISOSCELES_TRIANGLE,
             rot=180)
        text(s, x - 0.52, y - 0.52, 1.7, 0.3, hd, size=14, font=SERIF, color=NAVY,
             align=PP_ALIGN.CENTER)
        text(s, x - 0.72, y + 0.92, 2.12, 1.3, bd, size=9.6, color=GREY,
             align=PP_ALIGN.CENTER, spacing=1.32)

    rect(s, M, 6.30, W - 2 * M, 0.80, fill=TEAL_PL)
    text(s, M + 0.22, 6.44, W - 2 * M - 0.44, 0.56,
         [("The rule that governed all five:  ", {"bold": True, "color": NAVY}),
          ("declarative first. Apex only where Flow genuinely cannot reach — because an admin "
           "should be able to change a threshold without a developer.", {})],
         size=11.5, color=GREY)
    logo(s)
    pagenum(s)
    notes(s, SCRIPT[4])
    return s


# ================================================================ SLIDE 6
def s_datamodel():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Data modelling · the core design decision")
    title(s, M, M + 0.16, "The relationship types are the design.", size=30, h=0.6)

    pic_card(s, shot("part2/step-2.15b-schema-builder-erd-1.jpg"), M, M + 0.98, 7.35, 3.30,
             "Schema Builder — the installed machine at the centre, every other object hanging off it")

    rows = [
        ("Master-Detail", "Machine Reading · Service Visit", TEAL,
         "The child is meaningless without the parent. Delete the machine and the readings "
         "should go with it. Master-Detail also unlocks roll-up summaries, so running cost "
         "totals onto the machine with no code."),
        ("Lookup", "AMC Contract · Case", GREEN,
         "The child has independent commercial value. A signed contract survives the machine "
         "being re-pointed, and you do not delete it because the asset went."),
        ("Junction", "Service Part Usage", AMBER,
         "Two Master-Details — to the visit and to the part. It freezes the cost at the moment "
         "of fitting rather than reading today's price, so last year's profit cannot move."),
    ]
    y = M + 0.98
    for nm, objs, col, bd in rows:
        rect(s, 8.3, y, 0.05, 1.28, fill=col)
        text(s, 8.48, y, 3.9, 0.28, nm, size=14, font=SERIF, color=NAVY)
        text(s, 8.48, y + 0.30, 3.9, 0.24, objs, size=9.6, color=col, bold=True, caps=True)
        text(s, 8.48, y + 0.56, 3.9, 0.9, bd, size=9.7, color=GREY, spacing=1.3)
        y += 1.44

    rect(s, M, 5.82, W - 2 * M, 0.78, fill=MIST)
    bits = [("17", "objects"), ("12", "custom"), ("5", "standard"), ("1", "custom metadata type"),
            ("18", "fields on the machine"), ("8", "validation rules")]
    for i, (n, l) in enumerate(bits):
        x = M + 0.3 + i * 2.00
        text(s, x, 5.98, 1.9, 0.34, n, size=20, font=SERIF, color=TEAL)
        text(s, x, 6.32, 1.9, 0.3, l, size=9.5, color=GREY, caps=True)
    logo(s); pagenum(s); notes(s, SCRIPT[5])
    return s


# ================================================================ SLIDE 7
def s_objects():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Built, not described · the objects in the org")
    title(s, M, M + 0.16, "Twelve custom objects, and the two that are unusual.", size=27, h=0.6)

    cards = [
        ("part2/step-2.0-twelve-custom-objects-list.jpg",
         "All twelve custom objects deployed",
         "Installed Machine, Machine Model, Machine Reading, Service Visit, AMC Contract, "
         "Spare Part, Service Part Usage, Inventory Transaction, Maintenance Plan, Machine "
         "Health, Engineer Skill, Engineer Allocation."),
        ("part2/step-2.12-service-part-usage-junction.jpg",
         "The junction object, proven",
         "Service Part Usage carries two Master-Detail fields — one to Service Visit, one to "
         "Spare Part — which is what makes it a true many-to-many junction."),
        ("part2/step-2.14-machine-threshold-records.jpg",
         "Thresholds in custom metadata",
         "Health-score limits live in Machine_Threshold__mdt, not in Apex. An admin retunes "
         "scoring per machine type without a deployment."),
    ]
    cw = (W - 2 * M - 2 * 0.34) / 3
    for i, (img, hd, bd) in enumerate(cards):
        x = M + i * (cw + 0.34)
        pic_card(s, shot(img), x, M + 0.92, cw, 2.92, None)
        rect(s, x, M + 3.92, 0.42, 0.05, fill=TEAL)
        text(s, x, M + 4.08, cw, 0.34, hd, size=13.5, font=SERIF, color=NAVY)
        text(s, x, M + 4.46, cw, 1.2, bd, size=10, color=GREY, spacing=1.34)
    logo(s); pagenum(s); notes(s, SCRIPT[6])
    return s


# ================================================================ SLIDE 8
def s_fields():
    s = new()
    rect(s, 0, 0, 5.0, H, fill=NAVY)
    eyebrow(s, 0.62, 0.92, "The data layer", color=TEAL_LT, w=4.0)
    title(s, 0.62, 1.28, "Derive it.\nDon’t store it.", size=32, color=WHITE, w=4.0, h=1.5)
    text(s, 0.62, 2.92, 3.8, 2.3,
         "If a formula or a roll-up can produce the value, never give a user a field to type "
         "it into. Derived data cannot drift out of step with the data it came from — and it "
         "cannot be wrong on the morning it matters.",
         size=12.5, color=RGBColor(0xA9, 0xC2, 0xC8), spacing=1.42)
    items = [("Region__c", "Formula — reads through to the account’s state"),
             ("Total_Parts_Cost__c", "Roll-up — sums every child part usage"),
             ("Profit__c", "Formula — sale value minus labour and parts"),
             ("Warranty_Status__c", "Formula — In Warranty / Expired, from a date")]
    y = 4.42
    for nm, bd in items:
        rect(s, 0.62, y + 0.09, 0.10, 0.10, fill=TEAL_LT, shape=MSO_SHAPE.OVAL)
        text(s, 0.86, y, 3.6, 0.26, nm, size=11, font="Consolas", color=WHITE, bold=True)
        text(s, 0.86, y + 0.26, 3.6, 0.26, bd, size=9.5, color=RGBColor(0x8F, 0xA8, 0xB0))
        y += 0.60

    pic_card(s, shot("part2/step-2.6a-installed-machine-fields-top.jpg"), 5.42, 0.92, 3.75, 3.0,
             "18 custom fields on Installed Machine — formulas and roll-ups among them")
    pic_card(s, shot("part3/step-3.1-validation-rule-installed-machine.jpg"), 9.42, 0.92, 3.21, 3.0,
             "One of 8 validation rules, stopping bad data at the door")
    pic_card(s, shot("part5/5.9-validation-rule-machine-code-format.jpg"), 5.42, 4.32, 3.75, 2.46,
             "The rule firing — a machine code that is not EQ-nnnn is refused on save")
    pic_card(s, shot("part2/step-2.2-global-value-sets.jpg"), 9.42, 4.32, 3.21, 2.46,
             "Global value sets — one picklist definition reused across objects")
    logo(s); pagenum(s); notes(s, SCRIPT[7])
    return s


# ================================================================ SLIDE 9
def s_ui():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "The page a user actually opens")
    title(s, M, M + 0.16, "Dynamic Forms, so the page shows what the record needs.", size=26, h=0.6)
    text(s, M, M + 0.86, 11.0, 0.4,
         "Fields are grouped into meaningful sections and shown conditionally, rather than "
         "dumped into one long layout — and the financial section is visible only to those who hold it.",
         size=11.5, color=GREY)

    grid = [("part3/step-3.4a-dynamic-forms-machine-details.jpg", "Dynamic Forms in the Lightning App Builder"),
            ("part3/step-3.3a-record-page-machine-details.jpg", "The machine record page as an engineer sees it"),
            ("part3/step-3.3c-record-page-related-lists.jpg", "Related lists — the whole child history in place"),
            ("part3/step-3.5-listview-machines-at-risk.jpg", "A filtered list view: machines currently at risk")]
    cw = (W - 2 * M - 3 * 0.26) / 4
    for i, (img, cap) in enumerate(grid):
        pic_card(s, shot(img), M + i * (cw + 0.26), M + 1.46, cw, 4.25, cap, cap_h=0.62)
    logo(s); pagenum(s); notes(s, SCRIPT[8])
    return s


# ================================================================ SLIDE 10
def s_flows():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Automation · declarative first")
    title(s, M, M + 0.16, "Eleven Flows, four different kinds.", size=30, h=0.6)

    kinds = [("7", "Record-triggered", "Stamp fields before save, route to a queue, adjust stock, derive part cost"),
             ("2", "Scheduled", "Raise an AMC renewal and a warranty renewal 90 days before expiry"),
             ("1", "Screen", "Log a Breakdown — the call handler front door"),
             ("1", "Subflow", "A shared fault handler, so every Flow logs its errors identically")]
    for i, (n, hd, bd) in enumerate(kinds):
        x = M + i * 3.12
        rect(s, x, M + 0.92, 0.56, 0.56, fill=TEAL if i < 2 else GREEN, shape=MSO_SHAPE.OVAL)
        text(s, x, M + 1.06, 0.56, 0.3, n, size=15, font=SERIF, color=WHITE, align=PP_ALIGN.CENTER)
        text(s, x + 0.72, M + 0.96, 2.2, 0.3, hd, size=13, font=SERIF, color=NAVY)
        text(s, x + 0.72, M + 1.28, 2.2, 0.8, bd, size=9.4, color=GREY, spacing=1.3)

    pic_card(s, shot("part5/5.1-all-eleven-flows-active.jpg"), M, M + 2.32, 4.35, 2.66,
             "All eleven Flows, active in the org")
    pic_card(s, shot("part5/5.12-screen-flow-canvas.jpg"), M + 4.58, M + 2.32, 4.0, 2.66,
             "Log a Breakdown — the screen flow canvas")
    pic_card(s, shot("part5/5.3-flow-sla-escalation-scheduled-paths.jpg"), M + 8.81, M + 2.32, 3.08, 2.66,
             "Scheduled paths driving the 4-hour SLA clock")

    rect(s, M, 6.26, W - 2 * M, 0.82, fill=TEAL_PL)
    text(s, M + 0.22, 6.40, W - 2 * M - 0.44, 0.58,
         [("Why the screen flow is designed that way:  ", {"bold": True, "color": NAVY}),
          ("the caller knows the machine stopped; they do not know whether that is High or "
           "Medium. So the Flow asks what they know and computes the priority they do not.", {})],
         size=11, color=GREY, spacing=1.25)
    logo(s); pagenum(s); notes(s, SCRIPT[9])
    return s


# ================================================================ SLIDE 11
def s_approval():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Approvals · a commercial control, evidenced end to end")
    title(s, M, M + 0.16, "A 12% discount cannot be given quietly.", size=30, h=0.6)
    text(s, M, M + 0.88, 11.4, 0.4,
         "A quote discounted beyond the threshold leaves Draft, enters Needs Review, and waits "
         "for the submitter manager. The four screenshots below are the same quote, in order.",
         size=11.5, color=GREY)

    seq = [("part5/5.5-approval-process-entry-criteria-and-manager-approver.jpg", "01", "The rule", "Entry criteria and the manager as approver"),
           ("part5/5.6-quote-12-percent-submitted-needs-review.jpg", "02", "Submitted", "12% discount — status moves to Needs Review"),
           ("part5/5.7-quote-status-approved.jpg", "03", "Approved", "The manager approves; status advances"),
           ("part5/5.8-approval-history-approved-by-manager.jpg", "04", "Evidenced", "Approval history records who, and when")]
    cw = (W - 2 * M - 3 * 0.28) / 4
    for i, (img, n, hd, cap) in enumerate(seq):
        x = M + i * (cw + 0.28)
        pic_card(s, shot(img), x, M + 1.44, cw, 3.1, None)
        rect(s, x, M + 1.44, 0.46, 0.32, fill=TEAL)
        text(s, x, M + 1.47, 0.46, 0.28, n, size=11, font=SERIF, color=WHITE, align=PP_ALIGN.CENTER)
        text(s, x, M + 4.64, cw, 0.3, hd, size=13, font=SERIF, color=NAVY)
        text(s, x, M + 4.98, cw, 0.7, cap, size=9.6, color=GREY, spacing=1.3)
    logo(s); pagenum(s); notes(s, SCRIPT[10])
    return s


# ================================================================ SLIDE 12
def s_apex_arch():
    s = new()
    rect(s, 0, 0, W, H, fill=MIST)
    brackets(s)
    eyebrow(s, M, M - 0.18, "Apex architecture")
    title(s, M, M + 0.16, "The trigger is one line. Everything else is reusable.", size=28, h=0.6)

    layers = [("CaseTrigger", "one line — new CaseTriggerHandler().run()", NAVY),
              ("CaseTriggerHandler", "decides WHICH records matter, then hands them on", TEAL),
              ("MachineFailureService", "does the work — and does not know a trigger called it", TEAL_LT),
              ("MaintenanceBatch", "calls the SAME service nightly. Not a second copy.", GREEN)]
    y = M + 1.0
    for i, (nm, bd, col) in enumerate(layers):
        rect(s, M, y, 5.2, 0.74, fill=WHITE, line=LINE, lw=0.75)
        rect(s, M, y, 0.07, 0.74, fill=col)
        text(s, M + 0.28, y + 0.12, 4.7, 0.3, nm, size=13, font="Consolas", color=NAVY, bold=True)
        text(s, M + 0.28, y + 0.42, 4.7, 0.26, bd, size=9.6, color=GREY)
        if i < 3:
            rect(s, M + 2.5, y + 0.78, 0.22, 0.20, fill=col,
                 shape=MSO_SHAPE.ISOSCELES_TRIANGLE, rot=180)
        y += 0.96

    boxes = [("Bulkified, and tested as such",
              "No SOQL in a loop, no DML in a loop. A test prices 200 machines in one "
              "transaction and asserts it stays inside governor limits."),
             ("Two safeguards in the base class",
              "A recursion guard so an update cannot re-enter its own handler, and a bypass — "
              "settable in code or by custom permission — so a data load does not re-run "
              "automation over rows that are already correct."),
             ("One deliberate exception",
              "Every class is with sharing except SystemAccess, which exists so the two "
              "places that must write a record the user cannot see sit in one auditable class.")]
    yy = M + 1.0
    for hd, bd in boxes:
        rect(s, 6.3, yy, 6.3, 1.12, fill=WHITE, line=LINE, lw=0.75)
        rect(s, 6.3, yy, 0.07, 1.12, fill=GREEN)
        text(s, 6.56, yy + 0.16, 5.9, 0.3, hd, size=12.5, font=SERIF, color=NAVY)
        text(s, 6.56, yy + 0.46, 5.9, 0.62, bd, size=9.4, color=GREY, spacing=1.26)
        yy += 1.24

    pic_card(s, shot("part6/6.3-apex-triggers.jpg"), 6.3, 5.52, 3.05, 1.32, None)
    pic_card(s, shot("part6/6.4-scheduled-jobs-nightly-0100-IST.jpg"), 9.55, 5.52, 3.05, 1.32, None)
    text(s, 6.3, 6.94, 5.0, 0.3,
         "Three triggers, one per object · nightly batch at 01:00 IST",
         size=9.5, color=GREY_LT)
    logo(s); pagenum(s); notes(s, SCRIPT[11])
    return s


# ================================================================ SLIDE 13
def s_apex_proof():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Apex, proven in the org")
    title(s, M, M + 0.16, "The nightly batch runs, and three things happen.", size=29, h=0.6)
    text(s, M, M + 0.88, 11.4, 0.4,
         "These are not unit tests. This is the batch having run against real data overnight, "
         "and the records it produced.",
         size=11.5, color=GREY)

    items = [("part6/6.9-apex-jobs-batch-completed.jpg", "The batch completes",
              "MaintenanceBatch finishes clean in Apex Jobs — the scheduled 01:00 run."),
             ("part6/6.5-renewal-opportunity-EQ-1001-60000.jpg", "A renewal is priced",
              "AMCPricingService values the renewal Opportunity for EQ-1001 at 60,000."),
             ("part6/6.6-EQ-1009-critical-health.jpg", "A machine is scored critical",
              "MachineHealthService drops EQ-1009 to Critical from its sensor readings."),
             ("part6/6.7-quality-review-case-EQ-1007.jpg", "A Quality Review is raised",
              "MachineFailureService sees a third failure in 90 days on EQ-1007 and raises a case.")]
    cw = (W - 2 * M - 3 * 0.26) / 4
    for i, (img, hd, bd) in enumerate(items):
        x = M + i * (cw + 0.26)
        pic_card(s, shot(img), x, M + 1.42, cw, 3.2, None)
        text(s, x, M + 4.74, cw, 0.3, hd, size=13, font=SERIF, color=NAVY)
        text(s, x, M + 5.08, cw, 0.9, bd, size=9.7, color=GREY, spacing=1.3)
    logo(s); pagenum(s); notes(s, SCRIPT[12])
    return s


# ================================================================ SLIDE 14
def s_lwc():
    s = new()
    rect(s, 0, 0, W, 1.92, fill=NAVY)
    eyebrow(s, M, 0.52, "Lightning Web Components", color=TEAL_LT)
    title(s, M, 0.84, "Six components. One question.", size=30, color=WHITE, h=0.6)
    text(s, M + 7.4, 0.92, 5.2, 0.9,
         "What has happened to this machine? Every component is that question asked by a "
         "different person: a dispatcher, an engineer, a storekeeper.",
         size=11.5, color=RGBColor(0xA9, 0xC2, 0xC8), spacing=1.35)

    row1 = [("part7/7.2-machine-timeline-EQ-1001.jpg", "Machine Timeline",
             "Visits, cases, readings and contract events for one machine, as a single ordered history."),
            ("part7/7.3-machine-health-healthy.jpg", "Machine Health",
             "A live score computed from sensor readings against the custom-metadata thresholds."),
            ("part7/7.4-simulate-abnormal-critical.jpg", "The same, simulated critical",
             "After an abnormal reading is simulated the score falls and the component recolours."),
            ("part7/7.5-engineer-assignment-board-ranked.jpg", "Engineer Assignment",
             "Ranks engineers on skill match and current workload, so a dispatcher sees who to send and why.")]
    row2 = [("part7/7.6-spare-parts-inventory.jpg", "Spare Parts Inventory",
             "Stock on hand across the store, reading the same inventory the Flows adjust."),
            ("part7/7.7-low-stock-filter.jpg", "The low-stock filter",
             "Filtered to what is about to run out, which is the only view a storekeeper needs."),
            ("part7/7.12-utility-scanner-opens-EQ-1001.jpg", "Machine Scanner",
             "In the utility bar, so a machine can be opened from anywhere in the app."),
            ("part7/7.1-record-page-tabs-and-qr.jpg", "Machine QR Code",
             "A scannable code on the record, for the engineer standing in front of the asset.")]
    cw = (W - 2 * M - 3 * 0.26) / 4
    for r, row in enumerate([row1, row2]):
        ytop = 2.12 + r * 2.52
        for i, (img, hd, bd) in enumerate(row):
            x = M + i * (cw + 0.26)
            pic_card(s, shot(img), x, ytop, cw, 1.56, None)
            text(s, x, ytop + 1.62, cw, 0.28, hd, size=11.5, font=SERIF, color=NAVY)
            text(s, x, ytop + 1.90, cw, 0.58, bd, size=8.8, color=GREY, spacing=1.24)
    logo(s); pagenum(s); notes(s, SCRIPT[13])
    return s


# ================================================================ SLIDE 15
def s_security():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Security model · four layers, narrowing down")
    title(s, M, M + 0.16, "An engineer can see the machine. Not what it cost.", size=28, h=0.6)

    layers = [("01", "Object", "Can you see this object at all? Seven permission sets on a "
                               "minimum-access profile. No profile was cloned.", TEAL),
              ("02", "Field", "You can see the machine — but can you see Sale_Value__c? "
                              "An engineer cannot. FLS decides.", TEAL_LT),
              ("03", "Record", "WHICH machines? OWD is Private on anything carrying money; "
                               "three sharing rules open it back up by region.", GREEN),
              ("04", "Code", "Apex runs in system mode and ignores all three above. "
                             "My queries use WITH USER_MODE.", GREEN_LT)]
    for i, (n, hd, bd, col) in enumerate(layers):
        y = M + 0.92 + i * 1.00
        inset = i * 0.26
        rect(s, M + inset, y, 5.6 - inset, 0.88, fill=WHITE, line=LINE, lw=0.75)
        rect(s, M + inset, y, 0.065, 0.88, fill=col)
        text(s, M + inset + 0.26, y + 0.10, 0.6, 0.3, n, size=15, font=SERIF, color=col)
        text(s, M + inset + 0.86, y + 0.12, 1.5, 0.3, hd, size=14, font=SERIF, color=NAVY)
        text(s, M + inset + 0.86, y + 0.44, 4.2 - inset, 0.42, bd, size=9.4, color=GREY, spacing=1.26)

    grid = [("part8/8.2-engineer-machine-financials-hidden.jpg", "Engineer: financials hidden"),
            ("part8/8.4-engineer-no-amc-access.jpg", "Engineer: no AMC access at all"),
            ("part8/8.10-karan-malhotra-no-access-to-amc.jpg", "Service manager: still no AMC"),
            ("part8/8.7-ananya-rao-reads-amc-contract.jpg", "Sales: reads the contract"),
            ("part8/8.13-divya-menon-no-access-to-EQ-1001.jpg", "Inventory: no machine access"),
            ("part8/8.14-rohan-gupta-reads-EQ-1001-no-edit.jpg", "Executive: read, never edit")]
    cw = (6.3 - 2 * 0.22) / 3
    for i, (img, cap) in enumerate(grid):
        x = 6.3 + (i % 3) * (cw + 0.22)
        y = M + 0.96 + (i // 3) * 2.18
        pic_card(s, shot(img), x, y, cw, 1.96, cap, cap_h=0.5)

    rect(s, M, 5.80, 5.6, 1.14, fill=TEAL_PL)
    text(s, M + 0.24, 5.92, 5.12, 0.3, "What writing the tests found", size=12.5,
         font=SERIF, color=NAVY)
    text(s, M + 0.24, 6.24, 5.12, 0.62,
         "The sales executive could not read Annual_Fee__c — the exact number they price a "
         "renewal from. A real over-restriction, surfaced by a negative assertion rather than "
         "by a user complaining.", size=9.8, color=GREY, spacing=1.3)
    logo(s); pagenum(s); notes(s, SCRIPT[14])
    return s


# ================================================================ SLIDE 16
def s_reports():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "Reporting · 17 reports, 2 dynamic dashboards")
    title(s, M, M + 0.16, "The report that answers what a filter cannot.", size=29, h=0.6)

    cards = [("part9/9.1-executive-dashboard-all-regions.jpg", "Executive dashboard",
              "Dynamic — it runs as whoever opens it, so each person sees their own data "
              "through their own sharing rules."),
             ("part9/9.6-matrix-report-region-by-priority.jpg", "Matrix report",
              "Region down, priority across. One glance says whether a region generates "
              "emergencies or routine work."),
             ("part9/9.8-joined-report-two-blocks-side-by-side.jpg", "Joined report",
              "Cases and visits side by side on the same machine — three objects no single "
              "report type spans."),
             ("part9/9.10-cross-filter-uncovered-machines.jpg", "Cross filter",
              "Machines WITHOUT an AMC contract. You cannot filter on the absence of a related "
              "record; this is the only way to ask.")]
    cw = (W - 2 * M - 3 * 0.26) / 4
    for i, (img, hd, bd) in enumerate(cards):
        x = M + i * (cw + 0.26)
        pic_card(s, shot(img), x, M + 0.92, cw, 3.0, None)
        rect(s, x, M + 4.02, 0.42, 0.05, fill=TEAL if i < 2 else GREEN)
        text(s, x, M + 4.18, cw, 0.3, hd, size=13, font=SERIF, color=NAVY)
        text(s, x, M + 4.52, cw, 1.0, bd, size=9.6, color=GREY, spacing=1.3)

    rect(s, M, 6.26, W - 2 * M, 0.82, fill=NAVY)
    text(s, M + 0.26, 6.40, W - 2 * M - 0.52, 0.58,
         [("10 of 20 machines carry no AMC contract.  ", {"bold": True, "color": WHITE}),
          ("Checked against a SOQL count rather than taken on trust. That list is a renewal "
           "pipeline nobody has called — the system justifying itself in one report.",
           {"color": RGBColor(0xA9, 0xC2, 0xC8)})],
         size=11.5, spacing=1.25)
    logo(s); pagenum(s); notes(s, SCRIPT[15])
    return s


# ================================================================ SLIDE 17
def s_testing():
    s = new()
    rect(s, 0, 0, W, H, fill=MIST)
    brackets(s)
    eyebrow(s, M, M - 0.18, "Testing · behaviour, not percentage")
    title(s, M, M + 0.16, "Eighty-nine tests. The number is the least interesting part.", size=27, h=0.6)

    pic_card(s, shot("part10/10.1-org-code-coverage-96-percent.jpg"), M, M + 1.0, 5.6, 2.5,
             "Org-wide code coverage: 96%, against a required 85%")
    pic_card(s, shot("part10/10.2-security-tests-all-classes-passed.jpg"), M, M + 3.74, 5.6, 2.5,
             "RunLocalTests — every class passing, including the security assertions")

    kinds = [("Behaviour tests", "Assert what the code should DO — that a third failure in 90 days "
                                 "raises a Quality Review, that Type wins over whatever RecordTypeId arrives."),
             ("Bulk tests", "200 records in one transaction, asserting the work stays inside governor "
                            "limits. 'It works for one record' is not the same as 'it works'."),
             ("Negative security tests", "System.runAs each persona and assert what they CANNOT read. "
                                         "A positive-only suite can never catch an over-grant."),
             ("Regression tests", "One test exists purely because I got it wrong: the platform fills "
                                  "RecordTypeId with the user's default before a before-insert trigger runs.")]
    yy = M + 1.0
    for hd, bd in kinds:
        rect(s, 6.6, yy, 6.0, 1.04, fill=WHITE, line=LINE, lw=0.75)
        rect(s, 6.6, yy, 0.065, 1.04, fill=TEAL)
        text(s, 6.86, yy + 0.16, 5.6, 0.3, hd, size=12.5, font=SERIF, color=NAVY)
        text(s, 6.86, yy + 0.42, 5.6, 0.56, bd, size=9.2, color=GREY, spacing=1.24)
        yy += 1.14

    for i, (n, l) in enumerate([("89", "tests"), ("15", "test classes"), ("100%", "passing"), ("96%", "coverage")]):
        x = 6.6 + i * 1.52
        text(s, x, 6.34, 1.5, 0.36, n, size=21, font=SERIF, color=TEAL)
        text(s, x, 6.70, 1.5, 0.26, l, size=9, color=GREY, caps=True)
    logo(s); pagenum(s); notes(s, SCRIPT[16])
    return s


# ================================================================ SLIDE 18
def s_defects():
    s = new(dark=True)
    rect(s, 0, 0, W, H, fill=NAVY)
    brackets(s, color=TEAL_LT)
    eyebrow(s, M, M - 0.18, "What went wrong", color=TEAL_LT)
    title(s, M, M + 0.16, "Deploying a component is not the same\nas exercising it.",
          size=30, color=WHITE, h=1.3)

    rows = [("An approval process that could never fire",
             "Its entry criteria could not be met by any record the system actually created.",
             "Opened the record and looked at it"),
            ("Four of seven SLA breaches were false",
             "The escalation Flow fired on every case with a machine — preventive work included.",
             "Asked whether record types were earning their place"),
            ("A report returning zero rows, silently",
             "A default time-frame filter the platform added and never mentioned.",
             "Compared the report against a SOQL count"),
            ("A cross filter thrown away on deploy",
             "It deployed successfully; the platform dropped the filter and returned 20 rows, not 10.",
             "Read the metadata back out of the org")]
    y = M + 1.68
    for hd, bd, how in rows:
        rect(s, M, y, 11.9, 0.88, fill=NAVY_2)
        rect(s, M, y, 0.06, 0.88, fill=AMBER)
        text(s, M + 0.26, y + 0.12, 6.4, 0.3, hd, size=13, font=SERIF, color=WHITE)
        text(s, M + 0.26, y + 0.44, 6.4, 0.40, bd, size=9.3,
             color=RGBColor(0x9F, 0xB6, 0xBD), spacing=1.26)
        text(s, M + 7.1, y + 0.18, 1.3, 0.3, "FOUND BY", size=8.5, color=TEAL_LT, bold=True)
        text(s, M + 8.3, y + 0.14, 3.4, 0.6, how, size=10.5, color=TEAL_LT, spacing=1.26)
        y += 1.02

    rect(s, M, 6.26, 11.9, 0.54, fill=AMBER)
    text(s, M + 0.26, 6.38, 11.4, 0.32,
         "Every one deployed without an error. Not one was found by a test.",
         size=12, color=RGBColor(0x2B, 0x17, 0x03), bold=True)
    logo(s, dark=True); pagenum(s, dark=True); notes(s, SCRIPT[17])
    return s


# ================================================================ SLIDE 19
def s_impact():
    s = new()
    brackets(s)
    eyebrow(s, M, M - 0.18, "What it changes for the sectors on slide 03")
    title(s, M, M + 0.16, "Reductions on one side. Improvements on the other.", size=28, h=0.6)

    rect(s, 5.72, 1.92, 1.9, 4.08, fill=TEAL, shape=MSO_SHAPE.DOWN_ARROW)
    text(s, 5.42, 1.42, 2.5, 0.4, "REDUCTIONS", size=14, font=SERIF, color=TEAL,
         align=PP_ALIGN.CENTER)
    rect(s, 7.86, 1.92, 1.9, 4.08, fill=GREEN, shape=MSO_SHAPE.UP_ARROW)
    text(s, 7.56, 1.42, 2.5, 0.4, "IMPROVEMENTS", size=14, font=SERIF, color=GREEN,
         align=PP_ALIGN.CENTER)

    red = ["Unplanned downtime — a falling health score raises the case before the machine stops",
           "Mean time to repair — the engineer arrives knowing the history and carrying the part",
           "Wrong-engineer dispatches — ranked on skill match and workload, not on who answers",
           "Stock-outs discovered mid-repair — inventory moves with every part fitted",
           "Silent contract lapses — a renewal is raised 90 days out, automatically"]
    imp = ["Visibility of the installed base — one machine, its whole life, on one screen",
           "Contract attach rate — the uncovered-machine report is a call list, not a mystery",
           "First-time fix rate — repeat failures are flagged and investigated, not re-patched",
           "Cost truth per machine — parts frozen at the price actually paid",
           "Auditability — field history, approval history and SLA evidence all retained"]
    y = 1.98
    for t in red:
        rect(s, M + 0.02, y + 0.08, 0.1, 0.1, fill=TEAL, shape=MSO_SHAPE.OVAL)
        text(s, M + 0.28, y, 4.9, 0.74, t, size=10.2, color=GREY, spacing=1.3)
        y += 0.86
    y = 1.98
    for t in imp:
        rect(s, 9.98, y + 0.08, 0.1, 0.1, fill=GREEN, shape=MSO_SHAPE.OVAL)
        text(s, 10.24, y, 2.38, 0.74, t, size=10.2, color=GREY, spacing=1.3)
        y += 0.86

    rect(s, M, 6.26, W - 2 * M, 0.54, fill=MIST)
    text(s, M + 0.22, 6.38, W - 2 * M - 0.44, 0.32,
         [("Scope honesty:  ", {"bold": True, "color": NAVY}),
          ("effects this build is designed to produce in a 20-machine Developer Edition org "
           "— not measured outcomes at a customer.", {})],
         size=10.5, color=GREY)
    logo(s); pagenum(s); notes(s, SCRIPT[18])
    return s


# ================================================================ SLIDE 20
def s_close():
    s = new(dark=True)
    pic_cover(s, shot("part7/7.2-machine-timeline-EQ-1001.jpg"), 0, 0, W, H)
    rect(s, 0, 0, W, H, fill=NAVY, alpha=0.988)
    rect(s, 0, H - 0.10, W, 0.10, fill=TEAL)

    title(s, M, 1.55, "One machine.\nIts whole life.\nIn one place.", size=46, color=WHITE,
          w=7.0, h=3.0)
    rule(s, M, 4.62, 1.6, TEAL_LT)
    text(s, M, 4.92, 6.6, 1.0,
         "Built declaratively first, coded only where that could not reach, secured in four "
         "layers, and checked by opening it rather than by trusting the deploy log.",
         size=13, color=RGBColor(0xA9, 0xC2, 0xC8), spacing=1.4)

    stats = [("17", "objects + 1 CMT"), ("11", "Flows"), ("20", "Apex classes"),
             ("6", "LWCs"), ("17", "reports"), ("89", "tests · 96%"), ("4", "defects fixed")]
    for i, (n, l) in enumerate(stats):
        y = 1.60 + i * 0.70
        text(s, 8.5, y, 1.2, 0.42, n, size=24, font=SERIF, color=WHITE, align=PP_ALIGN.RIGHT)
        text(s, 9.85, y + 0.10, 2.8, 0.3, l, size=10.5, color=TEAL_LT, caps=True)

    text(s, M, 6.42, 7.0, 0.4, "Questions?", size=17, font=SERIF, color=TEAL_LT)
    logo(s, dark=True)
    notes(s, SCRIPT[19])
    return s


# ================================================================ THE SCRIPT
SCRIPT = [
# 01 title
"""TIMING 0:00-0:40

"Good morning. I'm [name], and I built EquipCare 360 - a Salesforce CRM for industrial
equipment manufacturers.

The thing that makes this domain interesting is that the sale is the small part. A compressor
or a CNC machine sells once. It then runs on a customer's factory floor for ten years, and in
those ten years it gets serviced, it breaks down, it consumes spare parts, and it carries a
maintenance contract that has to be renewed. All of the money, and all of the risk, is after
the sale.

So this system is not about selling machines. It is about keeping them alive, and knowing what
each one has cost you.

I'll take you through the business problem, the data model, the automation, the security
model, and then the four real defects I found and fixed. Everything you'll see is screenshots
from my own org - nothing here is a mock-up."

DELIVERY: don't read the five numbers at the bottom. They're there so the evaluator can see
the scale while you talk.""",

# 02 problem
"""TIMING 0:40-1:50

"Here is the problem, and I want to ground it in what the industry actually reports rather
than in a story I made up.

First - downtime is the cost that dwarfs everything else. Siemens' 2024 downtime study puts
unscheduled downtime at around eleven percent of annual revenue across the world's five hundred
largest companies. MaintainX's 2024 maintenance survey puts an average hour of unplanned
downtime near twenty-five thousand dollars. The exact figure varies enormously by sector, and
these are vendor studies, so I'd treat them as directional - but the order of magnitude is not
in dispute.

Second - manufacturers cannot see their own installed base. Research summarised from Bain puts
realised service revenue from the installed base at only ten to twenty-five percent of its
potential. Not because the work isn't wanted, but because nobody knows what is installed where.

Third - the service history is scattered. Breakdowns in email, visits on paper, contracts in a
spreadsheet, parts counted by hand.

And fourth, which follows from the others - the renewal is missed rather than lost. Infosys
BPM make this point well: when an OEM cannot say what is installed where, the customer calls
whoever answers first. The contract isn't competed away. It's forgotten.

Those four are the problem EquipCare 360 is built against."

IF ASKED "are those figures audited?" - "No. They're vendor and consulting studies and I've
labelled them as such on the slide. I'm using them for order of magnitude, not precision."

""",

# 03 who
"""TIMING 1:50-2:45

"I want to be specific about who has this problem, because 'manufacturing' is too broad to
design for.

Six sectors share one operating pattern. Industrial air compressors - continuous duty, so an
hour down stops the plant. CNC machine tools - high value and precision, where degradation
shows up in the output before it shows up as a fault. Pumps and motors - thousands of low-value
units spread thin across sites, where visibility IS the whole problem. Diesel gensets - standby
assets that must work the one day a year they're needed. Packaging machinery - line-integrated,
so one failure idles everything downstream. And medical imaging - contract-heavy and regulated,
where every service event has to be evidenced.

The pattern they share is four things. One asset with a long life, so the record that matters
is the machine and not the order. Many child events hanging off it - readings, visits, parts,
cases, contracts. Money and safety data mixed together, so not everyone may see everything.
And reactive by default - without a system you find out when the customer phones.

I modelled EquipCare 360 on that pattern, not on a single company. That's deliberate: a model
built for one customer's quirks doesn't survive the second customer."

""",

# 04 answer
"""TIMING 2:45-3:30

"So here's the answer, in six parts.

Model it once - seventeen objects with the installed machine at the centre, and every
relationship type chosen because of what it means, not because it was convenient.

Automate declaratively - eleven Flows, which an administrator can retune without a developer.

Compute in Apex - twenty classes for the things Flow genuinely can't do: health scoring across
readings, AMC pricing, repeat-failure detection.

Surface it - six Lightning Web Components that put one machine's whole history on one screen.

Secure it - four layers, object, field, record and code, each one tested.

Measure it - seventeen reports and two dynamic dashboards that read back what actually
happened, rather than what I believed I'd built.

The middle of that diagram is the one sentence I'd want remembered: one machine, its whole
life, in one place."

DELIVERY: this is the slide to pause on. Go round the wheel in order, one sentence each.""",

# 05 how
"""TIMING 3:30-4:10

"Briefly, how I actually built it - five passes over the same org.

Model, configure, automate, secure, prove.

The rule I held to was that each pass only began once the one before it could be DEMONSTRATED
in the org. Not once it had deployed without an error - because, as I'll show you at the end,
four separate things in this project deployed perfectly and were still wrong.

And one rule governed all five: declarative first. Apex only where Flow genuinely cannot reach.
The reason isn't purity, it's maintenance - if the business wants the SLA changed from four
hours to three, an admin should open Flow Builder and change a number. That shouldn't need me."

""",

# 06 data model
"""TIMING 4:10-5:10  [LONGEST SLIDE - take your time]

"The data model. Seventeen objects, twelve of them custom. But the object count isn't the
design decision - the RELATIONSHIP TYPES are.

Machine Reading and Service Visit are Master-Detail to the machine. A sensor reading has no
meaning on its own; delete the machine and the readings should go with it. Master-Detail also
gives me roll-up summary fields, so the machine's total running cost maintains itself with no
Apex at all.

AMC Contract and Case are Lookups, not Master-Details. A contract is a commercial document with
its own life. It survives the machine being re-pointed, and legally you don't delete a signed
contract because the asset went.

If I had to give that distinction in one line: Master-Detail when the child is meaningless
alone, Lookup when it has independent value.

And Service Part Usage is a junction object - two Master-Details, one to the visit and one to
the part. It also stores the cost AT THE TIME the part was fitted, rather than looking up
today's price. That matters: if I'd used a lookup, last year's profit figures would silently
change every time a price was updated."

IF ASKED "why not a formula for the cost?" - "Because a formula recalculates. Historic cost has
to be frozen."
IF ASKED "how many Master-Details per object?" - "Two. Which is exactly why a junction object
works - it spends both."
""",

# 07 objects
"""TIMING 5:10-5:45

"These are the objects in the org - not a diagram, the actual setup pages.

Twelve custom objects on the left. The two worth pointing at are the middle and the right.

The middle one proves the junction: Service Part Usage carries two Master-Detail fields, one to
Service Visit and one to Spare Part. That's what makes it a genuine many-to-many junction
rather than just an object with two lookups on it.

The right one is custom metadata. The health-score thresholds - what counts as a normal
temperature or vibration for each machine type - live in Machine_Threshold__mdt, not hard-coded
in Apex. So an administrator can retune the scoring for a new machine type without a
deployment, and the thresholds move between orgs with the metadata rather than as data."

IF ASKED "custom metadata vs custom settings?" - "Custom metadata deploys with the org and is
queryable in Apex without counting against SOQL limits. Custom settings are closer to data."
""",

# 08 fields
"""TIMING 5:45-6:25

"The field layer, and one rule: derive it, don't store it.

If a formula or a roll-up can produce the value, never give a user a field to type it into.
Derived data cannot drift out of step with the data it came from.

Region is a formula field reading through to the account's state - so it can never disagree
with the account. One useful side effect: a report can GROUP BY a formula field even though
SOQL cannot, and my regional demand report does exactly that.

Total Parts Cost is a roll-up summary, so the machine's running cost maintains itself with zero
Apex. Profit is a formula - sale value minus labour minus parts. Warranty Status is computed
from a date, so it's correct on the morning it expires without anything having to run.

And eight validation rules stop bad data at the door. The bottom-left screenshot is one firing:
a machine code that isn't EQ followed by four digits is simply refused on save."

IF ASKED "formula vs roll-up?" - "Formula works across fields on one record or up to a parent.
Roll-up aggregates down from children and requires Master-Detail."
""",

# 09 ui
"""TIMING 6:25-6:55

"This is the page a user actually opens.

I used Dynamic Forms rather than a classic page layout, so fields are grouped into meaningful
sections and shown conditionally. The financial section is a section, which means it can be
hidden from the people who shouldn't see it - that ties directly into the security model in a
few slides.

The related lists give the machine's child history in place - its visits, its readings, its
cases, its contracts.

And the last one is a list view I use constantly in the demo: machines currently at risk,
filtered on the health score the nightly batch writes."

""",

# 10 flows
"""TIMING 6:55-7:50

"Automation. Eleven Flows, and I want to show they're four genuinely different kinds, not
eleven of the same thing.

Seven record-triggered - stamping fields before save, routing a case to the Unassigned queue,
adjusting stock when a part is fitted, deriving the part cost.

Two scheduled - raising an AMC renewal and a warranty renewal ninety days before expiry. That's
the one that directly attacks the 'renewal is forgotten' problem from slide two.

One screen flow - Log a Breakdown, which is the call handler's front door.

And one subflow - a shared fault handler, so every Flow logs its errors the same way instead of
each one reinventing it.

The screen flow is the design decision I'd defend hardest. The person on the phone knows the
machine has stopped. They do NOT know whether that's a High or a Medium priority. So the flow
asks them what they know - the symptom and how bad it is - and computes the priority they
don't. You should never ask a user for a value they're not qualified to give."

IF ASKED "before-save flow or before-trigger?" - "Before-save Flow runs before before-triggers
and is faster, so field stamping is in Flow and record-selection logic is in the trigger."
""",

# 11 approval
"""TIMING 7:50-8:20

"One approval process, and I'm showing it as a sequence because an approval that's only been
configured isn't evidence - an approval that's been RUN is.

Left to right: the rule, with its entry criteria and the submitter's manager as approver. Then
a quote with a twelve percent discount submitted, moving from Draft to Needs Review. Then the
manager approving it. Then the approval history, which records who approved it and when.

The business point is that a discount beyond the threshold can't be given quietly. The control
isn't a policy document - it's structural, and it leaves an audit trail.

This is also one of the four defects I'll come to: the first version of this approval process
could never fire, because its entry criteria couldn't be met by any record the system actually
created. It deployed perfectly."

""",

# 12 apex arch
"""TIMING 8:20-9:05

"The Apex. Three layers: trigger, handler, service.

The trigger is literally one line - it news up a handler and calls run. There are three
triggers, one per object. The reason is order of execution: Salesforce gives no guarantee about
which of two triggers on the same object runs first, so having exactly one means never needing
that guarantee.

The handler decides WHICH records are interesting - for instance, which of these new cases are
breakdowns with a machine attached - and hands that set to a service.

The service does the work, and critically it does not know a trigger called it. Which is why
the nightly batch can call the same method. The nightly run is not a second implementation of
anything.

Two safeguards sit in the base class. A recursion guard, so a handler that updates its own
record can't re-enter itself. And a bypass - settable in code or by custom permission - so a
bulk data load doesn't re-run automation over rows that are already correct.

And one deliberate exception to 'with sharing': a small class called SystemAccess. It exists so
that the two places that genuinely must write a record the running user can't see are in one
small, obvious, auditable class - rather than marking a service 'without sharing' and forgetting
why."

IF ASKED "what are governor limits?" - "Salesforce is multi-tenant; one database serves every
customer. Each transaction gets a fixed ration - 100 SOQL, 150 DML. They stop one tenant
starving another."
""",

# 13 apex proof
"""TIMING 9:05-9:40

"And this is that Apex having actually run - not unit tests, the batch against real data
overnight.

The batch completes cleanly in Apex Jobs. AMCPricingService has priced the renewal opportunity
for machine EQ-1001 at sixty thousand. MachineHealthService has dropped EQ-1009 to Critical
based on its sensor readings against the custom-metadata thresholds. And MachineFailureService
has seen a third failure in ninety days on EQ-1007 and raised a Quality Review case for it.

That last one is the repeat-failure rule, and it's the one with real business value: a machine
that keeps failing isn't a maintenance problem, it's a quality problem, and it needs
investigating rather than repairing again."

""",

# 14 lwc
"""TIMING 9:40-10:20

"Six Lightning Web Components. Every one of them is the same question asked by a different
person.

Machine Timeline is the one I'd demo. It pulls service visits, cases, readings and contract
events for one machine and shows them as a single ordered history. That's the question the
whole system exists to answer - and notice it only works because of the relationships on the
data model slide.

Machine Health shows the live score, and the second screenshot is the same component after I
simulate an abnormal reading - the score falls and the component recolours. That's my demo
button.

Engineer Assignment is the one with real logic behind it: it scores every engineer on skill
match and current workload and ranks them, so a dispatcher sees who to send and WHY.

Spare Parts with its low-stock filter is the storekeeper's view, reading the same inventory the
Flows adjust. And the scanner sits in the utility bar so a machine can be opened from anywhere
in the app.

The controllers behind these are deliberately thin - take arguments, call a service, return a
wrapper. No business rule in a controller, because if a rule lived there the batch job couldn't
reuse it."

""",

# 15 security
"""TIMING 10:20-11:10

"Security, in four layers, narrowing down. This is the diagram I'd draw in an interview.

Object level - can you see this object at all. Seven permission sets on a minimum-access
profile. I cloned no profiles, which is the modern practice, because permission sets stack and
profiles don't.

Field level - you can see the machine, but can you see Sale_Value__c? A service engineer
cannot. They need to fix the machine; they don't need to know what the customer paid for it.

Record level - org-wide defaults are Private on anything with money or commercial terms on it,
and three sharing rules open it back up selectively. Engineers get the machines in their region.

And then code. This is the layer people forget. Apex runs in system mode by default, so a plain
SOQL query ignores all three layers above it. My queries use WITH USER_MODE.

The six screenshots on the right are me logged in as each persona, proving it. Engineer -
financials hidden, no AMC access. Service manager - still no AMC. Sales - reads the contract.
Inventory - no machine access. Executive - read, never edit.

And writing those tests found a real mistake, which is the box at the bottom left. My sales
executive could NOT read the annual fee on a contract - the exact number they price a renewal
from. That's an over-restriction, and it was surfaced by a negative assertion, not by a user
complaining."

IF ASKED "profile vs permission set?" - "A profile is one per user and is the baseline.
Permission sets stack on top, so you grant extra access without cloning a profile for every
combination."
""",

# 16 reports
"""TIMING 11:10-11:50

"Seventeen reports, two dashboards. Four worth naming.

The executive dashboard is dynamic - it runs as whoever opens it, so each person sees their own
data through their own sharing rules, rather than a snapshot of one fixed user's view.

A matrix report - region down the side, priority across the top. One glance says whether a
region generates emergencies or routine work.

A joined report - cases and visits side by side on the same machine, which no single report
type spans.

And the cross filter, which is the one I'd defend as the most commercially valuable thing in
the deck. It answers a question a normal filter cannot: which machines have NO contract at all?
You can't filter on the absence of a related record - there's no field for it.

It returns ten of my twenty machines. I checked that against a SOQL count rather than trusting
it. Those ten are a renewal pipeline nobody has called - that is the whole system justifying
itself in a single report."

IF ASKED "dynamic vs static dashboard?" - "Static runs as one fixed user so everyone sees that
person's data. Dynamic runs as the viewer. The trade-off is dynamic ones can't be scheduled."
""",

# 17 testing
"""TIMING 11:50-12:20

"Eighty-nine tests, all passing, ninety-six percent coverage against a required eighty-five.

But I'd argue the percentage is the least interesting number on this slide, because coverage
only tells you which lines ran - not whether they did the right thing.

The four kinds on the right are what I'd actually point at. Behaviour tests asserting what the
code should DO. Bulk tests - two hundred records in one transaction, asserting it stays inside
governor limits, because 'it works for one record' is not the same as 'it works'. Negative
security tests, using System.runAs to assert what a persona CANNOT read - and a positive-only
suite can never catch an over-grant. And regression tests, one of which exists purely because I
got something wrong: the platform fills RecordTypeId with the running user's default BEFORE a
before-insert trigger runs, so the obvious guard stamps nothing."

""",

# 18 defects
"""TIMING 12:20-13:00  [THE STRONGEST SLIDE - do not rush it]

"I want to spend a minute on what went wrong, because it's the part I actually learned from.

Four real defects. An approval process that could never fire - its entry criteria couldn't be
met by anything the system created. Four of seven SLA breaches that were false, because the
escalation flow was firing on every case with a machine, including preventive work the batch
raised at two in the morning. A report returning zero rows because of a default time-frame
filter the platform added and never mentioned. And a cross filter that deployed successfully
and was then silently thrown away - it returned twenty rows instead of ten.

Every single one of those deployed without an error. Not one was found by a test. Three were
configuration, and the fourth was the platform ignoring my metadata - and tests can't see
either of those.

They were found by opening the thing a user would open and looking at it, and by reading every
number back out of the org instead of trusting what I thought I'd built.

That's the sentence I'd take into a developer job: deploying a component is not the same as
exercising it."

""",

# 19 impact
"""TIMING 13:00-13:35

"Tying it back to the sectors from slide three - what does this actually change.

Reductions: unplanned downtime, because a falling health score raises the case before the
machine stops. Mean time to repair, because the engineer arrives knowing the history and
carrying the right part. Wrong-engineer dispatches, because assignment is ranked on skill and
workload rather than on who answered. Stock-outs discovered mid-repair. And silent contract
lapses, because a renewal is raised ninety days out automatically.

Improvements: visibility of the installed base. Contract attach rate - the uncovered-machine
report is a call list rather than a mystery. First-time fix rate, because repeat failures get
investigated instead of re-patched. Cost truth per machine. And auditability, because field
history, approval history and SLA evidence are all retained.

I want to be straight about one thing, which is the line at the bottom. These are the effects
the build is DESIGNED to produce, in a twenty-machine Developer Edition org. They are not
measured outcomes at a customer, and I wouldn't present them as if they were."

DELIVERY: the honesty line at the bottom is worth saying out loud. Evaluators notice it.""",

# 20 close
"""TIMING 13:35-14:00

"That's EquipCare 360.

Seventeen objects, eleven Flows, twenty Apex classes, six components, seventeen reports,
eighty-nine tests at ninety-six percent coverage - and four real defects found and fixed along
the way.

Built declaratively first, coded only where that couldn't reach, secured in four layers, and
checked by opening it rather than by trusting the deploy log.

The one-line version: one machine, its whole life, in one place.

Happy to take questions."

THE FIVE QUESTIONS MOST LIKELY TO COME:

1. "Walk me through a breakdown coming in." - Call handler opens the machine, clicks Log a
   Breakdown, picks symptom and severity. The flow derives priority and creates the case. A
   before-save flow stamps account and model; an after-save flow routes it to the Unassigned
   queue. The trigger fires MachineFailureService, which checks for a third breakdown in 90
   days and raises a Quality Review if so. A scheduled path starts the four-hour SLA clock.

2. "What's the order of execution?" - Validation rules, before triggers, the save, after
   triggers, roll-ups and workflow, then after-save flows. The part that matters in practice:
   before-save Flow runs before before-triggers, which is why field stamping is in Flow and
   record-selection logic is in the trigger.

3. "How do you avoid governor limits?" - Collect ids in the loop, query once outside it, DML
   once at the end. Never SOQL or DML in a loop. For volume, Batch Apex gives each chunk of 200
   fresh limits.

4. "with sharing vs without sharing?" - with sharing respects the running user's record access.
   Everything here is with sharing except SystemAccess, which exists so the two places that
   must write a record the user can't see are in one auditable class.

5. "If you had to add one thing right now?" - Archiving for machine readings. It's the only
   table growing without a ceiling, and the nightly batch is already running.

IF YOU BLANK: every slide answers "what did you build, and why that choice". Say what, then say
why.""",
]


# ================================================================ BUILD
def main():
    s_hero_title()
    s_problem()
    s_who()
    s_answer()
    s_how()
    s_datamodel()
    s_objects()
    s_fields()
    s_ui()
    s_flows()
    s_approval()
    s_apex_arch()
    s_apex_proof()
    s_lwc()
    s_security()
    s_reports()
    s_testing()
    s_defects()
    s_impact()
    s_close()
    prs.save(OUT)
    print("Wrote %s  (%d slides)" % (OUT, len(prs.slides.__iter__.__self__._sldIdLst)))

    # also emit the script as a readable markdown companion
    titles = ["Title", "The problem", "Who actually has this problem", "The answer",
              "How I built it", "Data model", "The objects in the org", "Fields and validation",
              "The record page", "Flows", "Approvals", "Apex architecture", "Apex proven",
              "Lightning Web Components", "Security model", "Reports and dashboards",
              "Testing", "What went wrong", "Impact", "Close"]
    md = ["# EquipCare 360 - presentation script\n",
          "Companion to `EquipCare-360-Presentation.pptx`. Every block below is also in that "
          "slide's PowerPoint notes pane, so you can present from Presenter View alone.\n",
          "Total runtime about 14 minutes. If you are held to 10, cut slides 07, 09, 11 and 13 "
          "- they are evidence slides and the deck still argues without them.\n"]
    for i, (t, body) in enumerate(zip(titles, SCRIPT)):
        md.append("\n---\n\n## Slide %02d - %s\n\n```\n%s\n```\n" % (i + 1, t, body.strip()))
    with open(os.path.join(ROOT, "docs", "PRESENTATION-SCRIPT-FULL.md"), "w",
              encoding="utf-8") as f:
        f.write("".join(md))
    print("Wrote docs/PRESENTATION-SCRIPT-FULL.md")


if __name__ == "__main__":
    main()
