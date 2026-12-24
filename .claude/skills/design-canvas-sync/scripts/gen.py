# Generates the Trainer Ride HUD canvas artboards from the app's real layout. BLOB/SHOTS hold the canvas's
# uploaded asset ids: re-upload a changed picture or screenshot, then update its id here before regenerating.
import json, os, re, html, sys
# Usage: python3 gen.py <out dir>  (writes <out dir>/project/*.dc.html and <out dir>/refs.json; never into the skill)
OUT = os.path.abspath(sys.argv[1])
ROOT = OUT + "/project"
os.makedirs(ROOT, exist_ok=True)
REPO = "/home/florian/cyckling-project"
BG, PANEL, RAISED, BORDER, TEXT, MUTED = "#0E1729", "#15233D", "#1E3253", "#2A4170", "#F4F6FB", "#98A6C0"
ACCENT, BRAND, BRAND_DARK, OK, WARN, ERR = "#F6C619", "#5FBF45", "#3D8F2C", "#5FD38D", "#F59E2C", "#EF5B4C"
HUD = "rgba(21, 35, 61, 0.82)"
ROW = "rgba(30, 50, 83, 0.75)"
D = "font-family: 'Barlow Condensed', sans-serif; font-weight: 800"
SHADOW = "box-shadow: 0 4px 0 rgba(5, 10, 20, 0.6)"
BLOB = {"world": "70d32193744fbdee74dd2b2b036b179a", "home": "88fef2530a90fe780a16a675ecff7b8f", "esc": "98fedb5afe3be4670e472b57c52aa6c6",
  "arrows": "94f131143de50a2567895dfd3f2e5fdd", "enter": "1d93b8e1a4a5eab947efde28c835f3b7", "up": "120a69da11a20e7e59a7ab46ac92ae29",
  "down": "efd440c3819566af00a91b07ad4a7e78", "pageup": "a28ad626ba8641872312189354ed5cf1", "pagedown": "e8fa99a54d920e49431d3229ce797456",
  "space": "8bafa0a06a0deb9e96c839e38bf5d072", "l": "bc9043807f529026001f75978cd998bb", "v": "3032d45f20ced869c10008dabde88527",
  "question": "47dbf1a78e92888dca752489b3e0425d"}
SHOTS = {"main": "f595e2dadfa4594399ca203792814307", "main_demo": "1875d36a601f144b308ac708e8aa894a", "main_recovery": "79092a27136d89ba2aca55503ee8cc31",
  "credits": "464c5915b17ca57d194bb31bba0012fc", "profile_picker": "e055830f258668655a90da1d0cc41cee", "picker_new": "8f8a3c16ad5303c01d40f20efcef74c2",
  "profile_screen": "ddb456186d327ca084522a9de86a3d6b", "profile_sound": "2a267153bc1ec3c6ca063e6a3220563b", "profile_graphics": "0ae0828f3175fd91a0c7384c98328922",
  "profile_delete": "c51c51137300bd1a18a452ead7c004c3", "devices_screen": "af6d18a94a44520316c9f4b615e079f4", "devices_picker": "ca5101bb9838d67dde5ced815708ef63",
  "workouts_screen": "7ac532a396732922414842f576b9e906", "supported_trainers": "c275f8ec2d5fdaa21e8739c362f4055f", "routes_screen": "3aab002b704ac66365939f77685d52da", "route_editor": "a4958a1618fa135b6716580b325f9f95",
  "history_screen": "a033dfd52fc9d5915934b26ab4424ca3", "history_delete": "42bd4104c87fbe07c2d9e9a1928c9b39", "report": "982316525898bd3a5dfb3b6f88b022ab",
  "report_discard": "cfd90f19e28d7aefd7c799cf6e975fdc", "ride_before": "53270d66a887ff7fabfcfc4bc05306a3", "ride_climb": "6209c196a9b5c31ab38fc2c0c718103d",
  "ride_flat": "75acc3806acff75d5a79ff919ca10acb", "ride_workout": "690a684061d985237732a69345ca0ab6", "ride_paused": "b0165c123b16165a4fabafbc9b895227",
  "ride_settings": "085438561bf82b820353b555685ef290", "ride_keys": "b73cc0efb5a2cdae9fdee3a9b778ff2c", "devices_riding": "15b0877e5a0eff70725b9f87c0f29150"}

def icon(n, size=24):
    s = open(f"{REPO}/assets/ui/icons/{n}.svg").read().strip()
    s = s.replace('stroke="#ffffff"', 'stroke="currentColor"').replace('fill="#ffffff"', 'fill="currentColor"')
    s = re.sub(r'width="24" height="24"', f'width="{size}" height="{size}" aria-hidden="true"', s, count=1)
    return s

