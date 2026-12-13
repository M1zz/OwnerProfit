#!/usr/bin/env python3
"""앱스토어 제출용 스크린샷: 원본 캡처에 헤드라인을 얹는다 (HTML → 헤드리스 Chrome).

사용: make_marketing_screenshots.py [ko|en]   (없으면 ko)

원본  docs/screenshots/raw/<iphone|ipad>/NN-….png      ko (scripts/take_screenshots.sh 가 찍는다)
      docs/screenshots/raw/en/<iphone|ipad>/NN-….png   en
제출본 docs/screenshots/marketing/<언어>/NN-….png        아이폰 1242×2688
       docs/screenshots/marketing/<언어>/ipad-NN-….png   아이패드 2064×2752

헤드라인은 그 장의 화면에 실제로 보이는 것만 말한다.
"""
import pathlib, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
LANG = sys.argv[1] if len(sys.argv) > 1 else "ko"
RAW = ROOT / "docs" / "screenshots" / "raw" / ("" if LANG == "ko" else LANG)
OUT = ROOT / "docs" / "screenshots" / "marketing" / LANG
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# (원본 파일, 아이폰 layout, 헤드라인, 서브카피)
SHOTS_BY_LANG = {}
SHOTS_BY_LANG["ko"] = [
    ("01-result.png", "hero",   "매출 말고,<br>내 월급이 보입니다", "한 달에 실제로 가져가는 돈"),
    ("02-list.png",   "left",   "내 시급,<br>최저임금보다 높을까", "일한 시간으로 나눈 진짜 시급"),
    ("03-cost.png",   "hero",   "아는 돈과<br>모르는 돈", "설명 안 되는 지출이 새는 곳입니다"),
    ("04-owner.png",  "rotate", "사장님 인건비도<br>비용입니다", "하루 몇 시간, 일주일에 며칠 일하는지"),
    ("05-fee.png",    "dark",   "배달 수수료,<br>얼마나 나갈까", "배달 매출로 예상 수수료를 제안합니다"),
]
SHOTS_BY_LANG["en"] = [
    ("01-result.png", "hero",   "Not your sales.<br>Your real pay.", "What you actually take home each month"),
    ("02-list.png",   "left",   "Is your hourly pay<br>above minimum wage?", "Your pay divided by the hours you work"),
    ("03-cost.png",   "hero",   "Known money,<br>unknown money", "Unexplained spending is where money leaks"),
    ("04-owner.png",  "rotate", "Your own time<br>is a cost too", "Hours a day, days a week"),
    ("05-fee.png",    "dark",   "How much goes<br>to delivery fees?", "Suggested fees from your delivery sales"),
]
SHOTS = SHOTS_BY_LANG[LANG]

BASE = """
* { margin:0; padding:0; box-sizing:border-box; }
html,body { width:%(W)dpx; height:%(H)dpx; overflow:hidden; }
body { background:#F1F5F3; position:relative; word-break:keep-all;
  font-family:-apple-system, "Apple SD Gothic Neo", sans-serif; }
.headline { font-weight:800; color:#14201B; letter-spacing:-0.02em; line-height:1.25; }
.sub { font-weight:500; color:#7C8A84; letter-spacing:-0.01em; }
.device { background:#17171a; border:3px solid #3a3a3e;
  box-shadow: 60px 90px 120px rgba(0,0,0,.22), 20px 30px 50px rgba(0,0,0,.14); }
.device img { width:100%%; display:block; }
body.dark { background:#10201A; }
body.dark .headline { color:#F2F7F5; }
body.dark .sub { color:#7FA596; }
body.dark .device { border-color:#48484e; box-shadow: 0 0 160px rgba(23,153,107,.35), 40px 70px 110px rgba(0,0,0,.55); }
"""

IPHONE = """
.headline { font-size:104px; } .sub { font-size:52px; }
.device { border-radius:116px; padding:25px; } .device img { border-radius:92px; }
"""
IPHONE_LAYOUTS = {
    "hero": """
.headline { text-align:center; margin-top:250px; } .sub { text-align:center; margin-top:48px; }
.wrap { display:flex; justify-content:center; margin-top:130px; } .device { width:980px; }""",
    "left": """
.headline { margin:250px 0 0 100px; } .sub { margin:48px 0 0 104px; }
.wrap { perspective:2600px; perspective-origin:30% 30%; position:absolute; left:290px; top:860px; }
.device { width:830px; transform:rotateY(14deg) rotateX(2deg); }""",
    "rotate": """
.headline { text-align:center; margin-top:250px; } .sub { text-align:center; margin-top:48px; }
.wrap { position:absolute; left:130px; top:900px; } .device { width:980px; transform:rotate(-5deg); }""",
}
IPHONE_LAYOUTS["dark"] = IPHONE_LAYOUTS["hero"]

IPAD = """
.headline { font-size:132px; text-align:center; margin-top:210px; }
.sub { font-size:64px; text-align:center; margin-top:44px; }
.wrap { display:flex; justify-content:center; margin-top:120px; }
.device { width:1680px; border-radius:76px; padding:30px; } .device img { border-radius:48px; }
"""

PAGE = """<!doctype html><html lang="{lang}"><head><meta charset="utf-8"><style>{css}</style></head>
<body class="{cls}"><div class="headline">{headline}</div><div class="sub">{sub}</div>
<div class="wrap"><div class="device"><img src="{img}"></div></div></body></html>"""


def render(src, out, W, H, css, cls, headline, sub):
    html = pathlib.Path(tempfile.gettempdir()) / f"ownerprofit-{LANG}-{out.stem}.html"
    html.write_text(PAGE.format(lang=LANG, css=BASE % {"W": W, "H": H} + css, cls=cls, headline=headline,
                                sub=sub, img=src.as_uri()), encoding="utf-8")
    subprocess.run([CHROME, "--headless=new", f"--screenshot={out}", f"--window-size={W},{H}",
                    "--force-device-scale-factor=1", "--hide-scrollbars", "--disable-gpu",
                    html.as_uri()], check=True, capture_output=True, timeout=90)
    print(f"rendered {out.relative_to(ROOT)}")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    missing = []
    for name, layout, headline, sub in SHOTS:
        cls = "dark" if layout == "dark" else ""
        src = RAW / "iphone" / name
        if src.exists():
            render(src, OUT / name, 1242, 2688, IPHONE + IPHONE_LAYOUTS[layout], cls, headline, sub)
        else:
            missing.append(str(src))
        # 아이패드는 목록이 늘 옆에 보이므로 목록 장(02)이 따로 없다.
        src = RAW / "ipad" / name
        if src.exists():
            render(src, OUT / f"ipad-{name}", 2064, 2752, IPAD, cls, headline.replace("<br>", " "), sub)
        elif name != "02-list.png":
            missing.append(str(src))
    if missing:
        sys.exit("❌ 원본이 없다:\n" + "\n".join(missing))


if __name__ == "__main__":
    main()
