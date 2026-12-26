"""Capture an isolated Phase 33 import and train fare change for manual review.

Serve the single-threaded export at localhost. Example:
python tools/remaster_web.py 8154 /tmp/pond-captures
Requires Playwright and Chromium. Coordinates correspond to the remaster-v2 HUD.
"""
import argparse
from pathlib import Path
from shutil import which

from playwright.sync_api import sync_playwright

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("port", type=int)
parser.add_argument("output", type=Path)
parser.add_argument("--market", action="store_true", help="exercise the live species search before management")
parser.add_argument("--reef", action="store_true", help="search for the remastered clownfish in the market")
parser.add_argument("--pelagic", action="store_true", help="search for the remastered whale shark")
parser.add_argument("--mammals", action="store_true", help="search for the remastered sea otter")
parser.add_argument("--catalog",action="store_true",help="open the encyclopedia and display the peacock train")
parser.add_argument("--pteranodon", action="store_true", help="open Pteranodon in the encyclopedia and glide")
parser.add_argument("--beaver", action="store_true", help="inspect the new beaver and select swimming")
parser.add_argument("--tiger", action="store_true", help="inspect the tiger in the encyclopedia")
parser.add_argument("--hyena", action="store_true", help="inspect spotted hyena drinking")
parser.add_argument("--fox", action="store_true", help="inspect the red fox in the encyclopedia")
parser.add_argument("--forest", action="store_true", help="inspect the red panda drinking")
parser.add_argument("--polar", action="store_true", help="inspect the polar bear and select swimming")
parser.add_argument("--office", action="store_true", help="management pages, tools and animal location")
parser.add_argument("--title-tour",action="store_true",help="check title navigation, story rotation and spotted hyena running")
parser.add_argument("--stories",action="store_true",help="navigate the six story choices and return from the naming page")
parser.add_argument("--stations", action="store_true", help="buy a kiosk on the imported road and cancel further placement in landscape")
parser.add_argument("--people", action="store_true", help="watch the gate at accelerated speed before checking construction")
args = parser.parse_args()
args.output.mkdir(parents=True, exist_ok=True)
demo = Path(__file__).resolve().parents[1] / "docs/phase33/demo.pond"
errors = []


def capture(name, delay=1400):
    page.wait_for_timeout(delay)
    page.screenshot(path=args.output / (name + ".png"), timeout=90000)
    print(name, flush=True)


def tap(x, y, name, delay=1400):
    page.touchscreen.tap(x, y)
    capture(name, delay)