def page(title, body, logic="", props=None, w=1280, h=720):
    p = dict(props or {}); p["$preview"] = {"width": w, "height": h}
    js = json.dumps(p, ensure_ascii=False).replace("'", "&#39;").replace("&", "&amp;") if False else json.dumps(p, ensure_ascii=False).replace("&", "&amp;").replace("'", "&#39;")
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{html.escape(title)}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Barlow:wght@400;600&amp;family=Barlow+Condensed:wght@800&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0}}
button{{font:inherit;cursor:pointer;border:0;padding:0}}
a{{color:{TEXT};text-decoration:none}}a:hover{{color:{TEXT}}}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{js}'>
class Component extends DCLogic {{
{logic or "  renderVals() { return {}; }"}
}}
</script>
</body>
</html>
'''

def btn(label, href=None, kind="secondary", ic=None, extra="", aria=None):
    base = f"box-sizing: border-box; height: 44px; display: inline-flex; align-items: center; justify-content: center; gap: 6px; {D}; font-size: 19px; text-transform: uppercase; border-radius: 3px; white-space: nowrap"
    inner = (icon(ic, 18 if kind in ("hud", "stop") else 24) if ic else "") + (html.escape(label) if label else "")
    if kind == "primary":
        st = f"{base}; padding: 0 18px; background: {ACCENT}; color: {BG}; transform: skewX(-4.6deg)"
        inner = f'<span style="display: inline-flex; align-items: center; gap: 6px; transform: skewX(4.6deg)">{inner}</span>'
    elif kind == "danger":
        st = f"{base}; padding: 0 18px; background: {ERR}; color: {TEXT}; transform: skewX(-4.6deg)"
        inner = f'<span style="display: inline-flex; align-items: center; gap: 6px; transform: skewX(4.6deg)">{inner}</span>'
    elif kind == "hud":
        st = f"{base}; padding: 0 10px; background: {RAISED}; color: {TEXT}"
    elif kind == "stop":
        st = f"{base}; padding: 0 10px; background: {RAISED}; color: {ERR}"
    elif kind == "icon":
        st = f"{base}; width: 52px; background: {RAISED}; color: {TEXT}"
    elif kind == "square":
        st = f"{base}; width: 44px; background: {RAISED}; color: {TEXT}"
    else:
        st = f"{base}; min-width: 88px; padding: 0 14px; background: {RAISED}; color: {TEXT}"
    st += ("; " + extra) if extra else ""
    a = f' aria-label="{aria}"' if aria else ""
    if href:
        return f'<a href="{href}"{a} style="{st}">{inner}</a>'
    return f'<button{a} style="{st}">{inner}</button>'

def place(x, y, inner):
    return f'<div style="position: absolute; left: {x}px; top: {y}px">{inner}</div>'

def imp(comp, w, h, **attrs):
    a = "".join(f' {k.replace("_", "-")}="{v}"' for k, v in attrs.items())
    return f'<dc-import name="{comp}"{a} hint-size="{w}px,{h}px"></dc-import>'

def muted(t, size=13, extra=""):
    return f'<span style="font-size: {size}px; font-weight: 600; color: {MUTED}; {extra}">{t}</span>'

def chip(label, on=False, extra=""):
    bg, fg = (BRAND, BG) if on else (RAISED, MUTED)
    return f'<button style="height: 44px; padding: 0 16px; border-radius: 18px; background: {bg}; color: {fg}; {D}; font-size: 19px; {extra}">{label}</button>'

def switch(on, label=""):
    bg, knob, left = (BRAND, TEXT, 23) if on else (BORDER, MUTED, 5)
    return f'<button role="switch" aria-checked="{"true" if on else "false"}" aria-label="{label}" style="position: relative; display: inline-block; width: 46px; height: 24px; border-radius: 12px; background: {bg}"><span style="position: absolute; top: 4px; left: {left}px; width: 16px; height: 16px; border-radius: 50%; background: {knob}"></span></button>'

def slider(pct, w=128):
    return f'<span aria-hidden="true" style="position: relative; display: inline-block; width: {w}px; height: 24px"><span style="position: absolute; left: 0; right: 0; top: 9px; height: 6px; border-radius: 3px; background: {BORDER}"></span><span style="position: absolute; left: 0; width: {pct}%; top: 9px; height: 6px; border-radius: 3px; background: {BRAND}"></span><span style="position: absolute; left: calc({pct}% - 5px); top: 0; width: 10px; height: 24px; border-radius: 2px; background: {TEXT}"></span></span>'

def row(label, ctrl, h=52, extra=""):
    return f'<div style="box-sizing: border-box; min-height: {h}px; display: flex; align-items: center; gap: 12px; padding: 4px 14px; background: {ROW}; border-radius: 3px; {extra}"><span style="flex: 1; font-size: 16px; font-weight: 600">{label}</span>{ctrl}</div>'

def list_row(name, detail="", selected=False, href=None, lead="", trail="", extra=""):
    bg, fg, dm = (BRAND, BG, "rgba(14, 23, 41, 0.7)") if selected else ("rgba(30, 50, 83, 0.7)", TEXT, MUTED)
    inner = f'{lead}<span style="flex: 1; font-size: 17px; font-weight: 600">{name}</span><span style="font-size: 13px; font-weight: 600; color: {dm}">{detail}</span>{trail}'
    st = f"box-sizing: border-box; height: 52px; display: flex; align-items: center; gap: 12px; padding: 0 16px; background: {bg}; color: {fg}; border-radius: 3px; text-align: left; width: 100%; {extra}"
    return f'<a href="{href}" style="{st}">{inner}</a>' if href else f'<button style="{st}">{inner}</button>'

def card(inner, extra="", hud=False):
    bg = HUD if hud else PANEL
    r = 8 if hud else 6
    return f'<div style="box-sizing: border-box; background: {bg}; border-radius: {r}px; padding: 11px 14px; display: flex; flex-direction: column; gap: 6px; {extra}">{inner}</div>'

def section(t, extra=""):
    return f'<h2 style="margin: 0; {D}; font-size: 22px; text-transform: uppercase; {extra}">{t}</h2>'

def field(caption, value="", placeholder="", unit="", w=None):
    ws = f"width: {w}px" if w else "flex: 1"
    val = f'<span style="color: {TEXT}">{value}</span>' if value else f'<span style="color: {MUTED}">{placeholder}</span>'
    u = muted(unit) if unit else ""
    return f'<label style="display: flex; flex-direction: column; gap: 2px; {ws}">{muted(caption)}<span style="box-sizing: border-box; height: 44px; display: flex; align-items: center; justify-content: space-between; padding: 0 12px 0 14px; background: {BG}; border-radius: 6px; font-size: 16px">{val}{u}</span></label>'

FILES = {}
def write(name, content):
    FILES[name] = content

# ---------------------------------------------------------------- components
LOGIC_PLAIN = "  renderVals() { return {}; }"

write("UiBackdrop.dc.html", page("Menu backdrop", f'''<div style="position: relative; width: 1280px; height: 720px; overflow: hidden; background: {BG}">
<img src="/_blob/{BLOB["home"]}" alt="" style="position: absolute; left: 0; top: 0; width: 1280px; height: 720px; object-fit: cover; opacity: 0.12">
</div>'''))

write("UiTitleBand.dc.html", page("Title band", f'''<div style="position: relative; width: {{{{width}}}}px; height: 60px">
<div aria-hidden="true" style="position: absolute; left: 0; top: 0; right: 0; bottom: 0; clip-path: polygon(0 0, 100% 0, calc(100% - 5px) 100%, 5px 100%); background: {BRAND}">
<div style="position: absolute; top: 0; right: 0; bottom: 0; width: 35%; clip-path: polygon(14% 0, 100% 0, 100% 100%, 0 100%); background: {BRAND_DARK}"></div>
</div>
<div style="position: relative; height: 60px; box-sizing: border-box; padding: 0 14px 0 24px; display: flex; align-items: center; gap: 12px">
<h1 style="margin: 0; {D}; font-size: 40px; text-transform: uppercase; color: {TEXT}; text-shadow: 0 3px 0 rgba(30, 70, 22, 0.9); white-space: nowrap">{{{{title}}}}</h1>
<div role="tablist" style="display: flex; gap: 4px; align-self: flex-end">
<sc-for list="{{{{tabs}}}}" as="t" hint-placeholder-count="0">
<button role="tab" onClick="{{{{t.pick}}}}" style="{{{{t.style}}}}">{{{{t.label}}}}</button>
</sc-for>
</div>
<div style="flex: 1"></div>
<sc-if value="{{{{hasNote}}}}" hint-placeholder-val="{{{{false}}}}"><span style="font-size: 13px; font-weight: 600; color: {TEXT}; opacity: 0.85">{{{{note}}}}</span></sc-if>
<div style="display: flex; gap: 4px">
<sc-for list="{{{{chips}}}}" as="c" hint-placeholder-count="0">
<button onClick="{{{{c.pick}}}}" style="{{{{c.style}}}}">{{{{c.label}}}}</button>
</sc-for>
</div>
</div>
</div>''', logic=f'''  constructor(props) {{ super(props); this.state = {{ tab: null, chip: null }}; }}
  renderVals() {{
    const p = this.props;
    const tab = this.state.tab ?? Number(p.tab ?? 0);
    const chipOn = this.state.chip ?? Number(p.chip ?? 0);
    const split = (s) => (s ? String(s).split('|') : []);
    const tabs = split(p.tabs).map((label, i) => ({{
      label,
      style: "height: 44px; padding: 0 8px; background: none; {D}; font-size: 24px; text-transform: uppercase; border-bottom: 3px solid " + (i === tab ? "{TEXT}; color: {TEXT}" : "transparent; color: rgba(244, 246, 251, 0.65)"),
      pick: () => {{ this.setState({{ tab: i }}); if (p.onTab) p.onTab(i); }},
    }}));
    const chips = split(p.chips).map((label, i) => ({{
      label,
      style: "height: 44px; padding: 0 14px; border-radius: 18px; {D}; font-size: 19px; " + (i === chipOn ? "background: {BRAND}; color: {BG}" : "background: {RAISED}; color: {MUTED}"),
      pick: () => {{ this.setState({{ chip: i }}); if (p.onChip) p.onChip(i); }},
    }}));
    return {{ title: p.title ?? 'Title', width: p.width ?? 960, tabs, chips, note: p.note ?? '', hasNote: !!p.note }};
  }}''', props={"title": {"editor": "text", "default": "Routes"}, "width": {"editor": "int", "default": 960},
  "tabs": {"editor": "text", "default": ""}, "chips": {"editor": "text", "default": ""}, "note": {"editor": "text", "default": ""},
  "onTab": {"editor": None}, "onChip": {"editor": None}}, w=960, h=60))

write("UiFooter.dc.html", page("Footer", f'''<div style="width: {{{{width}}}}px; height: 48px; display: flex; align-items: center; gap: 12px">
<img src="/_blob/{BLOB["esc"]}" alt="Esc" style="width: 30px; height: 30px">
{btn("Back", "{{back}}", extra="height: 45px")}
<div style="flex: 1; display: flex; align-items: center; justify-content: center; gap: 6px">
<img src="/_blob/{BLOB["arrows"]}" alt="Arrows" style="width: 30px; height: 30px">{muted("Move")}
<img src="/_blob/{BLOB["enter"]}" alt="Enter" style="width: 30px; height: 30px">{muted("Select")}
</div>
<sc-if value="{{{{hasMain}}}}" hint-placeholder-val="{{{{true}}}}">
<a href="{{{{mainHref}}}}" style="box-sizing: border-box; height: 45px; padding: 0 22px; display: inline-flex; align-items: center; gap: 6px; background: {ACCENT}; color: {BG}; {D}; font-size: 19px; text-transform: uppercase; border-radius: 3px; transform: skewX(-4.6deg)"><span style="transform: skewX(4.6deg)">{{{{main}}}}</span></a>
</sc-if>
</div>''', logic='''  renderVals() {
    const p = this.props;
    return { width: p.width ?? 960, back: p.back ?? 'Home.dc.html', main: p.main ?? '', hasMain: !!p.main, mainHref: p.mainHref ?? '#' };
  }''', props={"width": {"editor": "int", "default": 960}, "back": {"editor": "text", "default": "Home.dc.html"},
  "main": {"editor": "text", "default": "Done"}, "mainHref": {"editor": "text", "default": "#"}}, w=960, h=48))

write("UiModal.dc.html", page("Modal", f'''<div style="position: relative; width: 1280px; height: 720px; background: rgba(14, 23, 41, 0.78); display: flex; align-items: center; justify-content: center; font-family: 'Barlow', sans-serif; color: {TEXT}">
<div role="dialog" aria-label="{{{{title}}}}" style="width: 520px; background: {PANEL}; border-radius: 4px; overflow: hidden; {SHADOW}">
<div style="position: relative; height: 40px">
<div aria-hidden="true" style="position: absolute; left: 0; top: 0; right: 0; bottom: 0; clip-path: polygon(0 0, 100% 0, calc(100% - 3px) 100%, 3px 100%); background: {BRAND}"><div style="position: absolute; top: 0; right: 0; bottom: 0; width: 35%; clip-path: polygon(14% 0, 100% 0, 100% 100%, 0 100%); background: {BRAND_DARK}"></div></div>
<h2 style="position: relative; margin: 0; padding: 6px 22px; {D}; font-size: 22px; text-transform: uppercase; text-shadow: 0 3px 0 rgba(30, 70, 22, 0.9)">{{{{title}}}}</h2>
</div>
<div style="padding: 24px; display: flex; flex-direction: column; gap: 14px">
<p style="margin: 0; font-size: 16px">{{{{text}}}}</p>
<div style="display: flex; justify-content: flex-end; gap: 12px">
<sc-for list="{{{{buttons}}}}" as="b" hint-placeholder-count="2">
<a href="{{{{close}}}}" style="{{{{b.style}}}}"><span style="{{{{b.inner}}}}">{{{{b.label}}}}</span></a>
</sc-for>
</div>
</div>
</div>
</div>''', logic=f'''  renderVals() {{
    const p = this.props;
    const base = "box-sizing: border-box; height: 44px; padding: 0 16px; display: inline-flex; align-items: center; {D}; font-size: 19px; text-transform: uppercase; border-radius: 3px; ";
    const buttons = String(p.buttons ?? 'Cancel|OK:primary').split('|').map((b) => {{
      const [label, kind] = b.split(':');
      const slant = kind === 'primary' || kind === 'danger';
      const fill = kind === 'primary' ? 'background: {ACCENT}; color: {BG}' : kind === 'danger' ? 'background: {ERR}; color: {TEXT}' : 'background: {RAISED}; color: {TEXT}';
      return {{ label, style: base + fill + (slant ? '; transform: skewX(-4.6deg)' : ''), inner: slant ? 'transform: skewX(4.6deg)' : '' }};
    }});
    return {{ title: p.title ?? 'Title', text: p.text ?? '', buttons, close: p.close ?? '#' }};
  }}''', props={"title": {"editor": "text", "default": "Delete this ride?"}, "text": {"editor": "text", "default": ""},
  "buttons": {"editor": "text", "default": "Cancel|Delete:danger"}, "close": {"editor": "text", "default": "#"}}))

# HUD components
def hud_card(inner, extra=""):
    return f'<div style="box-sizing: border-box; background: {HUD}; border-radius: 8px; {extra}">{inner}</div>'

sep = f'<span aria-hidden="true" style="width: 1px; height: 44px; background: {BORDER}; margin: 0 8px"></span>'
write("UiHudControls.dc.html", page("HUD ride controls", (f'''<nav aria-label="Ride controls" style="display: flex; align-items: center; gap: 8px; font-family: 'Barlow', sans-serif">
<sc-if value="{{{{before}}}}" hint-placeholder-val="{{{{false}}}}">{btn("Back", "Home.dc.html", "hud", "back")}</sc-if>
<sc-if value="{{{{riding}}}}" hint-placeholder-val="{{{{true}}}}">{btn("Pause", "RidePaused.dc.html", "hud", "pause")}{btn("Lap", None, "hud", "flag")}{sep}{btn("Finish", "Report.dc.html", "stop", "stop")}</sc-if>
<sc-if value="{{{{paused}}}}" hint-placeholder-val="{{{{false}}}}">{btn("Resume", "InRide.dc.html", "hud", "play")}{sep}{btn("Finish", "Report.dc.html", "stop", "stop")}</sc-if>
</nav>'''), logic='''  renderVals() {
    const s = this.props.mode ?? 'riding';
    return { before: s === 'before', riding: s === 'riding', paused: s === 'paused' };
  }''', props={"mode": {"editor": "enum", "options": ["before", "riding", "paused"], "default": "riding"}}, w=290, h=44))

write("UiHudView.dc.html", page("HUD view buttons", (f'''<nav aria-label="View" style="display: flex; gap: 8px">
{btn("", None, "icon", "camera", aria="Camera")}{btn("", "RideSettings.dc.html", "icon", "settings", aria="Settings")}{btn("", "RideKeys.dc.html", "icon", "help", aria="Keys")}
</nav>'''), w=172, h=44))

gauge = "".join(f'<span style="flex: {f}; background: {c}"></span>' for f, c in [(3, "#8A8F98"), (1, "#3D8FD6"), (1, "#3FB36B"), (1, "#E8C547"), (1, "#EF8A3A"), (2, "#E0503F")])
write("UiHudMetrics.dc.html", page("HUD metrics card", hud_card(f'''<section aria-label="Ride metrics" style="display: flex; gap: 10px; padding: 11px 14px; font-family: 'Barlow', sans-serif; color: {TEXT}">
<div style="width: 133px; display: flex; flex-direction: column; gap: 6px">
<div style="box-sizing: border-box; padding: 6px 8px; border-radius: 6px; background: {{{{zone}}}}; color: {{{{ink}}}}">
<div style="display: flex; align-items: center; gap: 5px; font-size: 13px; font-weight: 600">{icon("bolt", 16)}Power</div>
<div style="display: flex; align-items: flex-end; gap: 4px"><span style="{D}; font-size: 64px; line-height: 64px">{{{{power}}}}</span><span style="font-size: 16px; font-weight: 600; padding-bottom: 6px; opacity: {{{{unitOpacity}}}}">{{{{unit}}}}</span></div>
<div style="font-size: 13px; font-weight: 600">{{{{sub}}}}</div>
</div>
<div aria-hidden="true" style="position: relative; display: flex; height: 6px; gap: 1px">{gauge}<span style="position: absolute; top: -3px; left: {{{{marker}}}}%; width: 3px; height: 12px; background: {TEXT}"></span></div>
</div>
<div style="flex: 1; display: flex; flex-direction: column; gap: 10px">
<div style="display: flex; gap: 10px">
<div style="display: flex; flex-direction: column">{muted("Speed")}<span><span style="{D}; font-size: 32px">{{{{speed}}}}</span> {muted("km/h")}</span></div>
<div style="display: flex; flex-direction: column">{muted("Cadence")}<span><span style="{D}; font-size: 32px">{{{{cadence}}}}</span> {muted("rpm")}</span></div>
<div style="display: flex; flex-direction: column">{muted("Time")}<span style="{D}; font-size: 20px">{{{{time}}}}</span></div>
<div style="display: flex; flex-direction: column">{muted("Distance")}<span><span style="{D}; font-size: 20px">{{{{distance}}}}</span> {muted("km")}</span></div>
</div>
<div style="background: rgba(14, 23, 41, 0.75); border-radius: 6px; padding: 10px 14px; display: flex; flex-direction: column; gap: 4px">
<span style="font-size: 16px">{{{{banner}}}}</span>
<sc-if value="{{{{hasNext}}}}" hint-placeholder-val="{{{{false}}}}">{muted("{{next}}")}<div aria-hidden="true" style="height: 8px; border-radius: 4px; background: {RAISED}"><div style="width: 6%; height: 8px; border-radius: 4px; background: #3D8FD6"></div></div></sc-if>
<div style="display: flex; align-items: center; gap: 12px">
<svg role="img" aria-label="Elevation profile, the white line is you" width="220" height="40" viewBox="0 0 220 40" preserveAspectRatio="none" style="flex: 1">
<path d="M0 40 L20 38 L40 36 L60 33 L80 29 L100 25 L130 20 L160 15 L190 10 L220 6 L220 40 Z" fill="#E8C547"></path>
<path d="M0 40 L20 38 L40 36 L40 40 Z" fill="#3FB36B"></path><rect x="134" y="18" width="8" height="22" fill="#3FB36B"></rect>
<rect x="80" y="0" width="2" height="40" fill="{TEXT}"></rect>
</svg>
</div>
</div>
</div>
</section>'''), logic=f'''  renderVals() {{
    const p = this.props;
    const zone = p.zone ?? '#8A8F98';
    const dark = ['#8A8F98', '#3FB36B', '#E8C547', '#EF8A3A'].includes(zone);
    return {{ zone, ink: dark ? '{BG}' : '{TEXT}', power: p.power ?? '0', unit: p.unit ?? 'W', unitOpacity: p.unit && p.unit !== 'W' ? 0.7 : 1,
      sub: p.sub ?? '0 % FTP · 0.0 W/kg', marker: p.marker ?? 0, speed: p.speed ?? '0.0', cadence: p.cadence ?? '0', time: p.time ?? '0:00:00',
      distance: p.distance ?? '0.00', banner: p.banner ?? 'Start pedalling to begin', next: p.next ?? '', hasNext: !!p.next,
      }};
  }}''', props={"power": {"editor": "text", "default": "0"}, "zone": {"editor": "color", "options": ["#8A8F98", "#3D8FD6", "#3FB36B", "#E8C547", "#EF8A3A", "#E0503F", "#9B6BD6"], "default": "#8A8F98"},
  "unit": {"editor": "text", "default": "W"}, "sub": {"editor": "text", "default": "0 % FTP · 0.0 W/kg"}, "marker": {"editor": "int", "default": 0},
  "speed": {"editor": "text", "default": "0.0"}, "cadence": {"editor": "text", "default": "0"}, "time": {"editor": "text", "default": "0:00:00"},
  "distance": {"editor": "text", "default": "0.00"}, "banner": {"editor": "text", "default": "Start pedalling to begin"}, "next": {"editor": "text", "default": ""}}, w=540, h=176))

# Grade readout: one component for every mode (uphill, downhill, flat), so the HUD and the modes board never drift.
GRADE_BANDS = [(-1, "#3D8FD6", "descent"), (3, "#3FB36B", "under 3 %"), (6, "#E8C547", "3–6 %"), (9, "#EF8A3A", "6–9 %"), (None, "#EF5B4C", "9 % and up")]
grade_js = "g < -1 ? '#3D8FD6' : g < 3 ? '#3FB36B' : g < 6 ? '#E8C547' : g < 9 ? '#EF8A3A' : '#EF5B4C'"
write("UiGrade.dc.html", page("HUD grade readout", f'''<div role="group" aria-label="Grade {{{{gradeSpoken}}}}" style="box-sizing: border-box; min-width: 110px; display: inline-flex; flex-direction: column; align-items: flex-start; font-family: 'Barlow', sans-serif; color: {{{{gradeColour}}}}">
<span style="display: flex; align-items: center; gap: 4px"><sc-if value="{{{{hasArrow}}}}" hint-placeholder-val="{{{{true}}}}"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" style="transform: rotate({{{{arrowTurn}}}}deg)"><path d="M12 4 L22 20 L2 20 Z" fill="currentColor"></path></svg></sc-if><span style="{D}; font-size: 32px; line-height: 32px">{{{{gradeText}}}}</span></span>
<span style="display: flex; align-items: center; gap: 4px; font-size: 13px; font-weight: 600; color: {TEXT}">{{{{ele}}}} · {icon("mountain", 14)} {{{{climbed}}}}</span>
</div>''', logic=f'''  renderVals() {{
    const p = this.props;
    const g = Math.round(parseFloat(p.grade ?? '4.1') * 10) / 10 || 0;
    const gradeText = Math.abs(g).toFixed(1) + ' %';
    return {{ gradeText, gradeColour: {grade_js}, hasArrow: g !== 0, arrowTurn: g < 0 ? 180 : 0,
      gradeSpoken: (g > 0 ? 'up ' : g < 0 ? 'down ' : 'flat ') + gradeText, ele: p.ele ?? '812 m', climbed: p.climbed ?? '96 m' }};
  }}''', props={"grade": {"editor": "text", "default": "4.1"}, "ele": {"editor": "text", "default": "812 m"}, "climbed": {"editor": "text", "default": "96 m"}}, w=130, h=52))
mode = lambda name, note, **a: f'''<div style="display: flex; flex-direction: column; gap: 10px; align-items: flex-start"><span style="{D}; font-size: 20px; text-transform: uppercase">{name}</span>
<div style="box-sizing: border-box; width: 250px; padding: 12px 16px; border-radius: 6px; background: rgba(14, 23, 41, 0.75); display: flex; justify-content: flex-start">{imp("UiGrade", 130, 52, **a)}</div>{muted(note)}</div>'''
band = lambda g, c, label: f'''<div style="display: flex; flex-direction: column; gap: 8px; align-items: flex-start"><div style="box-sizing: border-box; width: 150px; padding: 10px 12px; border-radius: 6px; background: rgba(14, 23, 41, 0.75); border-top: 4px solid {c}; display: flex; justify-content: flex-start">{imp("UiGrade", 130, 52, grade=g, ele="512 m", climbed="240 m")}</div>{muted(label)}</div>'''
write("UiGradeModes.dc.html", page("Grade readout: 3 modes", hud_card(f'''<section aria-label="Grade readout modes" style="box-sizing: border-box; width: 900px; padding: 24px 28px; display: flex; flex-direction: column; gap: 22px; font-family: 'Barlow', sans-serif; color: {TEXT}">
<div style="display: flex; gap: 32px">
{mode("Uphill", "Grade above 0.0 %: ▲, colour by steepness", grade="8.9", ele="159 m", climbed="5 m")}
{mode("Downhill", "Grade below 0.0 %: ▼, no minus sign", grade="-0.1", ele="718 m", climbed="0 m")}
{mode("Flat", "Grade rounds to 0.0 %: no arrow, green", grade="0", ele="744 m", climbed="0 m")}
</div>
<div style="height: 1px; background: rgba(244, 246, 251, 0.25)"></div>
<span style="{D}; font-size: 20px; text-transform: uppercase">Steepness colours</span>
<div style="display: flex; gap: 22px">{"".join(band(g, c, l) for g, (_, c, l) in zip(["-6", "1.5", "4.1", "7.5", "11.2"], GRADE_BANDS))}</div>
{muted("Same component in the lap card and here: arrow and number share the colour; the altitude line stays in the text colour. Every colour keeps 4.5:1 on the panel.")}
</section>'''), w=900, h=380))

write("UiLapCard.dc.html", page("HUD lap card", hud_card(f'''<section aria-label="Lap" style="width: 250px; box-sizing: border-box; padding: 11px 14px; display: flex; justify-content: space-between; font-family: 'Barlow', sans-serif; color: {TEXT}">
<div style="display: flex; flex-direction: column">
<span style="{D}; font-size: 22px">LAP {{{{lap}}}}</span><span style="{D}; font-size: 20px">{{{{time}}}}</span>{muted("best {{best}}")}<span style="font-size: 16px">{{{{left}}}}</span>
<sc-if value="{{{{hasGrade}}}}" hint-placeholder-val="{{{{true}}}}"><div style="margin-top: 6px">{imp("UiGrade", 130, 52, grade="{{grade}}", ele="{{ele}}", climbed="{{climbed}}")}</div></sc-if>
</div>
<svg role="img" aria-label="Route map, the yellow dot is you" width="90" height="96" viewBox="0 0 90 96" style="align-self: center"><polyline points="10,4 14,18 8,30 18,44 30,52 42,54 48,64 56,74 62,84 70,78 76,90" fill="none" stroke="{TEXT}" stroke-width="2.5" stroke-linejoin="round"></polyline><circle cx="14" cy="18" r="4.5" fill="#F6C619"></circle></svg>
</section>'''), logic='''  renderVals() {
    const p = this.props;
    return { lap: p.lap ?? '1', time: p.time ?? '0:00', best: p.best ?? '–', left: p.left ?? '56.69 km left',
      grade: p.grade ?? '4.1', ele: p.ele ?? '812 m', climbed: p.climbed ?? '96 m', hasGrade: p.grade !== 'none' };
  }''', props={"lap": {"editor": "text", "default": "1"}, "time": {"editor": "text", "default": "0:00"}, "best": {"editor": "text", "default": "–"},
  "left": {"editor": "text", "default": "56.69 km left"}, "grade": {"editor": "text", "default": "4.1"}, "ele": {"editor": "text", "default": "812 m"},
  "climbed": {"editor": "text", "default": "96 m"}}, w=250, h=172))

sq = lambda label, fn, aria: f'<button aria-label="{aria}" onClick="{{{{{fn}}}}}" style="width: 44px; height: 44px; background: {RAISED}; color: {TEXT}; border-radius: 3px; {D}; font-size: 19px">{label}</button>'
hr = f'<div style="height: 1px; background: rgba(244, 246, 251, 0.25)"></div>'
write("UiTrainerCard.dc.html", page("HUD trainer card", hud_card(f'''<section aria-label="Trainer" style="width: 288px; box-sizing: border-box; padding: 12px 14px; display: flex; flex-direction: column; gap: 8px; font-family: 'Barlow', sans-serif; color: {TEXT}">
{muted("Simulated trainer")}{hr}
<sc-if value="{{{{hasErg}}}}" hint-placeholder-val="{{{{false}}}}"><div role="switch" aria-checked="{{{{ergOn}}}}" aria-disabled="{{{{ergLocked}}}}" aria-label="ERG" style="{{{{ergStyle}}}}"><span style="{D}; font-size: 19px">ERG</span><span style="{{{{ergTrack}}}}"><span style="{{{{ergKnob}}}}"></span></span></div>{hr}</sc-if>
<span style="font-size: 16px">{{{{caption}}}}</span>
<div style="display: flex; align-items: center; gap: 8px">
<span style="{D}; font-size: 64px; line-height: 64px">{{{{value}}}}</span><span style="flex: 1; align-self: flex-end; padding-bottom: 8px; {D}; font-size: 20px; color: {MUTED}">{{{{unit}}}}</span>
<div style="display: flex; flex-direction: column; gap: 5px">{sq("+", "up", "Harder")}{sq("−", "down", "Easier")}</div>
</div>
<sc-if value="{{{{gear}}}}" hint-placeholder-val="{{{{true}}}}"><div aria-hidden="true" style="display: flex; align-items: flex-end; gap: 3px; height: 22px"><sc-for list="{{{{bars}}}}" as="b" hint-placeholder-count="24"><span style="{{{{b.style}}}}"></span></sc-for></div></sc-if>
<sc-if value="{{{{workout}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display: flex; gap: 8px">{btn("Skip")}{btn("+1 min")}</div></sc-if>
{hr}
<div style="display: flex; align-items: center; gap: 8px">
<span style="flex: 1; font-size: 16px">Your effort</span><span><span style="{D}; font-size: 20px">{{{{effort}}}}</span> {muted("W")}</span>
{sq("−", "effortDown", "Less effort")}{sq("+", "effortUp", "More effort")}
</div>
</section>'''), logic=f'''  constructor(props) {{ super(props); this.state = {{ gear: 12, offset: 0, effort: null }}; }}
  renderVals() {{
    const p = this.props;
    const intensity = p.mode === 'intensity';
    const free = p.mode === 'free';  // a workout's free ride block: gears, ERG off and locked
    const effort = this.state.effort ?? Number(p.effort ?? 0);
    const g = this.state.gear;
    const bars = Array.from({{ length: 24 }}, (_, i) => ({{ style: 'flex: 1; height: ' + Math.round(10 + i * 0.5) + 'px; background: ' + (i + 1 === g ? '{TEXT}' : i + 1 < g ? '#5A6E94' : '{BORDER}') }}));
    const step = (d) => intensity ? this.setState({{ offset: this.state.offset + 5 * d }}) : this.setState({{ gear: Math.max(1, Math.min(24, g + d)) }});
    return {{ caption: intensity ? 'Intensity' : 'Gear', value: intensity ? (this.state.offset >= 0 ? '+' : '') + this.state.offset : g, unit: intensity ? '%' : '/ 24',
      gear: !intensity, workout: intensity || free, bars, effort,
      hasErg: intensity || free, ergOn: String(intensity), ergLocked: String(free),
      ergStyle: 'display: flex; align-items: center; gap: 10px; align-self: flex-start; padding: 4px 8px; border-radius: 8px' + (free ? '; opacity: 0.45; background: rgba(42, 65, 112, 0.6)' : ''),
      ergTrack: 'position: relative; width: 44px; height: 24px; border-radius: 12px; background: ' + (intensity ? '{BRAND}' : '{BORDER}'),
      ergKnob: 'position: absolute; top: 3px; left: ' + (intensity ? '23px' : '3px') + '; width: 18px; height: 18px; border-radius: 9px; background: {TEXT}', up: () => step(1), down: () => step(-1),
      effortUp: () => this.setState({{ effort: effort + 10 }}), effortDown: () => this.setState({{ effort: Math.max(0, effort - 10) }}) }};
  }}''', props={"mode": {"editor": "enum", "options": ["gear", "intensity", "free"], "default": "gear"}, "effort": {"editor": "int", "default": 0}}, w=288, h=258))

write("UiPowerStrip.dc.html", page("HUD chart strip", hud_card(f'''<section aria-label="Power chart" style="position: relative; width: 1248px; height: {{{{height}}}}px; box-sizing: border-box; padding: 14px 18px; font-family: 'Barlow', sans-serif">
{muted("FTP 200 W")}<div aria-hidden="true" style="margin-top: 2px; border-top: 1px dashed rgba(152, 166, 192, 0.6)"></div>
<sc-if value="{{{{free}}}}" hint-placeholder-val="{{{{true}}}}"><div aria-hidden="true" style="margin-top: 10px; width: 3px; height: 36px; background: #3FB36B"></div></sc-if>
<sc-if value="{{{{workout}}}}" hint-placeholder-val="{{{{false}}}}">
<svg role="img" aria-label="Workout blocks by power zone" width="1212" height="66" viewBox="0 0 1212 66" preserveAspectRatio="none" style="display: block; margin-top: 6px">
<path d="M0 66 L0 46 L194 34 L194 66 Z" fill="#3D8FD6"></path><rect x="194" y="22" width="232" height="44" fill="#3FB36B"></rect><rect x="426" y="44" width="78" height="22" fill="#8A8F98"></rect>
<rect x="504" y="22" width="232" height="44" fill="#3FB36B"></rect><rect x="736" y="44" width="78" height="22" fill="#8A8F98"></rect><rect x="814" y="22" width="232" height="44" fill="#3FB36B"></rect>
<path d="M1046 66 L1046 40 L1124 40 L1212 50 L1212 66 Z" fill="#8A8F98"></path><rect x="0" y="0" width="2" height="66" fill="{TEXT}"></rect></svg>
<div style="display: flex; justify-content: space-between">{"".join(muted(t, 12) for t in ["0h00", "0h15", "0h31", "0h47", "1h03"])}</div>
</sc-if>
<sc-if value="{{{{freeBlock}}}}" hint-placeholder-val="{{{{false}}}}">
<svg role="img" aria-label="Workout blocks, the free ride block drawn as a wave" width="1212" height="66" viewBox="0 0 1212 66" preserveAspectRatio="none" style="display: block; margin-top: 6px">
<path d="M0 66 L0 44 L186 33 L186 66 Z" fill="#3D8FD6"></path><path d="M186 66 L186 47.6 L190 48.4 L194 47.6 L198 45.4 L202 42.6 L206 40.4 L210 39.6 L214 40.4 L218 42.6 L222 45.4 L226 47.6 L230 48.4 L234 47.6 L238 45.4 L242 42.6 L246 40.4 L250 39.6 L254 40.4 L258 42.6 L262 45.4 L266 47.6 L270 48.4 L274 47.6 L278 45.4 L282 42.6 L286 40.4 L290 39.6 L294 40.4 L298 42.6 L302 45.4 L306 47.6 L310 48.4 L314 47.6 L318 45.4 L322 42.6 L326 40.4 L330 39.6 L334 40.4 L338 42.6 L342 45.4 L346 47.6 L350 48.4 L354 47.6 L358 45.4 L362 42.6 L366 40.4 L370 39.6 L374 40.4 L378 42.6 L382 45.4 L386 47.6 L390 48.4 L394 47.6 L398 45.4 L402 42.6 L406 40.4 L410 39.6 L414 40.4 L418 42.6 L422 45.4 L426 47.6 L430 48.4 L434 47.6 L438 45.4 L442 42.6 L446 40.4 L450 39.6 L454 40.4 L458 42.6 L462 45.4 L466 47.6 L470 48.4 L474 47.6 L478 45.4 L482 42.6 L486 40.4 L490 39.6 L494 40.4 L498 42.6 L502 45.4 L506 47.6 L510 48.4 L514 47.6 L518 45.4 L522 42.6 L526 40.4 L530 39.6 L534 40.4 L538 42.6 L542 45.4 L546 47.6 L550 48.4 L554 47.6 L558 45.4 L559 66 Z" fill="#5D6B85"></path><rect x="559" y="26" width="186" height="40" fill="#3FB36B"></rect><rect x="746" y="42" width="93" height="24" fill="#8A8F98"></rect><rect x="839" y="26" width="186" height="40" fill="#3FB36B"></rect><rect x="1026" y="42" width="93" height="24" fill="#8A8F98"></rect><path d="M1119 66 L1119 33 L1212 44 L1212 66 Z" fill="#3D8FD6"></path><rect x="187" y="0" width="2" height="66" fill="{TEXT}"></rect></svg>
<div style="display: flex; justify-content: space-between">{"".join(muted(t, 12) for t in ["0h00", "0h16", "0h32", "0h48", "1h05"])}</div>
</sc-if>
</section>'''), logic='''  renderVals() {
    const m = this.props.mode;
    const w = m === 'workout' || m === 'workout_free';
    return { free: !w, workout: m === 'workout', freeBlock: m === 'workout_free', height: w ? 133 : 100 };
  }''', props={"mode": {"editor": "enum", "options": ["free", "workout", "workout_free"], "default": "free"}}, w=1248, h=100))

write("UiTimeOfDay.dc.html", page("HUD time of day", hud_card(f'''<section aria-label="Time of day" style="width: 380px; box-sizing: border-box; padding: 11px 14px; display: flex; flex-direction: column; gap: 8px; font-family: 'Barlow', sans-serif; color: {TEXT}">
<div style="display: flex; justify-content: space-between; align-items: center"><span style="font-size: 16px">Time of day</span>{muted("Pick before you start · hides when you pedal")}</div>
<div style="display: flex; gap: 8px"><sc-for list="{{{{times}}}}" as="t" hint-placeholder-count="3"><button onClick="{{{{t.pick}}}}" style="{{{{t.style}}}}">{{{{t.label}}}}</button></sc-for></div>
</section>'''), logic=f'''  constructor(props) {{ super(props); this.state = {{ time: 'Morning' }}; }}
  renderVals() {{
    const times = ['Morning', 'Golden hour', 'Night'].map((label) => ({{ label,
      style: "height: 44px; padding: 0 14px; border-radius: 18px; {D}; font-size: 19px; " + (label === this.state.time ? 'background: {BRAND}; color: {BG}' : 'background: {RAISED}; color: {MUTED}'),
      pick: () => this.setState({{ time: label }}) }}));
    return {{ times }};
  }}''', w=380, h=96))

# ---------------------------------------------------------------- screens
def menu(title, body, footer="", band="", width=960, logic=None, props=None):
    x = (1280 - width) // 2
    b = band or imp("UiTitleBand", width, 60, title=title, width=width)
    return page(title, f'''<div style="position: relative; width: 1280px; height: 720px; overflow: hidden; font-family: 'Barlow', sans-serif; color: {TEXT}">
{place(0, 0, imp("UiBackdrop", 1280, 720))}
{place(x, 24, b)}
<div style="position: absolute; left: {x}px; top: 96px; width: {width}px; height: 540px; display: flex; flex-direction: column; gap: 10px">
{body}
</div>
{place(x, 651, footer or imp("UiFooter", width, 48, width=width))}
</div>''', logic=logic, props=props)

def overlay(base, modal, title):
    return page(title, f'''<div style="position: relative; width: 1280px; height: 720px; overflow: hidden; font-family: 'Barlow', sans-serif; color: {TEXT}">
{place(0, 0, imp(base, 1280, 720))}
<div style="position: absolute; left: 0; top: 0">{modal}</div>
</div>''')

def modal_frame(title, body, buttons, width=520, top=None):
    head = f'''<div style="position: relative; height: 40px"><div aria-hidden="true" style="position: absolute; left: 0; top: 0; right: 0; bottom: 0; clip-path: polygon(0 0, 100% 0, calc(100% - 3px) 100%, 3px 100%); background: {BRAND}"><div style="position: absolute; top: 0; right: 0; bottom: 0; width: 35%; clip-path: polygon(14% 0, 100% 0, 100% 100%, 0 100%); background: {BRAND_DARK}"></div></div><h2 style="position: relative; margin: 0; padding: 6px 22px; {D}; font-size: 22px; text-transform: uppercase; text-shadow: 0 3px 0 rgba(30, 70, 22, 0.9)">{title}</h2></div>'''
    return f'''<div style="width: 1280px; height: 720px; background: rgba(14, 23, 41, 0.78); display: flex; align-items: center; justify-content: center">
