extends RefCounted
## Every number that shapes how the game plays. Real-world units (metres, seconds)
## are converted to pixels with PX_PER_M. See MECHANICS.md for where each came from.

const PX_PER_M := 80.0            # 1 metre = 80 pixels (a 1.75 m person is 140 px tall)

# World
const SCREEN_W := 1280.0          # px, one screen width (16 m)
const SCREEN_H := 720.0           # px (9 m)
const SCREENS := 4                # level is 4 screen widths wide
const LEVEL_W := SCREEN_W * SCREENS   # 5120 px = 64 m
const GROUND_Y := 620.0           # px from top of the screen to the ground surface

# Player body
const PLAYER_HEIGHT_M := 1.35     # shorter (person asked); was 1.75 m
const PLAYER_WIDTH_M := 0.34

# Sleeping
const START_ASLEEP := false       # no sleeping any more: you start awake by your bed (person)
const LIGHT_FADE_TIME := 0.7      # s for the bedroom light to go on/off (estimated)

# Grandma (pacing in the kitchen)
const GRANDMA_HEIGHT_M := 1.55    # estimated
static var GRANDMA_SPEED_M := 0.7      # m/s, slow pacing (estimated)
const GRANDMA_X_MIN := 0.8        # m, kitchen pacing range (estimated)
const GRANDMA_X_MAX := 3.9
const GRANDMA_PAUSE := 1.2        # s she stops at each end before turning (estimated)

# Movement (metres and seconds)
static var GRAVITY_M := 9.81           # m/s^2, real-world gravity (person's request)
static var WALK_SPEED_M := 2.5         # m/s, a fast walk (person asked for faster than 1.4 m/s)
static var RUN_SPEED_M := 5.0          # m/s, holding Shift: a run (estimated)
const GROUND_ACCEL_M := 10.0      # m/s^2 speeding up on the ground (estimated)
const GROUND_FRICTION_M := 14.0   # m/s^2 slowing down on the ground (estimated)
const AIR_ACCEL_M := 4.0          # m/s^2 steering in the air (estimated)
const MAX_SLOPE_DEG := 50.0       # steepest slope (stairs) you can walk on (estimated)
const MAX_FALL_SPEED_M := 20.0    # m/s fall speed cap (estimated)
static var JUMP_HEIGHT_M := 1.1        # m, full jump (feet rise), holding jump (estimated)
const JUMP_CUT := 0.45            # upward speed kept when jump is let go early (estimated)
const COYOTE_TIME := 0.10         # s, can still jump just after stepping off an edge (estimated)
const JUMP_BUFFER := 0.12         # s, a jump pressed just before landing still counts (estimated)

# Camera
const CAMERA_SMOOTHING := 6.0     # follow speed (estimated)

# Level: stacks of boxes. [centre x in metres, [[width m, height m], ... from the bottom up]]
const STACKS := [
	# Boxes only in the open stretches, away from the houses (person)
	[32.2, [[1.0, 0.6]]],
	[33.8, [[1.2, 0.9]]],
	[44.0, [[1.2, 0.8], [0.9, 0.7]]],
	[56.0, [[1.4, 0.8], [1.0, 0.7]]],
	[58.2, [[1.0, 0.6]]],
]   # 5 stacks, 7 boxes
const START_X_M := 2.2            # player starts on the house's top floor
const START_H_M := 2.6            # height of the top floor above the street
const GOAL_X_M := 62.2

# The two-storey house on screen 1 (no front wall). Metres: x along the level, h above the street.
const HOUSE_X0 := 0.2            # inside of the left wall
const HOUSE_X1 := 8.3             # inside of the right wall (door in it on the ground floor)
const HOUSE_WALL := 0.2
const HOUSE_FLOOR_H := 2.6        # top floor surface
const HOUSE_SLAB := 0.2           # floor thickness
const HOUSE_CEIL_H := 5.2         # top floor ceiling
const HOUSE_ROOF_TOP := 6.8
const HOUSE_DOOR_H := 2.2
const STAIR_TOP_X := 4.3          # stairs start at the edge of the top floor...
const STAIR_BOTTOM_X := 7.3       # ...and reach the ground floor here (41 degrees)
const STAIR_STEPS := 13

# Decorative fountain on screen 3
const FOUNTAIN_X_M := 40.0
const FOUNTAIN_HALF_W_M := 2.2

# Street lamps (decoration), metres
const LAMP_POSTS_M := [11.8, 20.0, 36.8, 43.0, 52.8, 60.5]   # 6 lamps (was 7, about 15% fewer)

