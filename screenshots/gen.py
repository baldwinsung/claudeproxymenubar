#!/usr/bin/env python3
"""Mock-ups for the README (made-up node names). Run: python3 gen.py  (needs chromium)"""
import pathlib, subprocess, tempfile

BG = ("radial-gradient(circle at 15% 85%,#4a2f5a 0,transparent 45%),"
      "radial-gradient(circle at 85% 20%,#1f4d5c 0,transparent 45%),linear-gradient(135deg,#222b45,#271e36)")
CSS = """body{margin:0;overflow:hidden;color:#eee;font:23px/1 -apple-system,Inter,"Segoe UI",Helvetica,Arial,sans-serif;background:%s}
.bar{height:52px;background:rgba(20,20,28,.85);display:flex;align-items:center;justify-content:flex-end;padding-right:28px;gap:60px}
.ico{background:rgba(255,255,255,.18);border-radius:9px;padding:6px 14px;display:inline-flex;align-items:center;gap:10px;font-weight:600}
.menu{position:absolute;left:230px;top:62px;width:460px;background:rgba(40,40,44,.97);border:1px solid #555;border-radius:14px;padding:10px;box-shadow:0 20px 50px rgba(0,0,0,.5)}
.i{padding:12px 20px;display:flex;justify-content:space-between}.d{color:#b4b4bb;font-size:21px;padding:10px 20px}
.sel{background:#2f6fde;border-radius:8px}.sep{height:1px;background:#4a4a50;margin:8px 20px}.k{color:#bbb}
""" % BG
SVG = '<svg width="%d" height="%d" viewBox="0 0 24 24">%s</svg>'
ICON = {
    "allowed": '<rect x="1" y="1" width="22" height="22" rx="5" fill="#32d74b"/><path d="M6 12.5l4 4 8-9" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>',
    "blocked": '<circle cx="12" cy="12" r="11" fill="#ff453a"/><rect x="5" y="10" width="14" height="4" rx="1" fill="#fff"/>',
    "warning": '<path d="M12 2l11 20H1z" fill="#ffd60a" stroke="#ffd60a" stroke-width="2" stroke-linejoin="round"/><path d="M12 9v6M12 18.5v.1" stroke="#222" stroke-width="2.6" stroke-linecap="round"/>',
}
def icon(n, s=26): return SVG % (s, s, ICON[n])
def chip(n): return f'<span class="ico">Claude {icon(n)}</span>'

def shot(name, w, h, body, extra=""):
    with tempfile.TemporaryDirectory() as d:
        page = pathlib.Path(d, "p.html")
        page.write_text(f'<!DOCTYPE html><meta charset="utf-8"><style>{CSS}body{{width:{w}px;height:{h}px;{extra}}}</style>{body}')
        out = pathlib.Path(__file__).resolve().parent / name
        subprocess.run(["chromium", "--headless", "--no-sandbox",  # only renders the pages built here
                         f"--window-size={w},{h}", f"--screenshot={out}", page.as_uri()],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

col = "display:flex;flex-direction:column;align-items:center;justify-content:center"
pill = "display:flex;align-items:center;gap:11px;font-size:22px;background:rgba(255,255,255,.09);border:1px solid rgba(255,255,255,.16);border-radius:40px;padding:12px 22px"
shot("banner.png", 1280, 400,
     f'<h1 style="font-size:70px;margin:0;display:flex;align-items:center;gap:26px">{icon("blocked",74)}ClaudeProxyMenuBar</h1>'
     '<p style="font-size:32px;color:#c9c9d6;margin:28px 0 40px">A kill switch for Claude Code, in your Mac menu bar.</p>'
     '<div style="display:flex;gap:18px">' + "".join(f'<span style="{pill}">{icon(n,24)}{t}</span>' for n, t in
         [("allowed", "Allowed"), ("blocked", "Blocked at the proxy"), ("warning", "Can\'t be sure")]) + "</div>", col)

menu = ('<div class="bar">' + chip("blocked") + '<span>Wed 9:41 AM</span></div><div class="menu">'
        '<div class="d">proxy1.example: blocked</div><div class="d">proxy2.example: blocked</div><div class="sep"></div>'
        '<div class="i"><span>Block Claude</span></div><div class="i sel"><span>Allow Claude…</span></div>'
        '<div class="i"><span>Refresh</span></div><div class="i"><span>Quit</span><span class="k">⌘Q</span></div></div>')
shot("claudeproxymenubar.png", 920, 480, menu)

card = "background:rgba(20,20,28,.7);border-radius:16px;padding:24px 0;width:280px;display:flex;flex-direction:column;align-items:center;gap:18px"
shot("states.png", 920, 180, "".join(
    f'<div style="{card}">{chip(n)}<div style="font-size:19px;color:#c9c9d6">{t}</div></div>' for n, t in
    [("allowed", "both nodes allow"), ("blocked", "both nodes block"), ("warning", "mixed or unreachable")]),
    "display:flex;align-items:center;justify-content:center;gap:20px")

btn = "flex:1;text-align:center;padding:14px;border-radius:10px;font-size:21px"
shot("confirm.png", 920, 340,
     '<div style="width:420px;background:#2c2c31;border:1px solid #555;border-radius:18px;padding:30px;box-shadow:0 20px 50px rgba(0,0,0,.5);text-align:center">'
     f'{icon("warning",72)}<p style="font-weight:600;line-height:1.4;margin:20px 0 28px">Allow Claude back through<br>the proxy?</p>'
     f'<div style="display:flex;gap:14px"><div style="{btn};background:#2f6fde">Cancel</div><div style="{btn};background:#55555c">Allow</div></div></div>', col)