<div role="dialog" aria-label="{title}" style="width: {width}px; background: {PANEL}; border-radius: 4px; overflow: hidden; {SHADOW}">{head}
<div style="padding: 24px; display: flex; flex-direction: column; gap: 14px">{body}<div style="display: flex; justify-content: flex-end; gap: 12px">{buttons}</div></div></div></div>'''

def modal_imp(title, text, buttons, close):
    return imp("UiModal", 1280, 720, title=title, text=text, buttons=buttons, close=close)

# Home
mb = lambda label, count, href, primary=False: (
    f'<a href="{href}" style="box-sizing: border-box; width: 428px; height: 70px; display: flex; align-items: center; justify-content: center; background: {ACCENT}; color: {BG}; {D}; font-size: 28px; text-transform: uppercase; border-radius: 3px; transform: skewX(-4.6deg) rotate(-1deg)"><span style="transform: skewX(4.6deg)">{label}</span></a>' if primary else
    f'<a href="{href}" style="position: relative; box-sizing: border-box; width: 400px; height: 58px; display: flex; align-items: center; justify-content: center; background: {BRAND_DARK}; color: {TEXT}; {D}; font-size: 28px; text-transform: uppercase; border-radius: 3px; transform: skewX(-4.6deg); text-shadow: 0 2px 0 rgba(5, 10, 20, 0.3)"><span style="transform: skewX(4.6deg)">{label}</span>{"<span style=" + chr(34) + "position: absolute; right: 22px; font-size: 13px; font-weight: 600; font-family: Barlow, sans-serif; transform: skewX(4.6deg)" + chr(34) + ">" + count + "</span>" if count else ""}</a>')
write("Home.dc.html", page("Home", f'''<div style="position: relative; width: 1280px; height: 720px; overflow: hidden; font-family: 'Barlow', sans-serif; color: {TEXT}; background: {BG}">
<img src="/_blob/{BLOB["home"]}" alt="" style="position: absolute; left: 0; top: 0; width: 1280px; height: 720px; object-fit: cover; opacity: 0.7">
<div style="position: absolute; left: 0; top: 140px; width: 1280px; display: flex; flex-direction: column; align-items: center; gap: 6px">
<h1 style="margin: 0; {D}; font-size: 72px; text-shadow: 0 5px 0 {BRAND_DARK}">ROULIBRR</h1>
{muted("Indoor cycling, fully offline.")}
</div>
<nav aria-label="Main menu" style="position: absolute; left: 426px; top: 252px; width: 428px; display: flex; flex-direction: column; align-items: center; gap: 10px">
{mb("Ride", "", "Main.dc.html", True)}{mb("Workouts", "22", "Workouts.dc.html")}{mb("Routes", "4", "Routes.dc.html")}{mb("History", "1", "History.dc.html")}{mb("My rider", "", "#")}
</nav>
<div style="position: absolute; right: 24px; top: 24px; display: flex; flex-direction: column; align-items: flex-end; gap: 8px">
<a href="SettingsDevices.dc.html" style="height: 44px; padding: 0 16px; display: flex; align-items: center; gap: 6px; border-radius: 22px; background: rgba(14, 23, 41, 0.85); color: {MUTED}; {D}; font-size: 19px">{icon("trainer", 20)}NO TRAINER CONNECTED ›</a>
<div style="display: flex; gap: 8px; align-items: center">{btn("Profile", "SettingsProfile.dc.html")}{btn("Devices", "SettingsDevices.dc.html")}<a href="Profiles.dc.html" aria-label="Who's riding? Flo" style="width: 44px; height: 44px; border-radius: 3px; background: #FFE02A; color: {BG}; display: flex; align-items: center; justify-content: center; {D}; font-size: 24px">F</a></div>
</div>
<div style="position: absolute; left: 24px; top: 668px; display: flex; align-items: center; gap: 6px"><img src="/_blob/{BLOB["enter"]}" alt="Enter" style="width: 30px; height: 30px">{muted("Select")}</div>
<div style="position: absolute; right: 24px; top: 652px; display: flex; align-items: center; gap: 12px">{btn("Try the demo", "HomeDemo.dc.html")}{btn("Credits", "Credits.dc.html")}{muted("v0.1.0")}</div>
</div>'''))

demo_rows = "".join(f'<button style="box-sizing: border-box; width: 100%; height: 44px; padding: 0 14px; text-align: left; border-radius: 18px; {D}; font-size: 19px; background: {BRAND if i == 0 else RAISED}; color: {BG if i == 0 else MUTED}">{t}</button>' for i, t in enumerate(["Free ride", "Sweet Spot 3x12", "Alpe d'Huez"]))
write("HomeDemo.dc.html", overlay("Home", modal_frame("Try the demo", f'<p style="margin: 0; font-size: 16px">15 minutes on the simulated trainer, pedalling on its own.</p>{demo_rows}{muted("Nothing is saved.")}',
    btn("Cancel", "Home.dc.html") + btn("Start demo", "InRide.dc.html", "primary")), "Try the demo"))
write("HomeRecovery.dc.html", overlay("Home", modal_imp("Unfinished ride", "An unfinished ride of about 42 min was found.", "Discard:danger|Save|Continue:primary", "Home.dc.html"), "Unfinished ride"))

# Profiles (Who's riding?)
def tile(letter, colour, name, detail, href, focus=False, add=False, size=132):
    sq_st = f"width: {size}px; height: {size}px; border-radius: {round(size * 0.076)}px; display: flex; align-items: center; justify-content: center; {D}; font-size: {round(size * 0.545)}px"
    if add:
        sq_st += f"; box-sizing: border-box; background: rgba(30, 50, 83, 0.45); border: 2px solid {BORDER}; color: {MUTED}"
    else:
        sq_st += f"; background: {colour}; color: {BG}"
    if focus:
        sq_st += f"; outline: 4px solid {TEXT}; outline-offset: 8px"
    d = muted(detail) if detail else ""
    nm = f'<span style="font-size: 20px; font-weight: 600">{name}</span>' if name else ""
    return f'<a href="{href}" style="display: flex; flex-direction: column; align-items: center; gap: 12px; width: 150px; color: {TEXT}"><span style="{sq_st}">{letter}</span>{nm}{d}</a>'
write("Profiles.dc.html", menu("Who's riding?", f'''<div style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 32px">
<div style="display: flex; gap: 28px">{tile("F", "#FFE02A", "Flo", "FTP 200", "Home.dc.html", True)}{tile("A", "#469C3D", "Anna", "FTP 200", "Home.dc.html")}{tile("+", None, "Add rider", "", "AddProfile.dc.html", add=True)}</div>
{btn("Manage profiles", "SettingsProfile.dc.html")}
</div>'''))

swatches = "".join(f'<button aria-label="Colour {i + 1}" style="width: 44px; height: 44px; border-radius: 22px; background: {c}; {"box-shadow: inset 0 0 0 2px " + TEXT if i == 2 else ""}"></button>' for i, c in enumerate(["#FFE02A", "#469C3D", "#3390DB", "#E68A2E", "#DE4A3D", "#A57FE0"]))
write("AddProfile.dc.html", overlay("Profiles", modal_frame("New rider", f'''<p style="margin: 0; font-size: 16px">Add a profile for someone who rides on this trainer.</p>
<div style="display: flex; gap: 16px; align-items: flex-end"><span style="width: 84px; height: 84px; border-radius: 6px; background: #3390DB; color: {BG}; display: flex; align-items: center; justify-content: center; {D}; font-size: 46px">?</span>{field("Name", placeholder="Rider name")}</div>
{muted("Colour")}<div style="display: flex; gap: 12px">{swatches}</div>
<div style="height: 1px; background: {BORDER}"></div>
<div style="display: flex; gap: 24px">{field("FTP (optional)", placeholder="200", unit="W")}{field("Weight (optional)", placeholder="75", unit="kg")}</div>
{muted("Don't know your FTP? Leave it empty and take the ramp test later to measure it.")}''', btn("Cancel", "Profiles.dc.html") + btn("Save rider", "Home.dc.html", "primary")), "New rider"))

# Settings — Profile (three tabs)
rider_tab = f'''<div style="display: flex; align-items: center; gap: 12px"><span style="width: 52px; height: 52px; border-radius: 4px; background: #FFE02A; color: {BG}; display: flex; align-items: center; justify-content: center; {D}; font-size: 28px">F</span>
<div style="flex: 1; display: flex; flex-direction: column">{section("Rider")}{muted("Stored only on this device.")}</div>{btn("Switch rider", "Profiles.dc.html")}</div>
{field("Name", value="Flo")}
<div style="display: flex; gap: 12px">{field("Rider weight", "64.0", unit="kg")}{field("Bike weight", "8.0", unit="kg")}</div>
<div style="display: flex; gap: 12px">{field("FTP", "200", unit="W")}{field("Max heart rate", placeholder="optional", unit="bpm")}</div>
{list_row("Take the FTP test", "FTP sets every workout target", href="RideWorkout.dc.html", lead=f'<span style="color: {MUTED}">{icon("bolt", 20)}</span>')}
<div style="display: flex; gap: 12px"><div style="flex: 1; display: flex; flex-direction: column; gap: 2px">{muted("Units")}<div style="display: flex; gap: 4px; padding: 4px; border-radius: 22px; background: rgba(14, 23, 41, 0.8)">{chip("Metric", True, "flex: 1")}{chip("Imperial", False, "flex: 1")}</div></div>
<div style="flex: 1; display: flex; flex-direction: column; gap: 2px">{muted("Language")}<button style="height: 44px; padding: 0 14px; display: flex; align-items: center; justify-content: space-between; background: {RAISED}; color: {TEXT}; border-radius: 3px; {D}; font-size: 19px">English <span>⌄</span></button></div></div>
<div style="height: 30px"></div>
<div>{btn("Delete profile", "ProfileDelete.dc.html", "danger", "trash")}</div>'''
sound_rows = "".join(row(n, slider(v) + f'<span style="width: 34px; text-align: right; {D}; font-size: 20px">{v}</span>') for n, v in [("Music", 60), ("Ambient", 60), ("Cues", 80)]) + row("Mute", switch(False, "Mute"), 58)
sound_tab = section("Sound") + sound_rows  # the ride's Settings window keeps its headings
graphics_rows = muted("Quality") + f'<div style="display: flex; gap: 4px; padding: 4px; border-radius: 22px; background: rgba(14, 23, 41, 0.8)">{chip("Low", False, "flex: 1")}{chip("Medium", True, "flex: 1")}{chip("High", False, "flex: 1")}</div>' + list_row("Pick for this computer") + muted("Best quality this computer runs smoothly") + row("FPS counter", switch(False, "FPS counter"), 58) + row("Reduce motion", switch(False, "Reduce motion"), 58) + row("Full screen", switch(True, "Full screen"), 58)
write("SettingsProfile.dc.html", menu("Profile", f'''<div style="align-self: center; width: 660px; display: flex; flex-direction: column">{f"""
<sc-if value="{{{{rider}}}}" hint-placeholder-val="{{{{true}}}}"><div style="display: flex; flex-direction: column; gap: 10px">{rider_tab}</div></sc-if>
<sc-if value="{{{{sound}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display: flex; flex-direction: column; gap: 10px">{sound_rows}</div></sc-if>
<sc-if value="{{{{graphics}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display: flex; flex-direction: column; gap: 10px">{graphics_rows}</div></sc-if>"""}</div>''',
    band=imp("UiTitleBand", 960, 60, title="Profile", width=960, tabs="Rider|Sound|Graphics", on_tab="{{pickTab}}"),
    footer=imp("UiFooter", 960, 48, width=960, main="Done", main_href="Home.dc.html"),
    logic='''  constructor(props) { super(props); this.state = { tab: 0 }; }
  renderVals() {
    const t = this.state.tab;
    return { rider: t === 0, sound: t === 1, graphics: t === 2, pickTab: (i) => this.setState({ tab: i }) };
  }'''))
write("ProfileDelete.dc.html", overlay("SettingsProfile", modal_imp("Delete", "Delete Flo? Their rides and settings are deleted too.", "Cancel|Delete:danger", "SettingsProfile.dc.html"), "Delete profile"))

# Settings — Devices: a tile per slot names its device (or the last one used); the Scan switch is the only scan control
def dev_tile(ic, caption, name="", last=False):
    shown = (f'<span style="{D}; font-size: 20px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">{name}</span>' if name
             else f'<span style="{D}; font-size: 20px; color: {MUTED}">Not connected</span>')
    extra = (muted("Last used") + f'<div style="display: flex">{btn("Reconnect", None, "hud", extra="flex: 1")}</div>') if last else ""
    return f'''<div style="flex: 1; min-width: 0; box-sizing: border-box; padding: 10px 14px; background: {ROW}; border-radius: 3px; display: flex; flex-direction: column; gap: 6px">