# Lighting. The world is dark (AMBIENT) except where lights shine.
const AMBIENT := Color(0.26, 0.27, 0.40)      # darkness away from lights (estimated)
const KITCHEN_LIGHT_ENERGY := 1.0             # kitchen fully lit (estimated)
const BEDROOM_LIGHT_ENERGY := 0.25            # upstairs light: about 50% as bright as before (person)
const STREET_LIGHT_ENERGY := 1.05             # (estimated)
const STREET_LIGHT_RADIUS_PX := 310.0   # 15% wider (person)         # size of each lamp's light (estimated)
const LAMP_LIGHT_RADIUS_M := 2.3      # 15% wider (person)              # counts as "in the light" within this distance of a lamp (estimated)

# Beer and the bladder gauge
const BOTTLES_M := [9.0, 11.5, 17.4, 19.6, 23.2, 27.4, 30.4, 32.95, 37.0, 42.5, 47.0, 51.6, 53.4, 57.2, 62.6]   # 15 bottles (person)
const BOTTLE_REACH_M := 0.5          # how close you must be to drink a bottle with X (estimated)
static var BEERS_TO_FILL := 5             # 5 beers fill the bladder (person)
static var BLADDER_DECAY_BEERS := 0.5     # the gauge drops half a beer... (person)
static var BLADDER_DECAY_MIN_S := 4.0     # ...every 2-5 seconds (person; random each time)
static var BLADDER_DECAY_MAX_S := 8.0
static var WOBBLE_START := 0.1      # controls get harder from 1/3 full (person)
static var WOBBLE_STRENGTH := 0.85        # how strongly the figure sways at full (estimated)
static var DRUNK_ACCEL_FACTOR := 0.45     # acceleration multiplier at full (estimated)
static var STUMBLE_RATE := 0.35           # stumbles per second at full (estimated)
const COLLAPSE_EMPTY_BEERS := 0.5    # when full and down: gauge drops this much... (estimated)
static var COLLAPSE_EMPTY_MIN_S := 1.0    # ...every 1-4 seconds (person; random each time)
static var COLLAPSE_EMPTY_MAX_S := 4.0
static var STAND_AGAIN_AT := 2.0 / 3.0    # able to stand again once the gauge is 1/3 empty (person)
const DRINK_TIME := 0.8              # s, drinking animation (estimated)

# Respawning beer
static var BOTTLE_RESPAWN_S := 20.0       # one drunk bottle comes back this often, up to all 15 (estimated)
const BOTTLE_RESPAWN_MIN_DIST_M := 3.0   # never respawns right next to the player (estimated)

# Fountain light (always on)
const FOUNTAIN_LIGHT_ENERGY := 1.0
const FOUNTAIN_LIGHT_RADIUS_M := 2.6     # counts as "in the light" within this distance (estimated)

# Crouching
const CROUCH_HEIGHT_M := 0.75        # (estimated)
const CROUCH_SPEED_M := 1.0          # m/s while crouched (estimated)

# Trouble gauge (red): 0 = none, 1 = caught
const SECTION_M := 16.0              # one section = one screen width
const SIGHT_RANGE_M := SECTION_M / 5.0   # grandma and police see up to 1/5 of a section = 3.2 m (person)
static var GRANDMA_TROUBLE := 0.5         # +50% when grandma finds you out of bed (person)
const GRANDMA_COOLDOWN_S := 6.0      # she can't add trouble again for this long (estimated)
const GRANDMA_VISIT_MIN_S := 25.0    # she goes upstairs to check every 25-45 s (estimated)
const GRANDMA_VISIT_MAX_S := 45.0
const GRANDMA_CHECK_TIME := 2.5      # s she stands by the bed checking (estimated)
const GRANDMA_BEDSIDE_X := 2.7       # m (estimated)
static var POLICE_TROUBLE_FAR := 0.08     # trouble per second when a policeman sees you at 3.2 m (estimated)
static var POLICE_TROUBLE_NEAR := 0.5     # ...rising to this when right next to you (estimated)

# Police
const POLICE_HEIGHT_M := 1.8         # (estimated)
static var POLICE_SPEED_M := 1.0          # m/s pacing (estimated)
const POLICE_LOOK_MIN_S := 1.0       # look left or right for 1-5 s at a time (person)
const POLICE_LOOK_MAX_S := 5.0
const POLICE_STAND_CHANCE := 0.3     # chance to stand still while looking (estimated)
const POLICE_MIN := 2               # a random number of policemen each game (person)
const POLICE_MAX := 5
const POLICE_STREET_M := [11.5, 62.5]   # they share this stretch of street, each pacing his own part (estimated)
const FLASHLIGHT_RANGE_M := 5.6      # longer, to match their sight (estimated)
const FLASHLIGHT_HALF_ANGLE_DEG := 25.0
const FLASHLIGHT_HEIGHT_M := 1.0     # held at hip height (estimated)
const FLASHLIGHT_ENERGY := 1.2
const LAMP_HEIGHT_M := 3.0           # lantern height, for shadows (estimated)

