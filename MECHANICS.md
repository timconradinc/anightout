# Box Hopper — mechanics sheet

A 2D side-scroller with gravity, set at night in a cartoon European city. A short stick figure
starts asleep in bed upstairs in a two-storey house with no front wall (zzz's float above its
head, the bedroom is dark). W or D wakes it and the bedroom light comes on; grandma paces in the
lit kitchen below. It walks down the stairs and out the door onto a cobbled street four screens wide. It can jump onto wooden boxes or walk straight past them.

Sources: "request" = the person's first message; "person (later)" = their follow-up notes
(walk through boxes but land on top; WASD or arrow keys; real-world gravity; walk faster;
European city; house with stairs; fountain on screen 3; night; start asleep in bed with
zzz's; S sleeps, W/D wake; shorter figure; grandma pacing in the kitchen; kitchen lit, bedroom
lit when awake and darker when sleeping). Everything else is **estimated**
(clean room, no pictures of an original).

Scale: 1 metre = 80 pixels, so the 1.35 m figure is 108 px tall and one screen is 16 m wide.

## World
| Value | Number | Source |
|---|---|---|
| Screen size | 1280 × 720 px (16 m × 9 m) | estimated |
| Level width | 4 screens = 5120 px = 64 m | request |
| Edges | grandma's house wall at 0 m; the far end loops: walk off 64 m and you're back at 9 m, outside grandma's door | person (later); landing spot estimated |
| Ground | flat pavement and cobbles, 620 px from the top of the screen | estimated |
| Time of day | night: dark sky, twinkling stars, moon, lit windows | person (later) |
| Background | cartoon European city at night: near row of pastel houses (shutters, tiled/stepped/slate roofs, shop awnings), far skyline with cathedral, domes, clock tower; clouds | person (later) |
| Street lamps | 6 lamps at 11.8, 20, 36.8, 43, 52.8, 60.5 m (was 7: about 15% fewer) | person (later); positions estimated |

## House (screen 1)
| Value | Number | Source |
|---|---|---|
| Storeys | 2, no front wall (cut-away, you see inside) | person (later) |
| Position | inside 0.2–8.3 m, walls 0.2 m thick | estimated |
| Top floor | surface 2.6 m up, from the left wall to 4.3 m | estimated |
| Ceiling / roof | ceiling 5.2 m, roof peak 6.8 m (solid ceiling) | estimated |
| Staircase | from the top floor (4.3 m, 2.6 m up) down to the ground floor (7.3 m), 13 steps, 41° | person (later); size estimated |
| Stairs behaviour | walk up and down without jumping (the top floor edge never snags); crouch to walk underneath them into the kitchen | person (later) |
| Front door | open, 2.2 m high, in the right wall | estimated |
| Player start | asleep in bed on the top floor; wakes standing at 2.2 m | person (later) |
| Kitchen light | hanging lamp over the table, always on (warm glow) | person (later) |
| Bedroom light | on while awake at about 50% of its old brightness (light energy 0.25), off while sleeping; 0.7 s fade | person (later) |
| Furniture | bed, bedside lamp, picture upstairs; kitchen, table and chairs, plant downstairs | estimated |

## Fountain (screen 3)
| Value | Number | Source |
|---|---|---|
| Position | 40 m (middle of screen 3), basin 4.4 m wide | person (later); position estimated |
| Boxes | none on or next to it (nearest box ends at 36 m) | person (later) |
| Animation | water drops fly on real arcs (9.81 m/s²): top spout, bowl overflow, fish spouts, rim jets; ripples and splashes | person (later): animated |
| Collision | none — decorative, you walk past in front of it | estimated |

## Lighting
| Value | Number | Source |
|---|---|---|
| Darkness | everything in the street and house is darkened (ambient 0.26, 0.27, 0.40) except where a light shines | person (later): bigger lit/dark difference |
| Street lamp light | round pool, 270 px radius, flat bright centre with a soft edge, energy 1.05 | estimated |
| Kitchen light | fills the ground floor, energy 1.0 (always on) | person (later) |
| Distant city | its own lit windows; not darkened | estimated |
| Red light dot | top right under the distance text: on within 2.0 m of a lamp, on the ground floor of the house, or upstairs while its light is on; off elsewhere | person (later); 2.0 m estimated |