<div style="display: flex; align-items: center; gap: 6px; color: {MUTED}">{icon(ic, 20)}<span style="font-size: 13px; font-weight: 600; text-transform: uppercase">{caption}</span></div>
{shown}{extra}</div>'''
devices_tab = f"""<div style="display: flex; align-items: center; gap: 8px"><span style="flex: 1; font-size: 16px; color: {OK}">Scanning for Bluetooth devices...</span>
<span style="display: flex; align-items: center; gap: 8px; {D}; font-size: 19px">{icon("bluetooth", 22)}Scan {switch(True, "Scan")}</span></div>
<div style="display: flex; gap: 8px">{dev_tile("trainer", "Trainer / power", "KICKR CORE 9720", True)}{dev_tile("heart", "Heart rate")}{dev_tile("controller", "Controller", "Zwift Click", True)}</div>
{row("Show all devices", switch(False, "Show all devices"), 58)}{muted("For devices that don't show up, for example on a Chromebook.")}
<div>{btn("Use the simulated trainer")}</div>"""
riding_tab = f"""<div style="padding: 10px 14px; background: {ROW}; border-radius: 3px; display: flex; flex-direction: column; gap: 6px"><div style="display: flex; align-items: center; gap: 12px"><span style="font-size: 16px">Grade difficulty</span><span style="flex: 1">{slider(50, 470)}</span><span style="{D}; font-size: 32px">50 %</span></div>{muted("How much of a road's gradient the trainer makes you feel on routes.")}</div>
<div style="padding: 10px 14px; background: {ROW}; border-radius: 3px; display: flex; flex-direction: column; gap: 6px"><div style="display: flex; align-items: center"><span style="flex: 1; font-size: 16px">Virtual shifting</span>{switch(True, "Virtual shifting")}</div>{muted("For Zwift Cog and other single-speed bikes: on routes, the app holds a virtual gear. Shift with a controller, Page Up/Down or the HUD's gear buttons.")}</div>
{list_row("Trainer details", "", trail=f'<span style="color: {MUTED}">{icon("chevron-down", 20)}</span>')}{muted("trainer mass off · max grade 6 %")}
{list_row("Supported trainers", "", href="SupportedTrainers.dc.html", lead=f'<span style="color: {MUTED}">{icon("list", 20)}</span>', trail=f'<span style="color: {MUTED}">{icon("chevron", 20)}</span>')}"""
write("SettingsDevices.dc.html", menu("Devices", f'''<div style="align-self: center; width: 720px; display: flex; flex-direction: column; gap: 10px">
<sc-if value="{{{{devices}}}}" hint-placeholder-val="{{{{true}}}}"><div style="display: flex; flex-direction: column; gap: 10px">{devices_tab}</div></sc-if>
<sc-if value="{{{{riding}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display: flex; flex-direction: column; gap: 10px">{riding_tab}</div></sc-if>
</div>''', band=imp("UiTitleBand", 960, 60, title="Devices", width=960, tabs="My devices|Riding", on_tab="{{pickTab}}"),
    footer=imp("UiFooter", 960, 48, width=960, main="Done", main_href="Home.dc.html"),
    logic='''  constructor(props) { super(props); this.state = { tab: 0 }; }
  renderVals() {
    const t = this.state.tab;
    return { devices: t === 0, riding: t === 1, pickTab: (i) => this.setState({ tab: i }) };
  }'''))
write("DevicesPicker.dc.html", overlay("SettingsDevices", modal_frame("Pick a trainer", f'''{muted("Wake it by turning the pedals, then pick it from the list.")}
{list_row("KICKR CORE 9720", "Smart trainer", lead=f'<span>{icon("trainer", 22)}</span>', trail=f'<span style="color: {MUTED}">{icon("signal-3", 22)}</span>')}''',
    btn("Close", "SettingsDevices.dc.html")), "Pick a trainer"))

# Workouts: search, goal and length up front, the rest behind More filters; repeated blocks folded
dd = lambda t, w: f'<button style="width: {w}px; height: 44px; padding: 0 14px; display: flex; align-items: center; justify-content: space-between; background: {RAISED}; color: {TEXT}; border-radius: 3px; {D}; font-size: 19px">{t}<span>⌄</span></button>'
mini = lambda c: f'<svg aria-hidden="true" width="96" height="30" viewBox="0 0 96 30"><path d="M0 30 L0 22 L30 18 L30 30 Z" fill="#3D8FD6"></path><rect x="30" y="12" width="18" height="18" fill="{c}"></rect><rect x="48" y="20" width="8" height="10" fill="#8A8F98"></rect><rect x="56" y="12" width="18" height="18" fill="{c}"></rect><rect x="74" y="20" width="22" height="10" fill="#8A8F98"></rect></svg>'
def wrow(name, info, colour, sel=False, star=False):
    fg = BG if sel else TEXT
    return f'''<button style="box-sizing: border-box; width: 100%; height: 62px; flex: none; padding: 0 16px 0 8px; display: flex; align-items: center; gap: 12px; text-align: left; border-radius: 3px; background: {BRAND if sel else "rgba(30, 50, 83, 0.7)"}; color: {fg}">