with sync_playwright() as playwright:
    browser = playwright.chromium.launch(
        executable_path=which("chromium"),
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader",
              "--disable-dev-shm-usage"])
    page = browser.new_page(viewport=dict(width=844, height=390),
                            has_touch=True, is_mobile=True)
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
    page.on("filechooser", lambda chooser: chooser.set_files(demo))
    page.goto(f"http://127.0.0.1:{args.port}/", wait_until="domcontentloaded")
    capture("webfinaltitle", 9000)
    if args.title_tour:
        tap(284,217,"career",2500)
        tap(99,229,"savanna",1800)
        page.set_viewport_size(dict(width=390,height=844))
        capture("savanna_narrow",2400)
        page.touchscreen.tap(331,67)
        page.wait_for_timeout(1800)
        page.set_viewport_size(dict(width=844,height=390))
        capture("home_again",2000)
        page.touchscreen.tap(104,266)
        page.wait_for_timeout(5000)
        page.set_viewport_size(dict(width=390,height=844))
        capture("book",3000)
        page.touchscreen.tap(300,83)
        page.wait_for_timeout(800)
        page.keyboard.type("hyena", delay=220)
        page.wait_for_timeout(1700)
        page.touchscreen.tap(112,83)
        page.wait_for_timeout(1600)
        page.touchscreen.tap(120,142)
        page.wait_for_timeout(1600)
        tap(48,804,"actions",2200)
        tap(46,686,"running",2200)
        page.set_viewport_size(dict(width=844,height=390))
        capture("running_wide",2200)
        browser.close()
        if errors:
            raise SystemExit("\n".join(errors))
        raise SystemExit(0)
    if args.stories:
        tap(284,217,"stories",2500)
        page.set_viewport_size(dict(width=390,height=844))
        capture("narrow",2500)
        tap(190,260,"ocean",2100)
        tap(186,600,"name",2200)
        tap(178,650,"back",2200)
        tap(186,600,"reopen",1600)
        tap(182,582,"start_ocean",12000)
        page.set_viewport_size(dict(width=844,height=390))
        capture("ocean_wide",5000)
        browser.close()
        if errors:
            raise SystemExit("\n".join(errors))
        raise SystemExit(0)
    tap(154, 112, "slots2")
    tap(173, 145, "import2")
    page.touchscreen.tap(180, 306)
    page.wait_for_timeout(3200)
    page.set_viewport_size(dict(width=390, height=844))
    capture("select2", 2100)
    tap(162, 783, "transferred2")
    tap(172, 550, "inside2", 6000)
    if args.stations:
        tap(36,696,"paused")
        tap(228,754,"services",2100)
        tap(83,663,"food",1800)
        tap(178,395,"spot",1800)
        tap(142,809,"paid",1800)
        page.set_viewport_size(dict(width=844,height=390))
        capture("wide",2200)
        tap(225,357,"cancel",1800)
        browser.close()
        if errors:
            raise SystemExit("\n".join(errors))
        raise SystemExit(0)
    if args.people:
        tap(329, 695, "arrival", 1900)
        tap(195, 697, "rush", 4500)
        page.set_viewport_size(dict(width=844, height=390))
        capture("wide_gate", 5000)
        page.set_viewport_size(dict(width=390, height=844))
        capture("gate_again", 2000)
    page.touchscreen.tap(35, 696)
    page.wait_for_timeout(1900)
    tap(39, 808, "animal", 5000)
    capture("animal_settled", 2600)
    if args.hyena or args.fox or args.tiger or args.forest or args.catalog or args.pteranodon or args.beaver or args.polar:
        species = next((name for active,name in [(args.hyena,"hyena"), (args.fox,"fox"), (args.tiger,"tiger"), (args.forest,"red_panda"), (args.polar,"polar"), (args.beaver,"beaver"), (args.pteranodon,"pteranodon")] if active), "peafowl")
        tap(96,754,"book",2500)
        page.touchscreen.tap(300,83)
        page.wait_for_timeout(800)
        page.keyboard.type(species, delay=220)
        capture("find",1700)
        tap(112,83,"choice",2000)
        tap(120,142,species,2200)
        tap(48,804,"actions",2200)
        row = 704 if args.hyena else 742 if args.tiger or args.fox else 686 if args.beaver or args.polar else 714 if args.pteranodon or args.forest else 795
        tap(46,row,"display",2200)
        page.set_viewport_size(dict(width=844,height=390))
        capture("wide",2400)
        tap(153,349,"turn",2200)
        tap(314,348,"zoom",2200)
        tap(193,37,"return",2200)
    elif args.office:
        tap(164,650,"office_menu",2000)
        tap(278,752,"roster",2800)
        tap(239,36,"filter_dinos")
        tap(239,36,"filter_animals")
        tap(182,131,"staff_portrait")
        tap(65,178,"population")
        tap(188,178,"conservation")
        tap(296,36,"tools")
        tap(296,36,"tabs")
        page.set_viewport_size(dict(width=844,height=390))
        capture("office_landscape",2200)
        tap(778,84,"weather")
        tap(55,84,"animals")
        tap(85,145,"located",2400)
    elif args.market or args.reef or args.pelagic or args.mammals:
        tap(98, 706, "market", 2500)
        page.touchscreen.tap(275, 193)
        page.wait_for_timeout(900)
        query = "sea otter" if args.mammals else "whale" if args.pelagic else "clownfish" if args.reef else "giraffe"
        page.keyboard.type(query, delay=180)
        capture("find_" + query, 1800)
        tap(115, 248, "preview_" + query, 2100)
        page.set_viewport_size(dict(width=844, height=390))
        capture("market_landscape", 2700)
        tap(506, 344, "market_return", 2000)
    else:
        tap(164, 650, "manage", 3800)
        tap(38, 594, "construction2", 2400)
        tap(101, 616, "fence", 1800)
        tap(104, 731, "mesh", 1800)
        tap(101, 616, "reselect", 1800)
        page.set_viewport_size(dict(width=844, height=390))
        capture("construction3", 2500)
        tap(625, 282, "more", 2100)
        tap(403, 347, "transport2")
        tap(327, 132, "fare2")
        tap(140, 36, "return2")
    browser.close()
if errors:
    raise SystemExit("\n".join(errors))