## Beer and bladder
| Value | Number | Source |
|---|---|---|
| Bottles | 15 small bottles on the street at 9, 11.5, 16, 19.6, 23.2, 27.4, 30.8, 32.4, 37, 42.5, 47.6, 50.6, 53.4, 56.6, 61 m | person (later); positions estimated |
| Drink | X while within 0.5 m of a bottle; 0.8 s drinking animation | person (later); reach and time estimated |
| Yellow gauge | under the red dot; one notch per beer, red mark at 1/3 | person (later) |
| Fill | 5 beers fill it (each beer +20%) | person (later) |
| Draining | drops half a beer (10%) every 2-5 s (random each time) | person (later) |
| Harder to control | from 1/3 full: sways (up to 0.85 of full input), slower acceleration (down to 0.45x), random stumbles (up to 0.35/s), leans; all scale up to full | person (later); amounts estimated |
| Full | falls down and can't move; gauge empties half a beer every 1-4 s (random) until it is 1/3 empty (2/3 full), then stands up | person (later); step size estimated |

## Sleeping
| Value | Number | Source |
|---|---|---|
| zzz's | 3 Z's float up and fade above the head, looping every ~1.8 s | person (later); timing estimated |
| While asleep | no movement; on-screen hint "press W or D to wake up" | estimated |

## Grandma (kitchen)
| Value | Number | Source |
|---|---|---|
| Look | stick figure with grey bun, glasses, purple dress and apron | person (later); look estimated |
| Pacing | 0.7 m/s between 0.8 m and 3.9 m, pausing 1.2 s at each end | person (later); numbers estimated |
| Height | 1.55 m | estimated |
| Collision | none — you walk past her | estimated |

## Player (stick figure)
| Value | Number | Source |
|---|---|---|
| Height / width | 1.35 m / 0.34 m (was 1.75 m) | person (later): shorter; amount estimated |
| Gravity | 9.81 m/s² | person (later): real-world gravity |
| Walk speed | 2.5 m/s (was 1.4 m/s) | person (later): "walk faster"; amount estimated |
| Run speed (hold Shift) | 5.0 m/s | estimated |
| Ground acceleration | 10 m/s² | estimated |
| Ground slow-down | 14 m/s² | estimated |
| Air steering | 4 m/s² | estimated |
| Steepest walkable slope | 50° | estimated |
| Jump height (holding jump) | 1.1 m (take-off speed 4.65 m/s, ~0.95 s in the air) | estimated |
| Short hop | let go of jump early: upward speed × 0.45 | estimated |
| Fall speed cap | 20 m/s | estimated |
| Coyote time | 0.10 s after stepping off an edge | estimated |
| Jump buffer | 0.12 s before landing | estimated |

## Boxes
| Value | Number | Source |
|---|---|---|
| Sides | walk straight through (box is drawn behind you) | person (later) |
| Top | land and stand on it (one-way platform) | request + person (later) |
| Sizes | 0.5–1.3 m tall, 0.7–2.0 m wide; some stacked 2–3 high | estimated |
| Count | 16 stacks, 21 boxes, none inside the house or at the fountain | estimated |

## Controls
| Action | Keys | Source |
|---|---|---|
| Walk left / right | A / D or Left / Right | person (later) |
| Jump | W, Up or Space | person (later) (Space added) |
| Sleep | S or Down: in bed if in the bedroom, otherwise lies down where it stands | person (later) |
| Wake | W or D (also Up, Space, Right) — waking does not jump | person (later) |
| Drink a beer | X next to a bottle | person (later) |
| Run | hold Shift | estimated |
| Restart | R | estimated |
| Gamepad | D-pad, A = jump, X = run, Start = restart | estimated |

## Camera
| Value | Number | Source |
|---|---|---|
| Follows | player sideways, smooth (speed 6); height fixed | estimated |
| Limits | stops at the level edges (0–64 m) | request |
| Scenery | clouds (0.85), far skyline (0.7), near houses (0.4) scroll slower for depth | estimated |