<span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 16px; font-weight: 600">{name}</span><span style="font-size: 13px; font-weight: 600; opacity: 0.7">{info}</span></span>{mini(colour)}<span aria-label="Favourite" style="font-size: 26px; color: {"#F6C619" if star else MUTED}">{"★" if star else "☆"}</span></button>'''
dot = lambda c: f'<span style="width: 10px; height: 10px; background: {c}"></span>'
blocks = "".join(f'<span style="display: flex; align-items: center; gap: 8px; font-size: 16px"><span style="display: flex; gap: 2px">{"".join(dot(c) for c in cs)}</span>{t}</span>' for cs, t in [(["#3D8FD6"], "10:00 at 100 to 140 W"), (["#3FB36B"], "5:00 at 160 W"), (["#EF8A3A", "#8A8F98"], "3 × 1:00 at 220 W, 2:00 at 110 W"), (["#8A8F98"], "5:00 at 120 to 90 W")])
stepper = lambda label, v: f'<div style="display: flex; align-items: center; gap: 12px"><span style="width: 96px; font-size: 16px">{label}</span><span style="box-sizing: border-box; width: 92px; height: 44px; display: flex; align-items: center; padding: 0 12px; background: {BG}; border-radius: 6px">{v}</span><span style="display: flex; flex-direction: column; color: {MUTED}; font-size: 12px; line-height: 14px">˄<br>˅</span></div>'
write("Workouts.dc.html", menu("Workouts", f'''<div style="display: flex; align-items: center; justify-content: space-between">{muted("Targets at 200 W FTP. Every number below follows your FTP.")}<div style="display: flex; gap: 8px">{btn("New workout", "WorkoutEditor.dc.html")}{btn("Import workout")}</div></div>
<div style="flex: 1; min-height: 0; display: flex; gap: 22px">
<div style="flex: 1; min-width: 0; overflow: hidden; display: flex; flex-direction: column; gap: 8px">
<label style="box-sizing: border-box; height: 44px; flex: none; display: flex; align-items: center; justify-content: space-between; padding: 0 14px; background: {BG}; border-radius: 6px; color: {MUTED}">Search by name or goal<span style="color: {TEXT}">{icon("search", 24)}</span></label>
<div style="display: flex; flex-wrap: wrap; gap: 8px">{dd("All goals", 139)}{dd("Any length", 145)}<button onClick="{{{{toggleMore}}}}" style="height: 44px; padding: 0 14px; background: {RAISED}; color: {TEXT}; border-radius: 3px; {D}; font-size: 19px; text-transform: uppercase">{{{{moreLabel}}}}</button></div>
<sc-if value="{{{{more}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display: flex; flex-wrap: wrap; gap: 8px">{dd("Any race", 130)}{dd("Any effort", 126)}{dd("Any TSS", 152)}{dd("Sort: default", 162)}</div></sc-if>
<div style="display: flex; align-items: center; justify-content: space-between">{muted("22 workouts")}{btn("Reset filters")}</div>
{wrow("Race Week Openers", "Triathlon · 29 min · 25 TSS", "#EF8A3A", True)}{wrow("TT Race Efforts", "Triathlon · 65 min · 76 TSS", "#E8C547")}{wrow("70.3 Race Pace", "Triathlon · 75 min · 71 TSS", "#3FB36B")}{wrow("Ironman Race Pace", "Triathlon · 120 min · 96 TSS", "#3D8FD6")}{wrow("First Climb", "Climbing · 40 min · 32 TSS", "#3FB36B")}
</div>
<div style="box-sizing: border-box; width: 470px; padding: 14px; background: {PANEL}; border-radius: 6px; display: flex; flex-direction: column; gap: 8px; overflow: hidden">
{muted("Triathlon · moderate")}{section("Race Week Openers")}
<div style="display: flex; gap: 22px">{"".join(f'<div style="display: flex; flex-direction: column">{muted(c)}<span><span style="{D}; font-size: 32px">{v}</span> {muted(u)}</span></div>' for c, v, u in [("Total time", "0:29:00", ""), ("Training load", "26", "TSS"), ("Intensity", "0.73", "IF"), ("Peak target", "220", "W")])}</div>
<svg role="img" aria-label="Workout chart" width="442" height="90" viewBox="0 0 442 90"><text x="4" y="12" fill="{MUTED}" font-size="12" font-family="Barlow">FTP 200 W</text><line x1="0" y1="18" x2="442" y2="18" stroke="{MUTED}" stroke-dasharray="4 4"></line><path d="M0 90 L0 56 L152 44 L152 90 Z" fill="#3D8FD6"></path><rect x="152" y="40" width="76" height="50" fill="#3FB36B"></rect><rect x="228" y="12" width="16" height="78" fill="#EF8A3A"></rect><rect x="244" y="44" width="38" height="46" fill="#8A8F98"></rect><rect x="282" y="12" width="16" height="78" fill="#EF8A3A"></rect><rect x="298" y="44" width="38" height="46" fill="#8A8F98"></rect><rect x="336" y="12" width="16" height="78" fill="#EF8A3A"></rect><path d="M352 90 L352 44 L442 52 L442 90 Z" fill="#8A8F98"></path></svg>
<div style="display: flex; justify-content: space-between">{"".join(muted(t, 12) for t in ["0:00", "7:15", "14:30", "21:45", "29:00"])}</div>
{muted("Adjust")}{stepper("Repetitions", "3")}{stepper("Work (% FTP)", "110")}{muted("Blocks")}{blocks}
<div style="display: flex; gap: 8px">{btn("Edit a copy", "WorkoutEditor.dc.html")}</div>
<div style="display: flex; gap: 8px"><label style="box-sizing: border-box; flex: 1; height: 44px; display: flex; align-items: center; padding: 0 14px; background: {BG}; border-radius: 6px; color: {MUTED}">Name for your version</label>{btn("Save as mine")}</div>
</div>
</div>''', width=1200, band=imp("UiTitleBand", 1200, 60, title="Workouts", width=1200, tabs="Favourites 0|My workouts 0|Library 22", tab=2),
    footer=imp("UiFooter", 1200, 48, width=1200, main="Start workout", main_href="RideWorkout.dc.html"),
    logic='''  constructor(props) { super(props); this.state = { more: false }; }
  renderVals() {
    const more = this.state.more;
    return { more, moreLabel: 'More filters', toggleMore: () => this.setState({ more: !more }) };
  }'''))