# Trouble meter drains on its own
const TROUBLE_UNITS := 10            # the red gauge is drawn in 10 units (estimated)
static var TROUBLE_DECAY_PER_S := 0.025   # 1 unit (10%) every 4 seconds: slower (person)

# Night: 3 minutes until daylight; reaching daylight wins
static var NIGHT_LENGTH_S := 180.0        # (person)
const DAWN_START := 0.8              # the sky starts getting lighter in the last 20% (estimated)

# Grandma's day: pacing with frequent pauses, TV, and bed checks
const GRANDMA_PACE_MIN_S := 5.0      # shorter pacing spells: she watches TV more often (estimated)
const GRANDMA_PACE_MAX_S := 10.0
const GRANDMA_PAUSE_EVERY_MIN_S := 2.5   # she stops more often while pacing (person; numbers estimated)
const GRANDMA_PAUSE_EVERY_MAX_S := 6.0
const GRANDMA_PAUSE_MIN_S := 1.5
const GRANDMA_PAUSE_MAX_S := 3.5
static var GRANDMA_TV_CHANCE := 0.8       # after pacing: TV, more often (else she checks the bed) (person; estimated)
const GRANDMA_TV_MIN_S := 25.0       # she watches TV for a longer time (person; numbers estimated)
const GRANDMA_TV_MAX_S := 45.0
const ARMCHAIR_X := 3.5              # where she sits (m)
const TV_X := 5.0                    # TV under the high end of the stairs (m)

# Street houses (two storeys, outside only)
const STREET_HOUSES := [[12.5, 19.0, 0, true], [23.5, 31.0, 1, true], [46.0, 53.0, 2, true]]   # x0, x1 (m), colour, family? (a girl and her dad in all 3, person)
static var CLIMB_SPEED_M := 1.2           # m/s up or down the trellis (estimated)
const LEDGE_H := 3.3                 # window ledge height (m)
const TALK_BLADDER_DRAIN := 0.08     # per second while talking to the girl (estimated)
const TALK_TROUBLE_DRAIN := 0.12     # per second while talking to the girl (estimated)
static var DAD_TROUBLE := 0.35            # angrier: +35% (was 25%) (person: more angry; amount estimated)
const DAD_COOLDOWN_S := 6.0          # (estimated)
const FAMILY_SPEED_M := 0.6          # girl and dad pacing speed (estimated)

# Police see further than grandma
static var POLICE_SIGHT_M := SECTION_M / 3.0   # 5.3 m (person: further range; amount estimated)

# Green bar: getting on with the daughter. Full = you win.
static var GREEN_RATE := 0.039            # per second while talking: 30% faster than before (person; ~26 s of talking)
static var GREEN_POLICE_CUT := 0.25       # a police sighting takes away 1/4 of what's left (person)
static var GREEN_CUT_SPEED := 0.03        # ...draining much more slowly (person; was 0.15/s)
const GREEN_CUT_COOLDOWN_S := 3.0    # a new sighting must be at least this far apart (estimated)

# Trees: drawn in front of everything; standing behind one hides you from the police
const TREES_M := [10.6, 21.2, 35.4, 45.8, 54.5, 60.8]   # at least 4.6 m apart so they never overlap; none in front of doors or the fountain (estimated)
const TREE_HIDE_HALF_M := 0.7        # behind the trunk and bush within this distance (estimated)

# Police can see you under a lamp from further away, like a flashlight beam (person)
static var POLICE_LAMP_SIGHT_M := 8.0     # (estimated)

# The street loops: walking off the far end brings you back to the start of the street
const LOOP_TO_M := 9.0               # just outside grandma's door (estimated)

# Bottles glow a little
const BOTTLE_GLOW_ENERGY := 0.3      # dimmer (person: less light; amount estimated)

# Doors (m) trees must keep clear of, and how far
const TREE_DOOR_CLEAR_M := 1.5
const TREE_FOUNTAIN_CLEAR_M := 4.4   # crown never over the fountain (estimated)

# Trees never overlap
const TREE_MIN_GAP_M := 4.6          # crowns are about 4.4 m wide