## Night and daylight
| Value | Number | Source |
|---|---|---|
| Night length | 3 minutes until daylight | person (later) |
| Daylight | the goal: be out (not in grandma's house) when the sun rises = "Sunrise! You stayed out all night - you win!"; back home at sunrise = no win | person (later); "out" = outside grandma's house is my reading |
| Dawn | the sky, stars and darkness ease toward morning over the last 20% of the night | estimated |

## On screen
- Top left: control hints.
- Top right (no text): map strip with dots for grandma (pink, red while she goes upstairs), the two policemen (blue) and you (white marker); night gauge from moon to sun; red light dot; yellow bladder gauge (bottle icon); red trouble gauge (police-light icon).
- A numbered signpost at the start of screens 2, 3 and 4 (in the street, not the corner).

## Trouble (red gauge, under the yellow one)
| Value | Number | Source |
|---|---|---|
| Full | caught: "CAUGHT!" and the game stops until R | estimated |
| Draining | 1 unit every 4 s (slower than before); the gauge is drawn in 10 units, so 10% every 4 s (2.5%/s) | person (later); unit size estimated |
| Sight range | 1/5 of a section = 3.2 m (a section is one 16 m screen) | person (later) |
| Grandma | paces the kitchen; every 25-45 s walks up the stairs to the bed and checks for 2.5 s; finding it empty = +50%; finding you asleep in bed resets trouble to 0 | person (later); timing estimated |
| Grandma sight | sees you on her own floor within 3.2 m (indoors) when you're not in bed = +50%, then 6 s before she can add again | person (later); cooldown estimated |
| Police | 2 policemen pacing the street (13-31 m and 33-60 m), never in the house | person (later); ranges estimated |
| Police looking | pick left or right every 1-5 s (random); walk that way, 30% of the time stand and look | person (later); 30% estimated |
| Police flashlight | on when the policeman is out of lamp/fountain light, pointing the way he looks: 5.6 m long, 25 degrees each side | person (later); size estimated |
| Police sight | sees you only if you're lit (lamp, fountain or a flashlight), in front of him and at street level (not on boxes): within 5.3 m, or up to 8 m when you stand under a lamp (like a flashlight beam); never while you hide behind a tree | person (later); distances estimated |
| Police trouble | +8%/s at 5.3 m rising to +50%/s right next to you | person (later): faster when closer; numbers estimated |
| Shadows | drawn flat on the pavement behind each box, away from lamps, the fountain light and flashlights; crouched behind a box tall enough, you're in shadow and unseen | person (later) |

## Crouch
| Value | Number | Source |
|---|---|---|
| Key | hold C or Ctrl | estimated (S is sleep) |
| Height / speed | 0.75 m tall, 1.0 m/s, can't jump | estimated |

## Beer respawn
| Value | Number | Source |
|---|---|---|
| Respawn | one drunk bottle comes back every 20 s at its spot (not within 3 m of you), up to the original 15 | person (later); timing estimated |
| Fountain light | always on over the fountain (2.6 m pool) | person (later) |

## Grandma's routine
| Value | Number | Source |
|---|---|---|
| Pacing | 0.7 m/s in the kitchen, stopping every 2.5-6 s for 1.5-3.5 s | person (later): pause more often; numbers estimated |
| Next activity | after 5-10 s of pacing: 80% watch TV, 20% check the bed (she watches more often) | person (later); numbers estimated |
| TV | walks to her armchair and watches 25-45 s; the screen glows blue and lights the room blue; while watching she doesn't notice you | person (later); numbers and distraction estimated |
| Map | her house on the map strip is bright yellow, blue while the TV is on | person (later) |

## Street houses and the family
| Value | Number | Source |
|---|---|---|
| Houses | 3 two-storey houses, outside only: 12.5-19 m, 23.5-31 m (family), 46-53 m | person (later); positions estimated |
| Boxes | 7 boxes in 5 stacks at 32.2, 33.8, 44, 56, 58.2 m, none around the houses | person (later) |
| Trellis | vine-covered lattice right under the daughter's window: hold W to climb (1.2 m/s), S to climb down; leads to a ledge at 3.3 m under the daughter's window | person (later); sizes estimated |
| Daughter | paces her upstairs room, pausing often; visible only when she's in her window | person (later) |
| Talk | E once at least half the body is up at her window (half way up the trellis or on the ledge) while she's in view: hearts float up; bladder drains 8%/s and trouble 12%/s until she walks out of view | person (later); rates estimated |
| Dad | paces the other upstairs room; if he's in his window while you're near his daughter (on the ledge or within 1.5 m of her window, above 2 m): +25% trouble, then 6 s before again | person (later); distances and cooldown estimated |

## Green bar (getting on with the daughter)
| Value | Number | Source |
|---|---|---|
| Where | top right, under the red trouble gauge (heart icon) | person (later) |
| Fills | 3% per second while talking with her at her window (about 33 s of talking in all) | person (later): "a reasonable amount"; rate estimated |
| Full | stays full; the game carries on (keep drinking, stay out until sunrise) | person (later) |
| Police | each time a policeman newly spots you, the bar loses 1/4 of what's left, draining at 15%/s; sightings count at most every 3 s | person (later); read "caught" as "spotted" since being caught ends the game; speed and spacing estimated |

## Trees and other touches
| Value | Number | Source |
|---|---|---|
| Trees | 6 trees (10.6, 21.2, 35.4, 45.8, 54.5, 60.8 m), at least 4.6 m apart so they never overlap, with a thick trunk, a bush at the foot and a big crown, drawn in front of everything, but at least 1.5 m from every door and 4.4 m from the fountain | person (later); positions estimated |
| Hiding | within 0.7 m of a tree at street level the police can't see you and walk by without alarm; the tree turns see-through so you can still see yourself | person (later); width and see-through estimated |
| Bottles | each bottle has a soft amber glow | person (later) |
| Climbing | hand-over-hand climbing animation on the trellis | person (later) |
| Bed | flat pillow, no circle at the head of the bed | person (later) |

## The families (all 3 houses)
| Value | Number | Source |
|---|---|---|
| Who | every street house has a daughter (left upstairs window), her dad (right window) and a trellis under her window | person (later) |
| Her light | goes on for 15-30 s, off for 8-15 s; with it off she isn't visible and can't be talked to | person (later); timings estimated |
| Dad | sleeps with his light off (12-25 s), then gets up, puts his light on and paces slowly (0.3 m/s, half her speed) for 10-18 s | person (later); timings estimated |
| Dad sees you | only when he's up: at once if you're within 2.5 m of his daughter's window or 1.5 m of his own, above 2 m | person (later): a bit more range; distances estimated |
| Dad's anger | rises fast (full in 0.4 s) while he sees you, then falls slowly (3% a second, about 30 s); fully angry = +25% trouble, again only after he calms below 25%; he glares from his window, red-faced | person (later); numbers estimated |
| Map | each house on the map strip shows her light (left half, yellow) and his light (right half, orange) | person (later) |
| Police | drawn in front of the trees | person (later) |

Movement numbers (walk 2.5 m/s, run 5 m/s, jump 1.1 m, gravity 9.81 m/s²) are confirmed acceptable by the person.

## Round 12 changes
| Value | Number | Source |
|---|---|---|
| Stairs | grandma's stairs and the hall by the door are always dark: the kitchen and bedroom lights stop at the stairs; the red dot is off there | person (later) |
| Front door | hangs from the inside edge of the wall, top flush with the lintel: no gap | person (later) |
| Dad sees you | (replaces the window distances) when he's up, as soon as any part of you, head included, is above his ground floor (2.6 m) anywhere along the front of his house; he stays angry until you move away | person (later) |
| Drunk sooner | unsteady from the first beer (from 10% full), fully drunk at 4 beers (80%) | person (later): fewer drinks; numbers estimated |
| Sober slower | the gauge drops half a beer every 4-8 s (was 2-5 s) | person (later): decay slower; numbers estimated |

## Round 13: peeing, bushes, lamps, door
| Value | Number | Source |
|---|---|---|
| Peeing | hold P while hidden behind a bush on the street: you stand still and the yellow (drunk/bladder) gauge drops slowly, 5% a second | person (later); key and rate estimated |
| Where | only behind a bush (within 0.7 m); out in the open P does nothing | person (later) |
| Puddle | a yellow puddle grows on the pavement at that bush while you pee (full size after about 7 s), then slowly dries up | person (later); sizes estimated |
| Police and peeing | they notice anyone peeing within 12 m in front of them, or 5 m whichever way they look, even behind a bush; +60% trouble a second while watching | person (later): very aware, long range; numbers estimated |
| Bushes | the trees are now just their bushy part (1.45 m tall, 1.9 m wide), so the hiding spots are obvious | person (later) |
| Street lamps | drawn in front of everything else | person (later) |
| Grandma's door | swings open as you come within 1.5 m and shuts behind you | person (later); distance estimated |

## Round 14
| Value | Number | Source |
|---|---|---|
| Street lamps | light pools 15% wider (310 px; counts as lit within 2.3 m), shadows reach 15% further | person (later) |
| Winning | you must be back in bed, asleep, when the sun rises (3 minutes); otherwise "Busted" | person (later) |
| S / Down | in the bedroom: get into bed; anywhere else: crouch | person (later) |
| Bottle glow | fainter (energy 0.3) | person (later); amount estimated |
| Pause | P (or Esc) pauses and un-pauses; R still restarts while paused. Peeing moved to F | person (later); F and Esc are my choice |
| Bottles | random size x0.7-1.45 and fullness 20-100%, shown by the beer level in the glass; drinking one adds size x fullness of a standard beer (20% of the gauge); respawned bottles get new random values | person (later); ranges estimated |
| Daughter | paces only inside her lit window, so whenever her light is on you can talk to her | person (later) |

## Round 15
| Value | Number | Source |
|---|---|---|
| Police | a random 2 to 5 policemen each game, sharing the street from 11.5 to 62.5 m, each pacing his own equal stretch | person (later); layout estimated |
| Dad | angrier: full anger in 0.25 s, +35% trouble (was 25%); wider vision: 2 m beyond each side of his house; when fully angry he forces you off the trellis, ledge or box you're on, down to the street (for 1.5 s you drop through them) | person (later); numbers estimated |
| Peeing | very slow: 1.5% of the gauge a second (was 5%) | person (later); rate estimated |
| Bed | S / Down puts you to bed only right at the bed (on the top floor, left of 2.6 m); anywhere else it crouches | person (later) |

## Round 16
| Value | Number | Source |
|---|---|---|
| Night gauge | taller; the night still to come is a light blue that stands out, the night gone fills blue to gold, with a white "now" line | person (later) |
| Light dot | removed (the gauges moved up) | person (later) |
| Window lights | a house's lit windows (and the daughter and dad in them) only show when you're within 5 m of that house | person (later); distance estimated |
| Dad's sight | centred on where he is as he paces his whole upper floor: 4.9 m either way (about 15% less than his old reach) | person (later) |
| Knocked down | once he's fully angry, the chance he knocks you down each second falls from 3 (right by him) to 0.3 (at the edge of his sight) | person (later): nearer = more likely; numbers estimated |

## Round 17
| Value | Number | Source |
|---|---|---|
| Night gauge | the night gone fills from blue to a light yellow | person (later) |
| Green bar | fills 30% faster: 3.9% a second while talking (about 26 s in all) | person (later) |
| Dad's reach | random 10-30% less than 4.9 m (3.4-4.4 m), rolled again each time he gets up | person (later) |
| Different every game | how many policemen and where they start and look; each house's light and sleep timings; each dad's reach; bottle sizes and fullness | person (later) |

## Round 18
| Value | Number | Source |
|---|---|---|
| Her light | stays on about 15% longer: 17-35 s (off 8-15 s) | person (later) |
| Affection (green bar) | a police sighting still takes 1/4 of it, but it drains away much more slowly: 3% a second (was 15%) | person (later); rate estimated |
| She steps away | while her light is on she now and then (every 6-14 s, half the time) walks away from her window out of view for 3-8 s, then comes back | person (later): randomly; timings estimated |

## Round 20
| Value | Number | Source |
|---|---|---|
| Title screen | "A Night Out": the goal is to drink, talk with the girls at their windows, and make it through the night without being detected; be back at your bed at sunrise. Any key starts | person (later); title name is my choice |
| Controls shown | Walk: A/D or arrows, Run: Shift, Drink: X, Talk: T, Pee: P (behind a bush) | person (later) |
| Talk / Pee keys | T talks, P pees (P no longer pauses) | person (later) |
| Sleeping | removed: you start awake by your bed; being back at the bed is what counts for grandma's check and at sunrise. S / Down only crouches | person (later) |
| Pause | removed | person (later) |
| Still working but not listed | W / Up / Space jump and climb the trellis; C / Ctrl / S / Down crouch; R restarts after the game ends | my choice (needed to reach the girls and to play again) |

## Round 21
| Value | Number | Source |
|---|---|---|
| Title screen | adds the line "Made with Godot and Claude" | person (later) |
| Sleep | Q at your bed lies you down asleep (zzz's); Q again, or walking, gets you up. Grandma has to find you asleep in bed (asleep = trouble reset to 0; otherwise +50%), and you must be asleep in bed at sunrise to win | person (later); "walking also wakes you" is my choice |
| Controls shown | Walk: A/D or arrows, Run: Shift, Drink: X, Talk: T, Pee: P (behind a bush), Sleep: Q (at your bed) | person (later) |

## Round 23: phone, keyboard and mouse
| Value | Number | Source |
|---|---|---|
| On-screen buttons | a row along the bottom: left, right, RUN, DRINK, TALK, PEE, SLEEP, down (crouch / climb down), up (jump / climb); hold them like keys | person (later) |
| Phone | tap and hold the buttons; best held sideways (the picture keeps its 16:9 shape) | person (later); "sideways" advice is mine |
| Mouse | click and hold the same buttons (mouse clicks count as touches) | person (later) |
| Keyboard | unchanged | |
| Title screen | starts on any key, click or tap | person (later) |
| Web | the standalone A-Night-Out.html includes all of this | person (later) |

## Round 24: settings file and live settings window
| Value | Number | Source |
|---|---|---|
| settings.json | 40 game values (drunkenness, trouble, girls, movement, police, grandma, night) with labels, units and slider ranges; the game reads it at start (it's built into the game and also written next to the web page) | person (later) |
| Web: external file | when the page is served from a website, a settings.json beside it overrides the built-in values; opened straight from disk, browsers don't let a page read files next to it, so use the Settings window's "Load settings.json" | person (later); browser rule |
| Live settings window | the web page has a Settings button (top left since round 27) that opens a separate window: sliders and number boxes grouped by topic; every change goes into the running game straight away; Reset to defaults, Save settings.json, Load settings.json | person (later) |
| Desktop version | reads settings.json from the game folder at start (no live window) | estimated |
| Rebuild | build_tools/make_settings.py regenerates settings.json from the defaults in scripts/tuning.gd; build_tools/export_html.sh rebuilds A-Night-Out.html and settings.json | tooling |

## Round 25
| Value | Number | Source |
|---|---|---|
| Sleep | at your bed, crouching (S, Down, C, Ctrl or the on-screen down button) now puts you to sleep as well as Q; anywhere else crouching just crouches | person (later) |
| Controls shown | "... Sleep: Q or crouch (at your bed)" | person (later) |

## Round 26
| Value | Number | Source |
|---|---|---|
| Beers to get fully drunk | 4 (in settings.json as BEERS_TO_DRUNK; "Beers to get fully drunk" in the Settings window); replaces the old "fully drunk at 80% of the gauge" | person (later) |
| Web build | always written as export/index.html (+ export/settings.json); Godot's raw web files go to build_tools/web_export | person (later) |

## Round 27: phones held upright, touch layout, wider landscape view
| Value | Number | Source |
|---|---|---|
| Screen shape | the view now fills any window: upright phones get an upright view, landscape screens a landscape one | person |
| Portrait play | the street fills the top 56% of the screen (zoomed so the full street height fits); the controls sit in a dark panel below it | person; 56% is my choice |
| Left thumb (movement) | arrow pad: left, right, up = jump / climb, down = crouch (and sleep at your bed); a RUN button beside it that toggles running on and off | person; RUN as a toggle is my choice |
| Right thumb (action) | one big round ACTION button that changes with the situation: DRINK at a bottle, TALK at a girl's window, PEE behind a bush, SLEEP at your bed, WAKE when asleep; blank when there is nothing to do | person |
| Landscape | zoomed out to 0.85x, so about 18.8 m of street is visible instead of 16 m (LANDSCAPE_ZOOM in tuning.gd) | person; 0.85 is my choice |
| Landscape touch buttons | shown only on touch screens (or after the first tap / click): arrow pad bottom left, ACTION bottom right; hidden on a desktop with a keyboard | my choice |
| Title screen | large readable text, a big green PLAY button, touch instructions and keyboard instructions; any key also starts; fits portrait and landscape | person |
| Web Settings button | moved to the top left corner (the keyboard help line starts to its right) | person |