# Routes, History, Report, Supported trainers, Credits
routes = [("Alpe d'Huez", "15.21 km · 1126 m climbing · bundled", True), ("Chianti hills loop", "59.69 km · 1039 m climbing · bundled", False),
          ("Lac d'Annecy loop", "42.50 km · 543 m climbing · bundled", False), ("Mont Ventoux from Bédoin", "21.42 km · 1600 m climbing · bundled", False)]
write("Routes.dc.html", menu("Routes", f'''<div style="display: flex; align-items: center; justify-content: space-between">{muted("Real roads with their real gradient. Bring your own as a GPX file.")}{btn("Import GPX")}</div>
{"".join(list_row(n, d, s) for n, d, s in routes)}
<div style="flex: 1"></div>{muted("Bundled routes © OpenStreetMap contributors (ODbL), routed with BRouter, elevation from SRTM.")}''',
    footer=imp("UiFooter", 960, 48, width=960, main="Ride", main_href="Main.dc.html")))
write("History.dc.html", menu("History", f'''<div style="display: flex; gap: 8px">{list_row("Free ride", "2026-11-26 09:12 · 0:01:00 · 0.50 km · 150 W · TSS 2", href="Report.dc.html")}{btn("Delete", "HistoryDelete.dc.html", extra="height: 52px")}</div>'''))
write("HistoryDelete.dc.html", overlay("History", modal_imp("Delete", "Delete this ride?", "Cancel|Delete:danger", "History.dc.html"), "Delete this ride"))
stat = lambda c, v, u: card(f'{muted(c)}<span><span style="{D}; font-size: 64px; line-height: 64px">{v}</span> {muted(u)}</span>', "flex: 1")
bars = "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{100 - y}" fill="{c}"></rect>' for x, y, w, c in [(0, 46, 76, "#3D8FD6"), (76, 40, 130, "#3FB36B"), (206, 10, 104, "#E8C547"), (310, 42, 104, "#3D8FD6"), (414, 10, 104, "#E8C547"), (518, 42, 104, "#3D8FD6"), (622, 10, 104, "#E8C547"), (726, 42, 104, "#3D8FD6"), (830, 50, 98, "#8A8F98")])
write("Report.dc.html", menu("Chianti", f'''<div style="display: flex; gap: 10px">{stat("Distance", "25.97", "km")}{stat("Moving time", "0:45:00", "")}{stat("Average power", "162", "W")}{stat("Training load", "57", "TSS")}</div>
{list_row("More numbers", lead=f'<span style="color: {MUTED}">{icon("chevron", 16)}</span>', extra="height: 38px")}
{card(f"""{section("Power and heart rate")}<svg role="img" aria-label="Power by zone with heart rate" width="928" height="120" viewBox="0 0 928 120"><text x="840" y="12" fill="{ERR}" font-size="13" font-weight="600" font-family="Barlow">HR 60–200 bpm</text><text x="4" y="34" fill="{MUTED}" font-size="13" font-family="Barlow">FTP 200 W</text><line x1="0" y1="40" x2="928" y2="40" stroke="{MUTED}" stroke-dasharray="4 4"></line><g transform="translate(0 20)">{bars}</g><polyline points="0,44 206,36 206,26 310,26 310,46 414,46 414,26 518,26 518,46 622,46 622,26 726,26 726,46 830,46 830,52 928,52" fill="none" stroke="{ERR}" stroke-width="2"></polyline></svg>""")}
<div style="display: flex; gap: 14px">{card(section("Laps"), "flex: 1; height: 40px; overflow: hidden")}{card(section("Time in zones"), "flex: 1; height: 40px; overflow: hidden")}</div>
<div style="display: flex; justify-content: flex-end; gap: 8px">{btn("Discard", "ReportDiscard.dc.html")}{btn("Share")}{btn("Export .FIT")}</div>''',
    band=imp("UiTitleBand", 960, 60, title="Chianti", width=960, note="Friday 4 December 2026, 17:00"),
    footer=imp("UiFooter", 960, 48, width=960, main="Save", main_href="History.dc.html")))