# The families: lights on and off, dad sleeps, gets angry fast and calms down slowly
const DAD_SPEED_M := 0.3             # he moves slower than his daughter (person; amount estimated)
const GIRL_LIGHT_ON_MIN_S := 17.25   # her light stays on ~15% longer: 17-35 s... (person)
const GIRL_LIGHT_ON_MAX_S := 34.5
const GIRL_LIGHT_OFF_MIN_S := 8.0    # ...then off 8-15 s (estimated)
const GIRL_LIGHT_OFF_MAX_S := 15.0
const DAD_SLEEP_MIN_S := 12.0        # dad sleeps (light off) 12-25 s... (estimated)
const DAD_SLEEP_MAX_S := 25.0
const DAD_AWAKE_MIN_S := 10.0        # ...then gets up, light on, 10-18 s (estimated)
const DAD_AWAKE_MAX_S := 18.0
const DAD_SIGHT_GIRL_M := 2.5        # sees you within this of his daughter's window (was 1.5: a bit more range, person)
const DAD_SIGHT_OWN_M := 1.5         # ...or in front of his own window (estimated)
static var DAD_ANGER_RISE := 4.0          # anger per second while he sees you: angry in 0.4 s (person: quickly)
static var DAD_ANGER_DECAY := 0.03        # anger per second lost otherwise: ~30 s to calm down (person: slowly)
const DAD_REARM_BELOW := 0.25        # he can add trouble again once he has calmed below this (estimated)

# Drunkenness: fewer drinks (first beer already shows, fully drunk at 4 beers), wears off slower
static var BEERS_TO_DRUNK := 4.0          # beers (standard bottles) to get fully drunk (person: kept in settings.json)
# Dad: angry as soon as any part of you (head included) is above his ground floor, near his house
const DAD_FLOOR_H := 2.6             # top of the houses' ground floor (m)

# Peeing: only behind a bush; slowly lowers the yellow (drunk/bladder) gauge; leaves a puddle
static var PEE_RATE := 0.015               # gauge per second while peeing (slow: a full gauge takes 20 s) (estimated)
static var PEE_SIGHT_M := 12.0            # police spot someone peeing this far away in front of them (person: long range; estimated)
const PEE_SIGHT_ANY_M := 5.0         # ...and this close whichever way they're looking (estimated)
static var POLICE_PEE_TROUBLE := 0.6      # trouble per second while a policeman watches you pee (estimated)
const PUDDLE_GROW := 0.15            # puddle size per second of peeing (0..1) (estimated)
const PUDDLE_FADE := 0.004           # puddles slowly dry up (per second) (estimated)

# Bushes (were trees): just the bushy bottom part, so they're obvious hiding spots
const BUSH_H_M := 1.45
const BUSH_HALF_W_M := 0.95

# Grandma's front door opens as you come near and closes behind you
const DOOR_OPEN_NEAR_M := 1.5        # (estimated)
const DOOR_SWING_SPEED := 5.0        # fully open in 0.2 s (estimated)

# Bottles: varied sizes and random fullness; how drunk one makes you = size x fullness
const BOTTLE_SIZE_MIN := 0.7         # x a standard bottle (estimated)
const BOTTLE_SIZE_MAX := 1.45
const BOTTLE_FULL_MIN := 0.2         # how full (estimated)
const BOTTLE_FULL_MAX := 1.0
const LAMP_SHADOW_REACH_M := 3.7     # lamp shadows reach 15% further too

# The bed: S / Down only puts you to bed right by it; anywhere else it crouches
const BED_X_MAX := 2.6               # the bed and the spot beside it (m)
# Dad sees further and knocks you down
const DAD_SIGHT_EXTRA_M := 2.0       # he watches 2 m beyond each side of his house (person: wider vision; estimated)
const KNOCKDOWN_S := 1.5             # after he spots you, you drop through ledges/boxes to the street (estimated)

# House window lights only show when you're near the house
const HOUSE_LIGHTS_NEAR_M := 5.0     # within this of either end of the house (estimated)
# Dad's sight is centred on where he is as he paces his whole floor; ~15% less reach than before
static var DAD_SIGHT_M := 4.9             # was about 5.75 m from the middle of his house (person: 15% less)
static var DAD_KNOCK_RATE_NEAR := 3.0     # chance per second of knocking you down when he's right by you... (estimated)
static var DAD_KNOCK_RATE_FAR := 0.3      # ...falling to this at the edge of his sight (person: nearer = more likely)

# Each dad sees a random 10-30% less than DAD_SIGHT_M (re-rolled each time he gets up) (person)
const DAD_SIGHT_MIN_F := 0.7
const DAD_SIGHT_MAX_F := 0.9

# Now and then she steps away from her window (light still on) and comes back
const GIRL_AWAY_EVERY_MIN_S := 6.0   # she thinks about stepping away this often... (estimated)
const GIRL_AWAY_EVERY_MAX_S := 14.0
const GIRL_AWAY_CHANCE := 0.5        # ...and does so half the time (person: randomly)
const GIRL_AWAY_MIN_S := 3.0         # gone for 3-8 s (estimated)
const GIRL_AWAY_MAX_S := 8.0

# Landscape: zoom out a little so you can see more of the street (person)
const LANDSCAPE_ZOOM := 0.85         # 1 = as before; 0.85 shows ~18% more street (estimated)
