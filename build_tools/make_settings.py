"""Make the tunable game values live-editable and write settings.json.

1. In scripts/tuning.gd, each key listed below is turned from `const` into `static var`
   (so the game can change it while running).
2. settings.json (project root) is written with every key's current default value plus a
   label, unit, group and slider range for the settings window.
Re-run after changing defaults in tuning.gd:  python3 build_tools/make_settings.py
"""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TUNING = ROOT / "scripts" / "tuning.gd"

# key, label, unit, group, min, max, step
SCHEMA = [
    ("BEERS_TO_FILL", "Beers to fill the yellow gauge", "beers", "Drunkenness", 2, 12, 1),
    ("BEERS_TO_DRUNK", "Beers to get fully drunk", "beers", "Drunkenness", 1, 12, 0.5),
    ("WOBBLE_START", "Unsteady from", "of gauge", "Drunkenness", 0.0, 1.0, 0.01),
    ("WOBBLE_STRENGTH", "Sway strength", "", "Drunkenness", 0.0, 2.0, 0.05),
    ("DRUNK_ACCEL_FACTOR", "Legs respond (when fully drunk)", "x normal", "Drunkenness", 0.1, 1.0, 0.05),
    ("STUMBLE_RATE", "Stumbles per second (fully drunk)", "/s", "Drunkenness", 0.0, 2.0, 0.05),
    ("BLADDER_DECAY_BEERS", "Sobers up by", "beers per step", "Drunkenness", 0.0, 2.0, 0.05),
    ("BLADDER_DECAY_MIN_S", "Sober-up step every (shortest)", "s", "Drunkenness", 0.5, 30.0, 0.5),
    ("BLADDER_DECAY_MAX_S", "Sober-up step every (longest)", "s", "Drunkenness", 0.5, 30.0, 0.5),
    ("PEE_RATE", "Peeing lowers the gauge by", "per s", "Drunkenness", 0.0, 0.2, 0.005),
    ("COLLAPSE_EMPTY_MIN_S", "When down: empties every (shortest)", "s", "Drunkenness", 0.2, 10.0, 0.1),
    ("COLLAPSE_EMPTY_MAX_S", "When down: empties every (longest)", "s", "Drunkenness", 0.2, 10.0, 0.1),
    ("STAND_AGAIN_AT", "Stands up again at", "of gauge", "Drunkenness", 0.0, 1.0, 0.01),
    ("BOTTLE_RESPAWN_S", "A bottle comes back every", "s", "Drunkenness", 2.0, 120.0, 1.0),
    ("TROUBLE_DECAY_PER_S", "Trouble drains by", "per s", "Trouble", 0.0, 0.2, 0.005),
    ("GRANDMA_TROUBLE", "Grandma finds you out", "+ trouble", "Trouble", 0.0, 1.0, 0.05),
    ("DAD_TROUBLE", "Dad gets you", "+ trouble", "Trouble", 0.0, 1.0, 0.05),
    ("POLICE_TROUBLE_FAR", "Police see you (far)", "per s", "Trouble", 0.0, 1.0, 0.01),
    ("POLICE_TROUBLE_NEAR", "Police see you (close)", "per s", "Trouble", 0.0, 2.0, 0.01),
    ("POLICE_PEE_TROUBLE", "Police see you peeing", "per s", "Trouble", 0.0, 2.0, 0.05),
    ("GREEN_RATE", "Green bar fills while talking", "per s", "Girls", 0.0, 0.2, 0.001),
    ("GREEN_POLICE_CUT", "Police sighting takes", "of green bar", "Girls", 0.0, 1.0, 0.05),
    ("GREEN_CUT_SPEED", "...draining at", "per s", "Girls", 0.005, 0.5, 0.005),
    ("DAD_SIGHT_M", "Dad's sight (before random 10-30% less)", "m", "Girls", 0.5, 12.0, 0.1),
    ("DAD_ANGER_RISE", "Dad's anger rises", "per s", "Girls", 0.1, 10.0, 0.1),
    ("DAD_ANGER_DECAY", "Dad's anger falls", "per s", "Girls", 0.0, 1.0, 0.01),
    ("DAD_KNOCK_RATE_NEAR", "Knock-down chance (dad close)", "per s", "Girls", 0.0, 10.0, 0.1),
    ("DAD_KNOCK_RATE_FAR", "Knock-down chance (dad far)", "per s", "Girls", 0.0, 10.0, 0.1),
    ("WALK_SPEED_M", "Walk speed", "m/s", "Movement", 0.5, 8.0, 0.1),
    ("RUN_SPEED_M", "Run speed", "m/s", "Movement", 0.5, 12.0, 0.1),
    ("JUMP_HEIGHT_M", "Jump height", "m", "Movement", 0.2, 3.0, 0.05),
    ("GRAVITY_M", "Gravity", "m/s2", "Movement", 1.0, 30.0, 0.1),
    ("CLIMB_SPEED_M", "Climb speed", "m/s", "Movement", 0.2, 5.0, 0.1),
    ("POLICE_SPEED_M", "Police walk speed", "m/s", "Police", 0.1, 5.0, 0.1),
    ("POLICE_SIGHT_M", "Police sight", "m", "Police", 0.5, 20.0, 0.1),
    ("POLICE_LAMP_SIGHT_M", "Police sight when you're under a lamp", "m", "Police", 0.5, 30.0, 0.5),
    ("PEE_SIGHT_M", "Police notice peeing from", "m", "Police", 0.5, 40.0, 0.5),
    ("GRANDMA_SPEED_M", "Grandma's walk speed", "m/s", "Grandma", 0.1, 3.0, 0.05),
    ("GRANDMA_TV_CHANCE", "Chance she watches TV (else checks bed)", "", "Grandma", 0.0, 1.0, 0.05),
    ("NIGHT_LENGTH_S", "Length of the night", "s", "Night", 30.0, 900.0, 10.0),
]

text = TUNING.read_text()
names = {}
lines = text.split("\n")
for i, line in enumerate(lines):
    m = re.match(r"^(const|static var) ([A-Z0-9_]+) := (.+)$", line)
    if not m:
        continue
    kind, name, rest = m.groups()
    expr = rest.split("#")[0].strip()
    try:
        names[name] = eval(expr, {"__builtins__": {}}, dict(names))
    except Exception:
        pass
    if any(name == k[0] for k in SCHEMA) and kind == "const":
        lines[i] = "static var " + line[len("const "):]
TUNING.write_text("\n".join(lines))

settings = []
for key, label, unit, group, lo, hi, step in SCHEMA:
    if key not in names:
        raise SystemExit("not found in tuning.gd: " + key)
    v = names[key]
    settings.append({"key": key, "label": label, "unit": unit, "group": group,
                     "value": round(float(v), 6) if not isinstance(v, int) else v,
                     "min": lo, "max": hi, "step": step})
out = {"version": 1, "game": "A Night Out",
       "about": "Game settings. Change 'value' and reload the game, or use the Settings button in the web version to change them live.",
       "settings": settings}
(ROOT / "settings.json").write_text(json.dumps(out, indent=2))
print("settings.json:", len(settings), "values")