write("ReportDiscard.dc.html", overlay("Report", modal_imp("Discard", "Discard this ride? It will not be saved.", "Cancel|Discard:danger", "Report.dc.html"), "Discard this ride"))
trainer_rows = "".join(list_row(n, f'<span style="color: {ERR if s == "Not supported" else MUTED}">{s}</span>') for n, s in [("Direto XR", "Should work"), ("Justo", "Should work"), ("Novo Force", "Not supported"), ("Suito-T", "Should work")])
write("SupportedTrainers.dc.html", menu("Supported trainers", f'''<label style="box-sizing: border-box; height: 44px; display: flex; align-items: center; padding: 0 14px; background: {BG}; border-radius: 6px; color: {MUTED}">Search by brand or model</label>
<div style="display: flex; gap: 8px">{chip("Tested (0)")}{chip("Should work (23)")}{chip("Power only (7)")}{chip("Not supported (3)")}</div>
{section("4iiii")}{list_row("Precision", "Power only")}{section("Elite")}{trainer_rows}''', footer=imp("UiFooter", 960, 48, width=960, back="SettingsDevices.dc.html")))
credit = lambda t, by, url: card(f'{section(t)}{muted(by)}<a href="{url}" style="color: {TEXT}; text-decoration: underline; font-size: 16px">{url}</a>', "height: 122px")
write("Credits.dc.html", menu("Credits", f'''{section("Bikes")}{muted("Only the generic bike is bundled; it was made for Roulibrr.")}{section("Rider and app")}
{credit("Rider skeleton (Human template)", "Scott Petrovic, Mesh2Motion · CC0 1.0", "https://github.com/scottpetrovic/mesh2motion-app")}
{credit("Barlow fonts", "The Barlow Project Authors · SIL OFL 1.1", "https://github.com/jpt/barlow")}
{credit("Godot Engine", "Godot Engine contributors · MIT", "https://godotengine.org")}'''))

# Workout editor: one row per block, repeat groups, live totals; wide and 800x480 (593x356 logical)
def ed_spin(v, w=110):
    return f'<span style="box-sizing: border-box; width: {w}px; height: 44px; display: inline-flex; align-items: center; justify-content: space-between; padding: 0 8px 0 12px; background: {BG}; border-radius: 6px; font-size: 16px">{v}<span style="display: flex; flex-direction: column; color: {MUTED}; font-size: 11px; line-height: 13px">˄<br>˅</span></span>'
def ed_kind(k, w=120):
    return f'<span style="box-sizing: border-box; width: {w}px; height: 44px; display: inline-flex; align-items: center; justify-content: space-between; padding: 0 10px 0 14px; background: {RAISED}; border-radius: 3px; {D}; font-size: 19px">{k}<span style="color: {MUTED}">{icon("chevron-down", 18)}</span></span>'
def ed_actions(group=True):
    names = [("chevron-up", "Move up"), ("chevron-down", "Move down"), ("copy", "Duplicate")] + ([("list", "Repeat with the next block")] if group else []) + [("trash", "Delete")]
    return "".join(btn("", kind="square", ic=n, aria=t) for n, t in names)
def ed_row(kind, m, sec, pcts, watts, group=True, compact=False):
    sw = 96 if compact else 110
    fields = ed_kind(kind) + ed_spin(f"{m} min", sw) + ed_spin(f"{sec} s", sw) + "".join(ed_spin(f"{p} %", sw) for p in pcts) + (muted(watts) if watts else "")
    if compact:
        return f'<div style="display: flex; flex-direction: column; gap: 6px"><div style="display: flex; flex-wrap: wrap; align-items: center; gap: 6px">{fields}</div><div style="display: flex; gap: 4px">{ed_actions(group)}</div></div>'
    return f'<div style="display: flex; align-items: center; gap: 6px">{fields}<span style="flex: 1"></span>{ed_actions(group)}</div>'
def ed_group(times, rows):
    return f'<div style="box-sizing: border-box; padding: 11px 14px; background: {PANEL}; border-radius: 6px; display: flex; flex-direction: column; gap: 8px"><div style="display: flex; align-items: center; gap: 8px">{section("Repeat")}{ed_spin("× " + str(times), 96)}<span style="flex: 1"></span>{btn("Ungroup")}</div>{rows}</div>'
ED_CHART = '<svg role="img" aria-label="Workout chart" width="{w}" height="{h}" viewBox="0 0 900 90" preserveAspectRatio="none" style="display: block"><line x1="0" y1="30" x2="900" y2="30" stroke="#98A6C0" stroke-dasharray="4 4"></line><path d="M0 90 L0 60 L80 50 L80 90 Z" fill="#3D8FD6"></path><rect x="80" y="36" width="96" height="54" fill="#3FB36B"></rect><rect x="176" y="57" width="32" height="33" fill="#8A8F98"></rect><rect x="208" y="36" width="96" height="54" fill="#3FB36B"></rect><rect x="304" y="57" width="32" height="33" fill="#8A8F98"></rect><rect x="336" y="36" width="96" height="54" fill="#3FB36B"></rect><rect x="432" y="57" width="32" height="33" fill="#8A8F98"></rect><path d="M464 90 L464 51 L504 63 L504 90 Z" fill="#8A8F98"></path></svg>'
ed_stats = lambda size: "".join(f'<div style="display: flex; flex-direction: column">{muted(c)}<span><span style="{D}; font-size: {size}px">{v}</span> {muted(u)}</span></div>' for c, v, u in [("Time", "1:03:00", ""), ("Load", "68", "TSS"), ("Intensity", "0.81", "IF")])
ed_wide_rows = (ed_row("Ramp", 10, 0, [50, 75], "100 to 150 W")
    + ed_group(3, ed_row("Steady", 12, 0, [90], "180 W", False) + ed_row("Steady", 4, 0, [55], "110 W", False))
    + ed_row("Ramp", 5, 0, [65, 45], "130 to 90 W", False)
    + f'<div style="display: flex; gap: 8px">{btn("Add steady")}{btn("Add ramp")}{btn("Add free ride")}</div>')
write("WorkoutEditor.dc.html", menu("New workout", f'''<div style="display: flex; align-items: flex-end; gap: 16px">{field("Name", "Sweet Spot 3x12 (copy)")}<div style="display: flex; gap: 18px">{ed_stats(32)}</div></div>
{ED_CHART.format(w=900, h=90)}
<div style="flex: 1; min-height: 0; overflow: hidden; display: flex; flex-direction: column; gap: 8px">{ed_wide_rows}</div>''', width=900,
    band=imp("UiTitleBand", 900, 60, title="New workout", width=900),
    footer=imp("UiFooter", 900, 48, width=900, main="Save", main_href="Workouts.dc.html")))
ed_compact_rows = ed_row("Ramp", 10, 0, [50, 75], "", compact=True) + ed_group(3, ed_row("Steady", 12, 0, [90], "180 W", False, True))
write("WorkoutEditorCompact.dc.html", page("New workout, 800×480", f'''<div style="position: relative; width: 593px; height: 356px; overflow: hidden; font-family: 'Barlow', sans-serif; color: {TEXT}; background: {BG}">
<div style="position: absolute; left: 16px; top: 12px; width: 561px; height: 40px; display: flex; align-items: center; padding-left: 20px; box-sizing: border-box; background: {BRAND}; clip-path: polygon(0 0, 100% 0, calc(100% - 4px) 100%, 4px 100%)"><span style="{D}; font-size: 26px; text-transform: uppercase; color: {TEXT}">New workout</span></div>
<div style="position: absolute; left: 16px; top: 62px; width: 561px; height: 228px; overflow: hidden; display: flex; flex-direction: column; gap: 8px">
{field("Name", "Sweet Spot 3x12 (copy)")}<div style="display: flex; gap: 18px">{ed_stats(22)}</div>{ED_CHART.format(w=561, h=40)}{ed_compact_rows}
</div>
<div style="position: absolute; left: 16px; top: 300px; display: flex; align-items: center; gap: 12px">{btn("Back", "Workouts.dc.html")}{btn("Save", "Workouts.dc.html", "primary")}</div>
</div>''', w=593, h=356))

# Ride HUD screens
def ride(title, mode="riding", metrics=None, workout=False, extra="", grade=None):
    m = metrics or {}
    g = grade or dict(grade="none")  # workouts: no grade readout in the lap card
    mw = 558 if workout else 540
    mx = (1280 - mw) // 2
    tod = place(450, 196, imp("UiTimeOfDay", 380, 96)) if mode == "before" else ""
    return page(title, f'''<div style="position: relative; width: 1280px; height: 720px; overflow: hidden; font-family: 'Barlow', sans-serif; color: {TEXT}; background: #7fb2e6">
<img src="/_blob/{BLOB["world"]}" alt="" style="position: absolute; left: 0; top: 0; width: 1280px; height: 720px; object-fit: cover">
{place(16, 16, imp("UiHudControls", 290, 44, mode=mode))}
{place(mx, 16, imp("UiHudMetrics", mw, 176, **m))}
{place(1092, 16, imp("UiHudView", 172, 44))}
{tod}
{place(16, 447 if workout else 430, imp("UiLapCard", 250, 122 if workout else 172, time="0:02" if mode != "before" else "0:00", **g))}
{place(976, (232 if workout == "free" else 258) if workout else 346, imp("UiTrainerCard", 288, (340 if workout == "free" else 314) if workout else 258, mode=("free" if workout == "free" else "intensity") if workout else "gear", effort=185 if mode != "before" else 0))}
{place(16, 572 if workout else 605, imp("UiPowerStrip", 1248, 133 if workout else 100, mode=("workout_free" if workout == "free" else "workout") if workout else "free"))}
{extra}
</div>''')
climb = dict(power="152", zone="#3FB36B", sub="76 % FTP · 2.4 W/kg", marker=52, speed="9.1", cadence="90", time="0:00:02", distance="0.00",
             banner="3.57 km to the top · 156 m to climb · 0:02")
write("Main.dc.html", ride("Ride — before start", "before", dict(banner="Start pedalling to begin"), grade=dict(grade="0", ele="744 m", climbed="0 m")))
write("InRide.dc.html", ride("Ride — riding", "riding", climb, grade=dict(grade="8.9", ele="159 m", climbed="5 m")))
write("RidePaused.dc.html", ride("Ride — paused", "paused", dict(climb, speed="0.0", banner="Paused · Start pedalling to resume"), grade=dict(grade="-0.1", ele="718 m", climbed="0 m")))
write("RideWorkout.dc.html", ride("Ride — workout", "riding", dict(power="71", unit="/ 100 W", sub="36 % FTP · 1.1 W/kg", marker=18, speed="4.1", cadence="90",
    time="0:00:02", distance="0.00", banner="Sweet Spot 3x12 · easy · 9:58 left · target 100 W", next="Next: 12:00 tempo at 180 W"), workout=True))
write("RideWorkoutFree.dc.html", ride("Ride — workout, free ride block", "riding", dict(power="153", zone="#3FB36B", unit="", sub="Ride by effort", marker=52, speed="8.2",
    cadence="90", time="0:00:03", distance="0.00", banner="Free Ride + Sweet Spot · free ride · 19:58 left", next="Next: 10:00 tempo at 180 W"), workout="free"))
settings_body = f'''<div style="height: 400px; overflow: hidden; display: flex; flex-direction: column; gap: 6px; padding-right: 8px">{sound_tab}{section("Graphics &amp; display")}{muted("Quality")}
<div style="display: flex; gap: 4px; padding: 4px; border-radius: 22px; background: rgba(14, 23, 41, 0.8)">{chip("Low", False, "flex: 1")}{chip("Medium", True, "flex: 1")}{chip("High", False, "flex: 1")}</div>{list_row("Pick for this computer")}</div>'''
write("RideSettings.dc.html", overlay("Main", modal_frame("Settings", settings_body, btn("Close", "Main.dc.html", "primary")), "Ride settings"))
keys = [(["up", "pageup"], "Harder: gear up, more effort or +"), (["down", "pagedown"], "Easier: gear down, less effort or –"), (["space"], "Pause or resume the ride"),
        (["l"], "Start a new lap"), (["v"], "Next camera view"), (["question"], "Show or hide this list")]
key_rows = "".join('<div style="display: flex; align-items: center; gap: 4px">' + "".join(f'<img src="/_blob/{BLOB[k]}" alt="{k}" style="width: 30px; height: 30px">' for k in ks) + f'<span style="margin-left: 4px; font-size: 16px">{t}</span></div>' for ks, t in keys)
write("RideKeys.dc.html", overlay("Main", f'''<div style="position: absolute; left: 476px; top: 200px; width: 327px">{card(section("Keys") + key_rows + '<div style="display: flex; justify-content: flex-end">' + btn("Close", "Main.dc.html") + "</div>", "gap: 6px")}</div>''', "Ride keys"))

# Reference screenshots
REFS = {}
for key, blob in SHOTS.items():
    name = "Ref_" + "".join(p.capitalize() for p in key.split("_")) + ".dc.html"
    REFS[key] = name
    write(name, page("Screenshot · " + key.replace("_", " "), f'<img src="/_blob/{blob}" alt="Screenshot of the app: {key.replace("_", " ")}" style="display: block; width: 1280px; height: 720px">'))

for name, content in FILES.items():
    open(f"{ROOT}/{name}", "w").write(content)
json.dump(REFS, open(OUT + "/refs.json", "w"))
print(len(FILES), "files")
