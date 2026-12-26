extends CanvasLayer
class_name Spotlight
## L17 (Mr. E, Nov 11): the spotlight split-screen. Viewers who support the stream
## get a timed pane on their own hero - in town or down in the scar.
##
## FIXED LANES, each with its own queue and frame colour:
##   top-left     the director (always - the main view)
##   top-right    BITS        gold    any cheer 15 s, 50+ bits 20 s, 100+ bits 30 s
##   bottom-left  SUBSCRIBERS purple  new sub / resub / gift 30 s (a gift bomb: each gifter 30 s)
##   bottom-right POINTS      teal    a channel-points redeem 15 s; a free !look 10 s when it is empty
## L32a (Mr. E, Nov 12): the 2x2 grid is the stream's RESTING state, up 24/7 - it
## never collapses to a single full-screen view or a side-by-side. An idle lane shows
## AMBIENT LIFE: a rotating shot of random heroes, townsfolk, animals or the dungeon
## (a new subject every 20-30 s, preferring something happening - a fight, a catch).
## A paid moment takes its lane for the seconds bought, queued in order; when it ends
## and the queue is empty the lane returns to ambient, never to blank.
##
## API: Spotlight.spotlight(town, uid, lane, seconds, reason) -> the line for the
## Chronicle. (The desktop's town.gd can wrap it as town.spotlight(...); T1's
## EventSub hands bits / subs / points here.) F10 hides the pane labels.
##
## Each pane is a SubViewport at half resolution with its own Camera3D following the
## hero; while the grid is up the main view stops drawing 3D (the director pane
## copies its camera), so the cost is roughly one full view, not five.

const LANES := ["bits", "subs", "points"]
const COL := UiTheme.KIND
## L62 (Mr. E, Nov 13): each pane carries a LANE TITLE in words - DIRECTOR / BITS /
## SUBSCRIBER / CHANNEL POINTS / (ambient) - so a viewer can read what the pane is
## FOR, not just who it follows. The spend prompt: lane colour (L57) says which lane
## visually; the title says the same in words.
const KIND := {"director": "DIRECTOR", "bits": "BITS", "subs": "SUBSCRIBER", "points": "CHANNEL POINTS"}
const LOOK_S := 10.0
const POINTS_S := 15.0
const SUB_S := 30.0
const QUEUE_MAX := 24
const AMB_MIN := 20.0          # L32a: an ambient shot holds 20-30 s, then rotates
const AMB_MAX := 30.0
## L35 (Mr. E, Nov 12): the subs lane must always be showing a SUBSCRIBER's hero. A paid
## sub moment still owns the lane for its full purchased time - the queue below is NOT
## touched. Only an IDLE subs lane rotates, every SUBS_ROT seconds, through the
## subscribers seen this session, newest first.
## Scope: Twitch sends us subscription EVENTS, not a roster of current subscribers, so the
## list builds as subs happen rather than being known at boot. (roster.patrons persists
## GIVERS, but that includes bit-cheerers, so it is deliberately NOT treated as subs.)
# SV-182-D: 60s rotation when the paid queue is empty. Was 15s before -
# too fast for the 2x2 grid to read as "a subscriber".
const SUBS_ROT := 60.0
# SV-182-D: 30-min cap on stacked sub spotlights (resubs / gift sprees
# shouldn't own the pane past half an hour).
const SUB_STACK_CAP := 1800.0

var town: Node3D
var labels_shown := true
## lane -> {cur: {uid, seconds, left, reason}, q: [...]}
var lanes := {}
var _panes := {}           # director / bits / subs / points / wide -> {box, vp, cam, frame, label, bar}
var _layout := ""
var _amb := {}             # L32a: lane -> {node, t} - the ambient subject while the lane is idle
var _amb_rng := RandomNumberGenerator.new()
var _subs_seen: Array = []     # L35: uids seen in the subs lane, newest first
var _subs_i := 0               # L35: where the idle rotation has got to
var _paid_last := {"bits": "", "points": ""}   # Mr. E: bits/points panes rest on the last redeemer
# SV-182-D: expired-sub filter. Seeded by TwitchEventSub._fetch_subs() with
# the CURRENT subscribers. _subs_pick() only considers uids in this set so
# a lapsed subscriber drops out of the rotation next tick. Empty means the
# filter is not yet available (pre-fetch) - _subs_pick behaves as today.
var _subs_current: Dictionary = {}
# SV-182-D: a current sub with no hero gets one !enlist tag per session so
# the subs pane doesn't silently stall on them. Keyed by uid -> true.
var _subs_tagged: Dictionary = {}

## bits -> seconds in the bits lane
## SV-182-B: always 2 minutes regardless of bit count. Mr E's call -
## the bits pane cycles through every cheerer forever once anyone has
## cheered, so a short hold doesn't earn its slot anymore.
static func bits_seconds(_n: int) -> float:
	return 120.0

## the town's spotlight node (made on first use). Shares the "_hud_spot"
## metadata cache with HudDock.spot() so repeat lookups skip the get_children()
## walk on Town. The Spotlight itself is persistent (never queue_free'd in this
## codebase) so the cache is stable; is_instance_valid() guards the rare case.
static func of(t: Node) -> Spotlight:
	if t == null:
		return null
	var cached: Variant = t.get_meta("_hud_spot") if t.has_meta("_hud_spot") else null
	if cached is Spotlight and is_instance_valid(cached):
		return cached
	for c in t.get_children():
		if c is Spotlight:
			t.set_meta("_hud_spot", c)
			return c
	var s := Spotlight.new()
	s.name = "Spotlight"
	t.add_child(s)
	s.setup(t)
	t.set_meta("_hud_spot", s)
	return s

## the API: put a hero in a lane for some seconds (queued if the lane is busy)
static func spotlight(t: Node, uid: String, lane: String, seconds: float, reason: String) -> String:
	var s := of(t)
	return s.put(uid, lane, seconds, reason) if s else ""

func setup(t: Node3D) -> void:
	town = t
	layer = -1                 # over the world, under every panel (Chronicle, frames, chat)
	_amb_rng.randomize()
	for l in LANES:
		lanes[l] = {"cur": {}, "q": []}
		_amb[l] = {}
	for k in ["director", "bits", "subs", "points", "wide"]:
		_panes[k] = _make_pane(k)
	var ch = t.get("chat")
	if ch is ChatCmd:
		(ch as ChatCmd).spot = func(uid: String, lane: String, secs: float, why: String) -> String: return put(uid, lane, secs, why)
	# SV-182-E: raid override - the 4-pane grid stays visible but each
	# non-director lane pins to a raid subject (Jestiny / a defender / a
	# raider) for the duration. Signals come from scripts/raids.gd.
	var rd = t.get("raids")
	if rd:
		if rd.has_signal("bits_summon_started"):
			rd.bits_summon_started.connect(_on_raid_override_start)
		if rd.has_signal("bits_summon_ended"):
			rd.bits_summon_ended.connect(_on_raid_override_end)
	UiTheme.watch(self)
	_relayout(true)
	# SV-176 e19: fake-patron test harness. Mr E can't fire real bits
	# (own account rule), and the subs pane needs a visible rotation to
	# tune against. Pick 2 alive heroes 20 s after boot and seed them
	# into _subs_seen (auto-rotation handled by _subs_pick) + _paid_last
	# for bits / points (both panes "rest" on the last redeemer). A 15 s
	# timer then alternates the bits + points assignment so the panes
	# visibly swap subject. Flip FAKE_PATRONS_ON to false to turn off.
	if FAKE_PATRONS_ON:
		_fake_seed_t = Timer.new()
		_fake_seed_t.wait_time = FAKE_PATRONS_START_S
		_fake_seed_t.one_shot = true
		_fake_seed_t.timeout.connect(_fake_patrons_begin)
		add_child(_fake_seed_t)
		_fake_seed_t.start()

# SV-182-B/C: fake-patron harness OFF for launch. Was true (dev tool to
# get the panes visibly swapping), is now false - the production paths
# below drive each pane cleanly:
#   bits   -> paid cycle, 2 min per cheerer, forever once anyone cheers
#   points -> rests on last redeemer (_paid_last["points"])
#   subs   -> rotates current subs every SUBS_ROT (60s), newest first
const FAKE_PATRONS_ON := false
const FAKE_PATRONS_START_S := 20.0        # delay after boot so heroes exist
const FAKE_PATRONS_CYCLE_S := 15.0        # bits/points swap cadence
var _fake_seed_t: Timer = null
var _fake_cycle_t: Timer = null
var _fake_uids: Array = []
var _fake_i := 0

func _fake_patrons_begin() -> void:
	_fake_patrons_pick()
	_fake_cycle_t = Timer.new()
	_fake_cycle_t.wait_time = FAKE_PATRONS_CYCLE_S
	_fake_cycle_t.one_shot = false
	_fake_cycle_t.timeout.connect(_fake_patrons_tick)
	add_child(_fake_cycle_t)
	_fake_cycle_t.start()

func _fake_patrons_pick() -> void:
	var r = town.get("roster") if town else null
	if r == null:
		return
	var alive: Array = []
	for uid in r.heroes:
		if r.is_alive(uid):
			alive.append(String(uid))
		if alive.size() >= 2:
			break
	if alive.size() < 2:
		# retry in 10 s if the roster is still warming up
		var retry := Timer.new()
		retry.wait_time = 10.0
		retry.one_shot = true
		retry.timeout.connect(_fake_patrons_pick)
		add_child(retry)
		retry.start()
		return
	_fake_uids = alive
	for uid in alive:
		_subs_note(uid)
	_paid_last["bits"] = alive[0]
	_paid_last["points"] = alive[1]
	print("[SV176-DEV] fake patrons seeded: subs=%s  bits=%s  points=%s" % [alive, alive[0], alive[1]])

func _fake_patrons_tick() -> void:
	if _fake_uids.size() < 2:
		return
	_fake_i = (_fake_i + 1) % _fake_uids.size()
	# alternate the bits + points "last redeemer" so both panes swap subject
	_paid_last["bits"] = _fake_uids[_fake_i]
	_paid_last["points"] = _fake_uids[(_fake_i + 1) % _fake_uids.size()]

func restyle() -> void:
	for k in _panes:
		var p: Dictionary = _panes[k]
		(p["label"] as Label).add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_SUBHEAD))
		if p.has("kind"):
			(p["kind"] as Label).add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_LABEL))
		(p["frame"] as Panel).add_theme_stylebox_override("panel", _frame_box(k))
	_relayout(true)

## ---------------------------------------------------------------- the queues

func put(uid: String, lane: String, seconds: float, reason: String) -> String:
	var h: Dictionary = _hero(uid)
	if h.is_empty():
		return "No hero yet - type !enlist to join the valley."
	var nm := HeroBody.display_name(String(h.get("name", uid)))
	var paid_lane := lane
	if lane == "look":
		# free chat: only into the channel-points lane, only when nobody is in it or waiting
		var pl: Dictionary = lanes["points"]
		if not (pl["cur"] as Dictionary).is_empty() or not (pl["q"] as Array).is_empty():
			return "The spotlight is busy - %s's look waits for a quiet moment (or redeem one)." % nm
		lane = "points"
		seconds = LOOK_S
		reason = "took a look"
	if not lanes.has(lane):
		return ""
	if lane == "subs":
		_subs_note(uid)            # L35: remember them for the idle rotation
	elif paid_lane == "bits" or paid_lane == "points":
		_paid_last[paid_lane] = uid
	var L: Dictionary = lanes[lane]
	# SV-182-E: during a bits_summon raid, paid moments queue but do NOT
	# interrupt the raid override panes. They'll naturally take their lane
	# via _process() once _raid_override flips false.
	if _raid_override and lane != "subs":
		if (L["q"] as Array).size() >= QUEUE_MAX:
			return "The %s spotlight queue is full." % lane
		(L["q"] as Array).append({"uid": uid, "seconds": seconds, "left": seconds, "reason": reason})
		return "%s waits for the raid to pass (%s queue #%d) - %s." % [nm, lane, (L["q"] as Array).size(), reason]
	# SV-182-D: subs stacking. If the same uid is already current OR in the
	# queue, extend their seconds up to SUB_STACK_CAP rather than enqueueing
	# a duplicate. Lets a Tier 3 resub land cleanly atop their Tier 1 that's
	# still on screen instead of starving the queue.
	if lane == "subs":
		if not (L["cur"] as Dictionary).is_empty() and String((L["cur"] as Dictionary).get("uid", "")) == uid:
			var cur_d := L["cur"] as Dictionary
			var new_left: float = minf(float(cur_d["left"]) + seconds, SUB_STACK_CAP)
			var new_secs: float = minf(float(cur_d["seconds"]) + seconds, SUB_STACK_CAP)
			cur_d["left"] = new_left
			cur_d["seconds"] = new_secs
			return "%s's spotlight extended to %d seconds - %s." % [nm, int(new_left), reason]
		for existing in (L["q"] as Array):
			if existing is Dictionary and String(existing.get("uid", "")) == uid:
				var ne: float = minf(float(existing["left"]) + seconds, SUB_STACK_CAP)
				var ns: float = minf(float(existing["seconds"]) + seconds, SUB_STACK_CAP)
				existing["left"] = ne
				existing["seconds"] = ns
				return "%s's queued spotlight extended to %d seconds - %s." % [nm, int(ne), reason]
	var e := {"uid": uid, "seconds": seconds, "left": seconds, "reason": reason}
	if (L["cur"] as Dictionary).is_empty():
		L["cur"] = e
		_relayout()
		return "Spotlight on %s - %s." % [nm, reason]
	if (L["q"] as Array).size() >= QUEUE_MAX:
		return "The %s spotlight queue is full." % lane
	(L["q"] as Array).append(e)
	return "%s is in the %s spotlight queue (#%d) - %s." % [nm, lane, (L["q"] as Array).size(), reason]

func busy() -> Array:
	return LANES.filter(func(l): return not (lanes[l]["cur"] as Dictionary).is_empty())

func _hero(uid: String) -> Dictionary:
	var r = town.get("roster") if town else null
	if r is Roster:
		return (r as Roster).get_hero(uid)
	return {}

## where the hero stands now: their body below in a delve, else in town
func body_of(uid: String) -> Node3D:
	if town == null:
		return null
	for c in town.get_children():
		if c is Delve:
			for m: Dictionary in (c as Delve).party:
				var b = m.get("body")
				if String((m.get("h", {}) as Dictionary).get("id", "")) == uid and is_instance_valid(b) and (b as Node3D).is_inside_tree():
					return b
	var hs = town.get("heroes")
	if hs is Dictionary and (hs as Dictionary).has(uid) and is_instance_valid(hs[uid]):
		return hs[uid]
	return null

## FX-18 H: weather rendered only in the DIRECTOR pane (one world-space emitter at 40 m, 220 m wide - the
## small panes saw a few stray drops or none). Each non-director pane now carries its own emitter that
## follows its camera, so rain / snow / thunder reads in every pane. Called by town._weather_state.
var _pane_weather_kind := "clear"
func set_pane_weather(kind: String, intensity: float) -> void:
	_pane_weather_kind = kind
	var n := 0
	for k in _panes.keys():
		if String(k) == "director":
			continue
		var cam: Camera3D = _panes[k].get("cam", null)
		if cam == null or not is_instance_valid(cam):
			continue
		var old := cam.get_parent().get_node_or_null("PaneWeather")
		if old != null:
			old.queue_free()
		if kind == "clear":
			continue
		var p := CPUParticles3D.new()
		p.name = "PaneWeather"
		p.top_level = true
		p.local_coords = false
		p.emitting = true
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(14.0, 0.2, 14.0)
		p.direction = Vector3(0, -1, 0)
		p.spread = 3.0
		p.amount = int(clampf(1400.0 * intensity, 700.0, 1600.0))
		p.lifetime = 1.4
		p.gravity = Vector3(0, -12.0, 0)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.05, 0.9)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_color = Color(0.7, 0.82, 1.0, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.material = mat
		if kind == "snow":
			qm.size = Vector2(0.14, 0.14)
			mat.albedo_color = Color(1, 1, 1, 0.9)
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.5
			p.gravity = Vector3(0, -1.2, 0)
			p.lifetime = 7.0
			p.amount = 800
			qm.size = Vector2(0.17, 0.17)
		else:
			p.initial_velocity_min = 10.0
			p.initial_velocity_max = 14.0
		p.mesh = qm
		cam.get_parent().add_child(p)
		n += 1
	print("[WEATHER-PANES] kind=", kind, " panes=", n)

func _follow_pane_weather() -> void:
	if _pane_weather_kind == "clear":
		return
	for k in _panes.keys():
		var cam: Camera3D = _panes[k].get("cam", null)
		if cam == null or not is_instance_valid(cam):
			continue
		var w := cam.get_parent().get_node_or_null("PaneWeather")
		if w == null:
			continue
		var fwd := -cam.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.ZERO
		(w as Node3D).global_position = cam.global_position + fwd * 7.0 + Vector3(0, 9.0, 0)
		(w as CPUParticles3D).emitting = cam.global_position.y > -100.0     # Mr E 15 Dec: it rained inside the dungeon (floors sit 400 m below the valley)

func _process(delta: float) -> void:
	if _suspended:
		return                              # L51: the Satchel holds the screen
	_follow_pane_weather()
	var real := delta / maxf(Engine.time_scale, 0.001)
	var changed := false
	for l in LANES:
		var L: Dictionary = lanes[l]
		var cur: Dictionary = L["cur"]
		if cur.is_empty():
			continue
		cur["left"] = float(cur["left"]) - real
		if float(cur["left"]) <= 0.0 or not _hero_ok(String(cur["uid"])):
			# SV-182-B: the bits lane CYCLES - a finished bits paid moment is
			# re-appended to its own queue so every cheerer gets their 2 min
			# again, forever once anyone has cheered. Other lanes drop the
			# finished moment and fall back to their resting / rotation.
			var done := cur
			L["cur"] = (L["q"] as Array).pop_front() if not (L["q"] as Array).is_empty() else {}
			if l == "bits" and _hero_ok(String(done.get("uid", ""))):
				done["left"] = float(done.get("seconds", 120.0))
				(L["q"] as Array).append(done)
			if (L["cur"] as Dictionary).is_empty():
				(_amb[l] as Dictionary)["t"] = 0.0   # re-pick the resting subject at once
			changed = true
	if changed:
		_relayout()
	_amb_tick(real)
	if _layout != "off" and _layout != "":
		_follow(real)
		_cheap(real)

## L35: remember a subscriber. Newest goes to the front and becomes the next face the
## idle lane shows, which is Mr. E's "priority to the newest subscriber".
func _subs_note(uid: String) -> void:
	if uid == "":
		return
	_subs_seen.erase(uid)
	_subs_seen.push_front(uid)
	_subs_i = 0
	if _subs_seen.size() > 64:
		_subs_seen.resize(64)

## L35: the idle subs lane picks a SUBSCRIBER's hero, newest first, rotating every
## SUBS_ROT seconds. Skips anyone another pane already holds, so no subject shows twice.
## No subscriber hero standing up right now -> the ordinary ambient pick, never blank (L32a).
## SV-182-D:
##  - filter to CURRENT subs (_subs_current, seeded by _fetch_subs); if the filter
##    hasn't loaded yet, fall through to the legacy all-seen rotation.
##  - a current sub with no hero gets one !enlist tag per session so the pane
##    doesn't silently stall on them; they stay skipped until they enlist.
##  - top-5-followers fallback is deferred to SV-183 per directive section F.
##    When _subs_seen is empty or none qualify, fall straight to _amb_pick.
func _subs_pick() -> void:
	var A: Dictionary = _amb["subs"]
	var last = A.get("node")
	var used: Array = []
	for k in LANES:
		var pb := paid_target(k)
		if pb:
			used.append(pb)
		if k != "subs":
			var an = (_amb[k] as Dictionary).get("node")
			if an != null and is_instance_valid(an):
				used.append(an)
	var have_filter := not _subs_current.is_empty()
	var n := _subs_seen.size()
	for i in n:
		var uid := String(_subs_seen[(_subs_i + i) % n])
		# SV-182-D: expired-sub filter. If the filter is loaded and this uid
		# isn't in the current-subs set, skip it - a lapsed subscriber drops
		# out of the rotation.
		if have_filter and not _subs_current.has(uid):
			continue
		var b := body_of(uid)
		# SV-182-D: no hero -> tag once in chat with !enlist, then skip.
		# The tag only fires for CURRENT subs so we don't nag lapsed ones.
		if b == null and have_filter and _subs_current.has(uid) and not _subs_tagged.has(uid):
			_subs_tagged[uid] = true
			_enlist_nudge(uid)
			continue
		if b != null and is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() \
			and not used.has(b) and (n == 1 or b != last):
			_subs_i = (_subs_i + i + 1) % n
			A["node"] = b
			A["t"] = SUBS_ROT
			if (_panes["subs"]["box"] as Control).visible:
				_snap("subs")
			return
	# Mr E: with ONE enlisted subscriber the "not the same as last" rule emptied the list and the
	# pane wandered off to a random NPC. Hold on the subscriber's own hero instead.
	if last != null and is_instance_valid(last) and not (last is Townsfolk and not (last is HeroBody)) and (last as Node3D).is_inside_tree() \
			and (last as Node3D).is_visible_in_tree():
		A["node"] = last
		A["t"] = SUBS_ROT
		return
	# Mr E: the subscriber pane stays on a SUBSCRIBER. If the only one is busy in another pane (or was
	# the last pick) hold them anyway; the ambient pick (any hero, a bot) is only for no subscriber at all.
	for uid2 in _subs_seen:
		if have_filter and not _subs_current.has(String(uid2)):
			continue
		var b2 := body_of(String(uid2))
		if b2 != null and is_instance_valid(b2) and b2.is_inside_tree() and b2.is_visible_in_tree():
			A["node"] = b2
			A["t"] = SUBS_ROT
			return
	_amb_pick("subs")

## SV-182-D: tell a sub with no hero to type !enlist. One tag per uid per
## session, routed through TwitchEventSub.announce() so it reads as the bot
## speaking, not the stream chat. Silent if we can't resolve the display name.
func _enlist_nudge(uid: String) -> void:
	if town == null:
		return
	var tv = town.get("twitch")
	if tv == null or not tv.has_method("announce"):
		return
	var r = town.get("roster") if town else null
	var nm := uid
	if r is Roster:
		var h = (r as Roster).get_hero(uid)
		if h is Dictionary and h.has("name"):
			nm = String(h.get("name", uid))
	tv.call("announce", "@%s, enlist with !enlist to claim your spotlight, friend." % nm)

## SV-182-D: TwitchEventSub._fetch_subs() calls this with the current-sub uid
## set so the subs pane filters its rotation against it. A uid already in
## _subs_seen whose status has lapsed drops out of the pick next tick.
func set_subs_current(uids: Array) -> void:
	_subs_current = {}
	for u in uids:
		_subs_current[String(u)] = true

## Mr. E: the bits / points panes rest on the LAST redeemer - they stay featured, and the
## pane follows their body (into a delve too) until someone new redeems. No valid body
## (gone / dead / no hero yet) -> the ordinary ambient pick, never blank.
func _rest_pick(l: String) -> void:
	var uid := String(_paid_last.get(l, ""))
	if uid != "":
		var b := body_of(uid)
		if b != null and is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree():
			var A: Dictionary = _amb[l]
			A["node"] = b
			A["t"] = SUBS_ROT
			if (_panes[l]["box"] as Control).visible:
				_snap(l)
			return
	_amb_pick(l)

## L32a: each idle lane holds its ambient subject 20-30 s, then rotates to another
var handoff_swaps := 0     # L64.4: how many times a pane gave up the body the director cut to

# SV-182-E: raid-override state. When bits_summon_started fires the non-director
# lanes pin to raid subjects (Jestiny / a defender / a raider) and stay there
# until bits_summon_ended. Paid moments during the override queue (put() enforces).
var _raid_override := false
var _raid_pinned: Dictionary = {}       # lane -> Node3D the pane pins to

func _on_raid_override_start() -> void:
	_raid_override = true
	_pin_raid_angles()
	for l in LANES:
		(_amb[l] as Dictionary)["t"] = 0.0
	# SV-191-D: raid-override text labels. Each pane gets a bright summary strip
	# so viewers can read the pane's role in the fight at a glance ("Bits pane:
	# the boss", "Points pane: THE HOST IS AT THE GATES"). Updated per tick in
	# _raid_label_tick while the override is on.
	_raid_label_ensure()
	_raid_label_show(true)
	_relayout()

func _on_raid_override_end() -> void:
	_raid_override = false
	_raid_pinned.clear()
	_raid_label_show(false)
	for l in LANES:
		(_amb[l] as Dictionary)["t"] = 0.0   # re-pick resting subject at once
	_relayout()

## SV-191-D: one Label per raid-override pane, created once and reused. Lives
## inside each pane's own box so HudDock keeps it with the pane.
var _raid_labels: Dictionary = {}       # lane -> Label

func _raid_label_ensure() -> void:
	for l in LANES:
		if _raid_labels.has(l) and is_instance_valid(_raid_labels[l]):
			continue
		var p: Dictionary = _panes.get(l, {})
		if p.is_empty():
			continue
		var box: Control = p["box"]
		var lb := Label.new()
		lb.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_SUBHEAD))
		lb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		lb.add_theme_constant_override("outline_size", UiTheme.px(6))
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.visible = false
		lb.position = Vector2(UiTheme.px(12), UiTheme.px(54))
		box.add_child(lb)
		_raid_labels[l] = lb

func _raid_label_show(on: bool) -> void:
	for l in LANES:
		if not _raid_labels.has(l):
			continue
		var lb: Label = _raid_labels[l]
		if is_instance_valid(lb):
			lb.visible = on
			if on:
				lb.text = _raid_label_text(l)

func _raid_label_text(l: String) -> String:
	match l:
		"bits":
			var cred := _raid_summon_credit()
			return "SUMMONED BY @%s" % cred if cred != "" else "THE BOSS"
		"points":
			return "THE HOST IS AT THE GATES"
		"subs":
			return "DEFENDERS OF BELLMIRE"
	return ""

## SV-191-D / SV-191-L: shared helper so the pane label and the UI banner read
## the same credit when raids.gd set it ahead of the raid.
func _raid_summon_credit() -> String:
	if town == null:
		return ""
	var rd = town.get("raids")
	if rd == null:
		return ""
	var cred: Variant = rd.get("_bits_summon_banner_credit")
	return String(cred) if cred != null else ""

func _pin_raid_angles() -> void:
	_raid_pinned.clear()
	if town == null:
		return
	var rd = town.get("raids")
	if rd == null:
		return
	# Jestiny for bits (she's the whole reason this raid fires).
	var raiders: Array = []
	var raw = rd.get("raiders")
	if raw is Array:
		raiders = raw
	var jes: Node3D = _find_jestiny(raiders)
	if jes != null:
		_raid_pinned["bits"] = jes
	# A defender hero for subs - first live hero body picked out.
	var hs = town.get("heroes")
	if hs is Dictionary:
		for uid in hs:
			var b = hs[uid]
			if is_instance_valid(b) and (b as Node3D).is_inside_tree() and (b as Node3D).is_visible_in_tree():
				_raid_pinned["subs"] = b
				break
	# A raider (not Jestiny) for points, so the pane shows the enemy line.
	for r in raiders:
		if not (r is Dictionary):
			continue
		if String(r.get("name", "")) == "Jestiny":
			continue
		var node = r.get("node")
		if node != null and is_instance_valid(node) and (node as Node3D).is_inside_tree():
			_raid_pinned["points"] = node
			break

func _find_jestiny(raiders: Array) -> Node3D:
	for r in raiders:
		if r is Dictionary and String(r.get("name", "")) == "Jestiny":
			var node = r.get("node")
			if node != null and is_instance_valid(node):
				return node
	return null

func _amb_tick(real: float) -> void:
	var dsub := _director_subject()
	for l in LANES:
		if not (lanes[l]["cur"] as Dictionary).is_empty():
			continue
		var A: Dictionary = _amb[l]
		A["t"] = float(A.get("t", 0.0)) - real
		# SV-182-E: during a raid override each lane sticks to its pinned
		# raid subject; if the pin is stale (left the tree, died), we try
		# to re-pin from the current raid state before falling back to
		# normal rotation.
		if _raid_override:
			var pinned = _raid_pinned.get(l)
			if pinned == null or not is_instance_valid(pinned) or not (pinned as Node3D).is_inside_tree():
				_pin_raid_angles()
				pinned = _raid_pinned.get(l)
			if pinned != null and is_instance_valid(pinned):
				if A.get("node") != pinned:
					A["node"] = pinned
					A["t"] = 999.0
					if (_panes[l]["box"] as Control).visible:
						_snap(l)
				continue
			# nothing pinned yet: fall through to normal picks
		var n = A.get("node")
		# L64.4: the director cut to the body this idle (ambient or resting-on-a-redeemer) pane
		# is showing - the pane yields at once, to an ordinary ambient pick (which already
		# avoids the director's selection), so one body is never on screen twice
		A["hand_t"] = float(A.get("hand_t", 0.0)) - real
		if dsub != null and n == dsub and float(A["hand_t"]) <= 0.0:
			A["hand_t"] = 1.0              # nobody else to show: do not re-pick every frame
			handoff_swaps += 1
			_amb_pick(l)
			continue
		if n == null or not is_instance_valid(n) or not (n as Node3D).is_inside_tree() or float(A["t"]) <= 0.0:
			if l == "subs":
				_subs_pick()       # L35: a subscriber's hero, not just anyone
			elif l == "bits" or l == "points":
				_rest_pick(l)      # Mr. E: hold on the last redeemer, follow them
			else:
				_amb_pick(l)

## L38: is this shot worth cutting to, or is it a rooftop / a wall / the inside of a stall?
## Reuses the eye's OWN framing test (RtsCamera.frame_clear) rather than a second rule, so
## a pane judges a composition exactly the way the main camera does: the camera must not be
## inside geometry and the near part of the lower frame must be free of roofs and walls.
func _shot_ok(t: Node3D, p: Dictionary) -> bool:
	var eye := _eye()
	if eye == null:
		return true                      # no eye to ask: do not block the pick
	if not is_instance_valid(t) or not t.is_inside_tree():
		return false
	var at := t.global_position + Vector3(0, 1.0, 0)
	# Test the position the camera will ACTUALLY take. _offset_lane can swing a lane 90 /
	# -90 / 180 degrees round a crowded subject (L22), so testing the plain behind-offset
	# judged a shot the pane was never going to use - which is how a roof-filling frame got
	# through in the busiest spot on the board. It records crowd/cut state, so snapshot those
	# and put them back: a test must not change what the pane does next.
	var had_crowd = p.get("crowd")
	var had_cut = p.get("cut")
	var pos := at + _offset_lane(String(p.get("key", "")), t)
	if had_crowd == null:
		p.erase("crowd")
	else:
		p["crowd"] = had_crowd
	if had_cut == null:
		p.erase("cut")
	else:
		p["cut"] = had_cut
	var sz: Vector2 = (p["box"] as Control).size
	var aspect := sz.x / maxf(1.0, sz.y)
	# L38b: frame_clear knows the town's HOUSES only - the valley's props (carts, barrels,
	# beams, fences) are invisible to it, and a cart beam right at the lens was the next
	# failure after the density pass. A physics ray from where the camera would sit to the
	# subject's head catches anything solid that the house model misses.
	var w := town.get_world_3d()
	if w != null and w.direct_space_state != null:
		var q := PhysicsRayQueryParameters3D.create(pos, at)
		q.collide_with_areas = false
		var hit := w.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var owns := false
			var n: Node = hit.get("collider") as Node
			while n != null:
				if n == t:
					owns = true
					break
				n = n.get_parent()
			if not owns:
				_amb_blocked += 1
				return false
	eye._clear_near(at, (pos - at).length())
	return eye.frame_clear(at, pos, (p["cam"] as Camera3D).fov, aspect)

## L38: draw a weighted candidate whose shot is actually legible. The old code drew once
## and took whatever came out, which is why so many panes opened on bare grass or a blank
## wall. Now a draw is TESTED; a badly framed candidate is dropped and another is drawn.
## If every try fails we still return the first draw rather than go blank (L32a).
const FRAME_TRIES := 6
## L38: how near another subject must be to count as company (m)
const AMB_NEAR := 14.0
## L38: how far a lane's subject must stand from what another pane is showing (m)
const AMB_APART := 12.0
## L38b: how many candidate shots the ray gate has thrown out (read by the look script)
static var _amb_blocked := 0

func _draw_framed(pool: Array, total: float, l: String) -> Node3D:
	var left := pool.duplicate()
	var run := total
	var first: Node3D = null
	for _try in FRAME_TRIES:
		if left.is_empty():
			break
		var r := _amb_rng.randf() * run
		var hit := -1
		for i in left.size():
			r -= float(left[i][0])
			if r <= 0.0:
				hit = i
				break
		if hit < 0:
			hit = left.size() - 1
		var n: Node3D = left[hit][1]
		if first == null:
			first = n
		if _shot_ok(n, _panes[l]):
			return n
		run -= float(left[hit][0])
		left.remove_at(hit)
	return first

## a new ambient subject for the lane: something happening first (a fight below, a catch
## being landed), then viewers' heroes, townsfolk at large, the animals - never a body
## another pane or the director already shows, never the same subject twice running
func _amb_pick(l: String) -> void:
	var A: Dictionary = _amb[l]
	var last = A.get("node")
	var used: Array = []
	for k in LANES:
		var pb := paid_target(k)
		if pb:
			used.append(pb)
		if k != l:
			var an = (_amb[k] as Dictionary).get("node")
			if an != null and is_instance_valid(an):
				used.append(an)
	var eye := _eye()
	if eye and eye.get("selected") != null and is_instance_valid(eye.get("selected")):
		used.append(eye.get("selected"))
	var c: Array = []            # [weight, node]
	for d in town.get_children():
		if d is Delve and (d as Delve).dun != null and is_instance_valid((d as Delve).dun):
			var w := 6.0 if String((d as Delve).state) == "fight" else 3.0
			for m in (d as Delve)._alive():
				var b = m.get("body")
				if is_instance_valid(b) and (b as Node3D).is_inside_tree():
					c.append([w, b])
	var ang = town.get("anglers")
	if ang is Array:
		for a in ang:
			if is_instance_valid(a) and a.get_parent() is Node3D \
					and (a.state == Angler.S.REEL or a.state == Angler.S.SHOW or a.state == Angler.S.BITE):
				c.append([5.0, a.get_parent()])
	var hs = town.get("heroes")
	if hs is Dictionary:
		for uid in hs:
			if is_instance_valid(hs[uid]) and (hs[uid] as Node3D).is_visible_in_tree():
				c.append([2.0, hs[uid]])
	# Mr E: the subscriber / channel-point / bits panes show VIEWERS' heroes, never NPCs. Townsfolk are
	# only a last resort when no hero body exists in the town at all (so a fresh stream is not blank).
	var _hero_ct := 0
	for e0 in c:
		if e0[1] is HeroBody:
			_hero_ct += 1
	var folk := town.find_children("*", "Townsfolk", false, false)
	if _hero_ct > 0 or (last != null and is_instance_valid(last) and not (last is Townsfolk and not (last is HeroBody))):
		folk.clear()
	folk.shuffle()
	# SV-176 e20: draw from a wider sample of townspeople and weight them
	# higher so the ambient pane lands on a named villager by default,
	# not on livestock. Was 12 / [1.5] - now 24 / [3.0].
	for f in folk.slice(0, 24):
		if (f as Node3D).is_visible_in_tree():
			c.append([3.0, f])
	# SV-176 e20: livestock REMOVED from the ambient pool per Mr E. The
	# low weight (0.35) still occasionally won when few townsfolk were
	# in view, and the subs / channel-points panes kept settling on
	# cattle. If everything else is empty, the pane holds its last
	# subject (A.get("node")) rather than cutting to scenery.
	# L38: skip what another pane already shows - and anything standing within AMB_APART of
	# it. Excluding only the exact NODE put two lanes on the same stretch of river in the
	# first pass; the viewer reads that as one shot shown twice.
	var pool: Array = []
	for pass_i in 2:
		for e in c:
			if used.has(e[1]) or e[1] == last:
				continue
			if pass_i == 0:
				var ep: Vector3 = (e[1] as Node3D).global_position
				var crowded := false
				for u in used:
					if is_instance_valid(u) and ep.distance_to((u as Node3D).global_position) < AMB_APART:
						crowded = true
						break
				if crowded:
					continue
			pool.append(e)
		if not pool.is_empty():
			break                    # second pass only if the spacing rule left nothing
	# L38: prefer somewhere something is HAPPENING. The old weighting rated a lone sheep in
	# an empty field the same as a busy market corner, which is why the recordings were full
	# of bare grass, open water and a blank verge: the subject WAS framed, there was just
	# nothing around it to read. Each candidate's weight is now multiplied by how many OTHER
	# candidates stand within AMB_NEAR of it, so crowds, a working dock and a party below
	# outrank a solitary animal in a paddock.
	# Company is counted from PEOPLE only (weight >= 1.5: townsfolk, heroes, delvers, a catch
	# being landed) - counting every body made a herd of cows or a raft of ducks the densest
	# thing in the valley, which is exactly the bare-field and open-water shots in the
	# recordings. Densities are taken from the BASE weights so the pass cannot feed itself.
	var total := 0.0
	var base: Array = []
	for e in pool:
		base.append(float(e[0]))
	for i in pool.size():
		var here: Vector3 = (pool[i][1] as Node3D).global_position
		var near := 0
		for j in pool.size():
			if j != i and base[j] >= 1.5 \
				and here.distance_to((pool[j][1] as Node3D).global_position) < AMB_NEAR:
				near += 1
		pool[i][0] = base[i] * (1.0 + 0.7 * minf(float(near), 5.0))
		total += float(pool[i][0])
	var pick: Node3D = null
	if not pool.is_empty():
		pick = _draw_framed(pool, total, l)   # L38: a draw whose shot is actually legible
	elif last != null and is_instance_valid(last) and (last as Node3D).is_inside_tree():
		pick = last                      # nobody else about: keep the shot rather than go blank
	A["node"] = pick
	A["t"] = _amb_rng.randf_range(AMB_MIN, AMB_MAX)
	if (_panes[l]["box"] as Control).visible:
		_snap(l)                         # a rotation is a cut, not a swoop across the town

## FPS (the desktop is chasing stutter): the lane panes take turns, one a frame,
## so each lane runs at a third of the game rate and the cost is about two views;
## they see the town's sky, fog and daylight but no SSAO (re-copied 2x a second).
var _env_t := 9.0
static var period := {"bits": 3, "subs": 2, "points": 3}     # a lane draws every nth frame
var drawn := {}                  # lane -> frames drawn (measurements)
var _lane_env: Environment
var _frame := 0

func _cheap(real: float) -> void:
	_frame += 1
	var i := 0
	for l in LANES:
		var p: Dictionary = _panes[l]
		if (p["box"] as Control).visible:
			# round five: a pane with no good shot keeps its last picture; the subscriber pane draws more often
			var turn := (_frame + i) % int(period.get(l, 3)) == 0
			(p["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE if turn and not bool(p.get("hold", false)) else SubViewport.UPDATE_DISABLED
			if turn and not bool(p.get("hold", false)):
				drawn[l] = int(drawn.get(l, 0)) + 1
			i += 1
	_env_t += real
	if _env_t < 0.5:
		return
	_env_t = 0.0
	var src: Environment = null
	for c in town.get_children():
		if c is WorldEnvironment:
			src = (c as WorldEnvironment).environment
			break
	if src == null:
		return
	_lane_env = src.duplicate(false)
	_lane_env.ssao_enabled = false
	_lane_env.ssil_enabled = false
	_lane_env.ssr_enabled = false
	_lane_env.sdfgi_enabled = false
	_lane_env.volumetric_fog_enabled = false
	for k in ["bits", "subs", "points", "wide"]:
		# L28b: a lane looking into a delve sees that floor's own air (cheap: no SSAO)
		var lc: Camera3D = _panes[k]["cam"]
		var fe := DungeonHD.env_at(get_tree(), lc.global_position, true) if lc.is_inside_tree() else null
		lc.environment = fe if fe != null else _lane_env

## while the grid is up the panes carry the view (feed_hud / hero_body read this)
static func grid_up(t: Node) -> bool:
	if t == null:
		return false
	for c in t.get_children():
		if c is Spotlight:
			return (c as Spotlight)._layout != "off"
	return false

func _hero_ok(uid: String) -> bool:
	return not _hero(uid).is_empty()

## ---------------------------------------------------------------- the panes

## L32a: an ambient (idle) lane wears the thin muted frame, so a paid moment's
## gold / purple / teal visibly takes the pane
func _frame_box(k: String, amb := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	var w := UiTheme.px(6) if k in LANES and not amb else UiTheme.px(2)
	sb.border_width_left = w
	sb.border_width_right = w
	sb.border_width_top = w
	sb.border_width_bottom = w
	sb.border_color = COL["wide"] if amb else COL[k]
	return sb

## Design rule (Mr E, Dec 13): his clicks/hotkeys drive the DIRECTOR pane only; BITS / SUBS / CHANNEL POINTS
## stay view-only. Returns {ok, cam, pos}: ok=false when the grid is up and the cursor is NOT over the
## director pane; otherwise pos is the cursor in that pane's own viewport pixels and cam its camera.
func director_pick(at: Vector2) -> Dictionary:
	if not visible or not _panes.has("director"):
		return {"ok": true, "cam": null, "pos": at}
	var p: Dictionary = _panes["director"]
	var box: Control = p["box"]
	if not box.visible:
		return {"ok": true, "cam": null, "pos": at}
	var r := box.get_global_rect()
	if not r.has_point(at) or r.size.x < 1.0 or r.size.y < 1.0:
		return {"ok": false, "cam": null, "pos": at}
	var vp: SubViewport = p["vp"]
	var local := (at - r.position) * (Vector2(vp.size) / r.size)
	return {"ok": true, "cam": p["cam"], "pos": local}

func _make_pane(k: String) -> Dictionary:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.name = "Pane_" + k
	HudDock.mark(box, k)                 # L21: a pane and everything on it lives in that pane
	box.visible = false
	add_child(box)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 1                                  # D49: all panes at full pane-pixel resolution (was: non-director at 1/2 -> 1/4 pixels)
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # D49: explicit linear, never NEAREST
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(svc)
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.msaa_3d = Viewport.MSAA_DISABLED                     # D49 WAS 2x — SV-168 r2: MSAA off on panes to match main viewport; FSR2 upscale handles edges
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED # D49 WAS FXAA — SV-168 r2: off, FSR2 handles AA cheaply
	if k != "director":
		# FPS (the desktop is chasing stutter): the small panes skip omni/spot shadows,
		# take coarser LODs and see 150 m, not the whole valley
		vp.positional_shadow_atlas_size = 0
		vp.mesh_lod_threshold = 1.0   # Mr E: 8.0 dropped the eyes and mouth (small face polygons) in the BITS/SUBS/POINTS panes; the director pane runs the default
	svc.add_child(vp)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # cameras move in _process; bodies are interpolated
	cam.fov = 50.0
	cam.far = 1500.0 if k in ["director", "wide"] else 150.0
	vp.add_child(cam)
	cam.current = true
	cam.add_to_group("ear_cams")
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _frame_box(k))
	box.add_child(frame)
	# the viewer, their hero and why they are here - across the top, on a chip of the lane colour
	var lb := Label.new()
	lb.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_SUBHEAD))
	lb.add_theme_color_override("font_color", UiTheme.WHITE)
	lb.add_theme_color_override("font_outline_color", UiTheme.INK)
	lb.add_theme_constant_override("outline_size", UiTheme.px(6))
	var chip := StyleBoxFlat.new()
	chip.bg_color = UiTheme.chip_bg(COL[k], 0.88, UiTheme.WHITE)
	chip.content_margin_left = UiTheme.px(12)
	chip.content_margin_right = UiTheme.px(12)
	chip.content_margin_top = UiTheme.px(4)
	chip.content_margin_bottom = UiTheme.px(4)
	lb.add_theme_stylebox_override("normal", chip)
	lb.position = Vector2(UiTheme.px(10), UiTheme.px(10))
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.visible = false                 # L57: now-watching label on every pane; _labels() manages it
	box.add_child(lb)
	# L62: the lane TITLE - DIRECTOR / BITS / SUBSCRIBER / CHANNEL POINTS (with "(ambient)"
	# on an idle paid lane) - above the now-watching line, brighter and larger so a viewer
	# reads the KIND first, who second. Stays clear of the Chronicle box like the now-watching
	# label (positioned by _now_watching, L40 rule).
	var kind_lb := Label.new()
	kind_lb.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_LABEL))
	kind_lb.add_theme_color_override("font_color", UiTheme.ON_KIND)
	kind_lb.add_theme_color_override("font_outline_color", UiTheme.INK)
	kind_lb.add_theme_constant_override("outline_size", UiTheme.px(6))
	var kind_chip := StyleBoxFlat.new()
	kind_chip.bg_color = UiTheme.chip_bg(COL[k], 0.97)
	kind_chip.border_color = COL[k]
	kind_chip.set_border_width_all(maxi(2, UiTheme.px(2)))
	kind_chip.set_corner_radius_all(UiTheme.CHIP_RADIUS)
	kind_chip.content_margin_left = UiTheme.px(14)
	kind_chip.content_margin_right = UiTheme.px(14)
	kind_chip.content_margin_top = UiTheme.px(3)
	kind_chip.content_margin_bottom = UiTheme.px(3)
	kind_lb.add_theme_stylebox_override("normal", kind_chip)
	kind_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kind_lb.visible = false
	box.add_child(kind_lb)
	# a thin timer bar along the bottom edge
	var bar := ColorRect.new()
	bar.color = COL[k]
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = k in LANES
	box.add_child(bar)
	return {"box": box, "vp": vp, "cam": cam, "frame": frame, "label": lb, "kind": kind_lb, "bar": bar, "svc": svc, "key": k}

func set_labels(v: bool) -> void:
	labels_shown = v
	_relayout(true)

## L32a: the 2x2 is the resting state - the layout is ALWAYS the grid. The key still
## names the busy lanes, so a lane turning paid or ambient re-lays (frames, labels, cuts).
func _relayout(force := false) -> void:
	if _suspended:
		return                              # L51: folded - do not re-grid under the Satchel
	var b := busy()
	var lay := "grid_" + "_".join(b)
	# L21: the slim bottom chrome (clock / chat) is no pane's. L39: the two pane rows MEET at
	# the cross - L32b's full-width Chronicle band that parted them is gone (Mr. E rejected it);
	# the Chronicle is now a compact box over the cross, covering only the panes' corners.
	var h := (1.0 - HudDock.CHROME) * 0.5
	var y2 := h
	var rects := {"director": Rect2(0, 0, 0.5, h), "bits": Rect2(0.5, 0, 0.5, h),
			"subs": Rect2(0, y2, 0.5, h), "points": Rect2(0.5, y2, 0.5, h)}
	_rects = rects
	if lay == _layout and not force:
		_labels()
		return
	_layout = lay
	visible = true
	# the main view never draws 3D - the panes carry it (the director pane copies its camera)
	var root_vp := get_viewport()
	if root_vp:
		root_vp.disable_3d = true
	for k in _panes:
		var p: Dictionary = _panes[k]
		var box: Control = p["box"]
		var on := rects.has(k)
		box.visible = on
		(p["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		# round five: every pane that is up hears its own surroundings (only the director's eye did)
		(p["vp"] as SubViewport).audio_listener_enable_3d = on and k != "director"
		if on:
			var r: Rect2 = rects[k]
			box.anchor_left = r.position.x
			box.anchor_top = r.position.y
			box.anchor_right = r.end.x
			box.anchor_bottom = r.end.y
			box.offset_left = 0
			box.offset_top = 0
			box.offset_right = 0
			box.offset_bottom = 0
			if k != "director":
				_snap(k)
	_rects = rects
	mode = "grid"
	_masks()
	_labels()

## ---------------------------------------------------------------- L21: the panes' own rules

static var mode := "off"           # "off" / "pair" / "grid" (HeroBody's name layout reads it)
## L51: a panel (the Satchel) can fold the whole grid for a deliberate full-screen
## look, then restore it. While suspended the panes stop rendering and the eye's own
## camera carries the view, so a region-"none" panel (Satchel, Guild Roll) can show.
var _suspended := false
var _rects := {}                    # pane -> Rect2 in 0..1 of the screen
var _pane_subj := {}                # L57: pane -> the subject node its label last named

func mode_now() -> String:
	if _suspended:
		return "off"                                   # L51: folded for a full-screen panel
	return "off" if _layout == "" else "grid"      # L32a: once set up, always the grid

## L51: fold the grid away (panes stop, the eye draws full screen) or bring it back.
func suspend(on: bool) -> void:
	if _suspended == on:
		return
	_suspended = on
	var root_vp := get_viewport()
	if on:
		for k in _panes:
			var pp: Dictionary = _panes[k]
			(pp["box"] as Control).visible = false
			(pp["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
			(pp["vp"] as SubViewport).audio_listener_enable_3d = false
		if root_vp:
			root_vp.disable_3d = false      # the eye's own camera carries the full-screen view
		mode = "off"
	elif _layout != "":
		_relayout(true)                     # back to the grid exactly as it was

## a pane's rect on screen in px (empty when it is not up)
func pane_rect(k: String) -> Rect2:
	if not _rects.has(k):
		return Rect2()
	var r: Rect2 = _rects[k]
	var s := HudDock.screen()
	return Rect2(r.position * s, r.size * s)

## what each pane's camera draws of the world's text (HudDock's layers):
##   the director   everything, but in a quarter no floating text, no townsfolk or monster names
##                  (only the heroes' names, laid out by HeroBody on its screen)
##   a lane         only its own hero's tag; floating text too when it is half the screen
##   the wide view  no text at all
func _masks() -> void:
	var quarter := mode == "grid"
	for k in _panes:
		var cam: Camera3D = _panes[k]["cam"]
		var m := HudDock.ALL & ~HudDock.LANES_MASK
		if k == "director":
			if quarter:
				m &= ~(HudDock.L_FLOAT | HudDock.L_FTAG | HudDock.L_MTAG)
		elif k == "wide":
			m &= ~HudDock.TEXT_MASK
		else:
			m = (HudDock.ALL & ~HudDock.TEXT_MASK) | int(HudDock.L_LANE[k]) | (0 if quarter else HudDock.L_FLOAT)
			var tag = _panes[k].get("tag")
			if tag != null and is_instance_valid(tag) and not _rects.has(k):
				(tag as Label3D).visible = false
		cam.cull_mask = m

## a lane's own name over its hero: only that lane's camera draws it, at a size read on a phone
func _lane_tag(l: String, real: float) -> void:
	var p: Dictionary = _panes[l]
	var tag: Label3D = p.get("tag")
	if tag == null or not is_instance_valid(tag):
		tag = Label3D.new()
		tag.set_meta("lane_tag", true)
		tag.layers = HudDock.L_LANE[l]
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.fixed_size = true
		tag.no_depth_test = true
		tag.render_priority = 10
		tag.font_size = 48
		tag.outline_size = 14
		tag.outline_modulate = UiTheme.TAG_OUTLINE
		tag.modulate = UiTheme.TAG_GOLD
		tag.top_level = true
		town.add_child(tag)
		p["tag"] = tag
	var t := paid_target(l)          # L32a: only a PAID hero gets the name tag, never an ambient subject
	var box: Control = p["box"]
	tag.visible = t != null and box.visible
	if not tag.visible:
		return
	var h := _hero(String(lanes[l]["cur"].get("uid", "")))
	tag.text = HeroBody.display_name(String(h.get("name", "")))
	tag.global_position = t.global_position + Vector3(0, 2.6, 0)
	# fixed size: glyphs ~26 px on the 1080p stream whatever the pane's height
	var ph := maxf(64.0, pane_rect(l).size.y)
	var cam: Camera3D = p["cam"]
	tag.pixel_size = float(UiTheme.px(26)) * 2.0 * tan(deg_to_rad(cam.fov) * 0.5) / (float(tag.font_size) * ph)

func _labels() -> void:
	# L32a: the timer bar and the bright lane frame belong to a paid moment only
	for l in LANES:
		var p: Dictionary = _panes[l]
		var cur: Dictionary = lanes[l]["cur"]
		(p["bar"] as ColorRect).visible = not cur.is_empty()
		(p["frame"] as Panel).add_theme_stylebox_override("panel", _frame_box(l, cur.is_empty()))
	# L57 (Mr. E, Nov 13): "now watching" ABOVE EACH PANE, not one global banner. Every pane
	# in the grid carries its own label naming the subject it follows, so a viewer can tell
	# at a glance which of the four screens is theirs.
	_pane_subj.clear()
	for k in _rects.keys():
		_now_watching(String(k))

## L57: the "now watching" label for one pane - a paid hero (bright lane chip + the reason
## the lane was bought), an idle lane's ambient subject, or the director's own pick. Placed
## at the pane's OUTER-top corner so it clears the central Chronicle box (which covers only
## each pane's INNER corner) and never crosses a pane seam (L40). F10 hides it with the chrome.
## SV-207-I: build the raid-mode suffix for a pane's KIND chip. Returns ""
## when no bits_summon is active (so the normal "ambient" suffix wins on the
## idle branch and no suffix is added on the paid branch). Reads raids on
## demand - no cached ref - so an early call before raids is parented stays
## safe.
func _raid_mode_suffix(k: String) -> String:
	if town == null:
		return ""
	var _r = town.get("raids")
	if _r == null or not bool(_r.get("_bits_summon_active")):
		return ""
	# SV-207-I: Jestiny shows as "JESTINY" on the BITS pane when she's in
	# the active raider list. raids.raiders is an Array of dicts with a
	# "kind" key; we scan for one matching JESTINY_KEY. (raids.gd keeps
	# _jestiny_phase at 1 at rest, so that flag is unreliable for "is she up".)
	var _jestiny_live := false
	var _rs: Variant = _r.get("raiders")
	if _rs is Array:
		for _rr in (_rs as Array):
			if _rr is Dictionary and String((_rr as Dictionary).get("kind", "")) == "jestiny":
				_jestiny_live = true
				break
	match k:
		"bits":
			return " · JESTINY" if _jestiny_live else " · RAID"
		"subs":
			return " · DEFENDING"
		"points":
			return " · RAID"
		"director":
			return " · RAID"
	return ""

func _now_watching(k: String) -> void:
	var p: Dictionary = _panes.get(k, {})
	if p.is_empty():
		return
	var lb: Label = p["label"]
	var kind_lb: Label = p.get("kind")
	var box: Control = p["box"]
	if not labels_shown or not box.visible or not _rects.has(k):
		lb.visible = false
		if kind_lb:
			kind_lb.visible = false
		return
	var who := ""
	var reason := ""
	var paid := false
	var col: Color = COL.get(k, COL["wide"])
	var ambient := false
	if k in LANES:
		var cur: Dictionary = lanes[k]["cur"]
		if not cur.is_empty():
			paid = true
			reason = String(cur.get("reason", ""))
			col = COL[k]
			who = _hero_label(_hero(String(cur["uid"])), String(cur["uid"]))
		else:
			who = _subject_name(_target(k))      # L32a: the idle lane's ambient subject
			col = COL["wide"]
			ambient = true
	else:
		who = _subject_name(_director_subject())
		col = COL["director"]
		if who == "":
			who = "Bellmire"                     # the eye roaming the town, no one subject held
	if who == "":
		lb.visible = false
		# SV-203-F: option (a) chosen by Mr E - the KIND title (BITS / CHANNEL
		# POINTS / SUBSCRIBER / DIRECTOR) stays ALWAYS visible while the pane is
		# up, even when no viewer owns the lane. Prior behaviour hid both
		# labels together, so BITS and CHANNEL POINTS titles disappeared the
		# moment their ambient subject fell through. The KIND chip now paints
		# at the muted (ambient) colour when there is no paid subject.
		if kind_lb:
			# SV-207-I: also reflect the raid in the "no subject yet" chip
			# so the pane never reads "CHANNEL POINTS" bare while a bits_summon
			# host is burning the town.
			var _raid_suffix_only := _raid_mode_suffix(k)
			var kind_only := String(KIND.get(k, k.to_upper())) + _raid_suffix_only
			var kcol_only: Color = COL[k] if (k == "director") else COL.get(k, COL["wide"])
			var kc_only := StyleBoxFlat.new()
			kc_only.bg_color = UiTheme.chip_bg(kcol_only, 0.88)
			kc_only.border_color = COL.get(k, COL["wide"])
			kc_only.set_border_width_all(maxi(2, UiTheme.px(2)))
			kc_only.set_corner_radius_all(UiTheme.CHIP_RADIUS)
			kc_only.content_margin_left = UiTheme.px(14)
			kc_only.content_margin_right = UiTheme.px(14)
			kc_only.content_margin_top = UiTheme.px(3)
			kc_only.content_margin_bottom = UiTheme.px(3)
			kind_lb.add_theme_stylebox_override("normal", kc_only)
			kind_lb.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_LABEL))
			kind_lb.text = kind_only
			kind_lb.visible = true
			var pr_only := pane_rect(k)
			var m_only := float(UiTheme.px(10))
			var left_only := pr_only.position.x < HudDock.screen().x * 0.5 - 1.0
			var bottom_only := k == "subs" or k == "points"
			var kh_only := kind_lb.get_combined_minimum_size().y
			var kw_only := kind_lb.get_combined_minimum_size().x
			var kx_only := m_only if left_only else maxf(m_only, pr_only.size.x - m_only - kw_only)
			var ky_only := (pr_only.size.y - m_only - kh_only) if bottom_only else m_only
			kind_lb.size = Vector2(kw_only, kh_only)
			kind_lb.position = Vector2(roundf(kx_only), roundf(ky_only))
		return
	# L62: the lane kind's title text - "DIRECTOR", "BITS", "SUBSCRIBER", "CHANNEL POINTS",
	# with " \u00b7 ambient" appended on an idle paid lane so a viewer can tell at a glance
	# the lane is unspoken-for and up for grabs.
	# SV-207-I: during an active bits_summon raid every pane reads the raid
	# instead of "ambient", so viewers see the panes TRACKING the raid rather
	# than idling through it. Mode suffix per pane:
	#   bits    -> " \u00b7 RAID" (or " \u00b7 JESTINY" if she's up)
	#   subs    -> " \u00b7 DEFENDING"
	#   points  -> " \u00b7 RAID"
	#   director-> " \u00b7 RAID"
	# Reset to "ambient" as soon as _bits_summon_active flips off.
	var kind_txt := String(KIND.get(k, k.to_upper()))
	var _raid_suffix := _raid_mode_suffix(k)
	if _raid_suffix != "":
		kind_txt += _raid_suffix
	elif ambient:
		kind_txt += " \u00b7 ambient"
	var txt := "Now watching: " + HeroBody.clamp_tokens(who)
	if paid and reason != "":
		txt += " \u2014 " + reason             # em dash before the reason the lane was bought
	if txt.length() > 72:
		txt = txt.substr(0, 71) + "\u2026"       # FX-4: a 60-char handle never blows the chip out
	lb.visible = true
	var chip := StyleBoxFlat.new()
	chip.bg_color = UiTheme.chip_bg(col, 0.90, UiTheme.WHITE)
	chip.content_margin_left = UiTheme.px(12)
	chip.content_margin_right = UiTheme.px(12)
	chip.content_margin_top = UiTheme.px(4)
	chip.content_margin_bottom = UiTheme.px(4)
	lb.add_theme_stylebox_override("normal", chip)
	lb.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_SUBHEAD))
	# SV-168 r2: autowrap to a second line when the font-shrink floor is hit, so
	# "JestSayin96 the Skarkin Duelist — rolled a 18 for t..." no longer gets clipped.
	# The chip stylebox grows to the wrapped label height; content_margin_top/bottom
	# at L820-821 are preserved so the chip keeps its padding.
	lb.clip_text = false
	lb.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	lb.text = txt
	# L62: paint the lane-kind chip at the brighter paid colour (or the muted ambient edge)
	if kind_lb:
		var kcol: Color = COL[k] if (k == "director" or paid) else COL["wide"]
		var kc := StyleBoxFlat.new()
		kc.bg_color = UiTheme.chip_bg(kcol, 0.97 if not ambient else 0.88)
		kc.border_color = COL[k]
		kc.set_border_width_all(maxi(2, UiTheme.px(2)))
		kc.set_corner_radius_all(UiTheme.CHIP_RADIUS)
		kc.content_margin_left = UiTheme.px(14)
		kc.content_margin_right = UiTheme.px(14)
		kc.content_margin_top = UiTheme.px(3)
		kc.content_margin_bottom = UiTheme.px(3)
		kind_lb.add_theme_stylebox_override("normal", kc)
		kind_lb.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.T_PANE_LABEL))
		kind_lb.text = kind_txt
		kind_lb.visible = true
	# L21: the chip never runs past its own pane (a long subject is cut with an ellipsis)
	var fs := lb.get_theme_font_size("font_size")
	var want := lb.get_theme_font("font").get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + float(UiTheme.px(26))
	var pr := pane_rect(k)
	var m := float(UiTheme.px(10))
	var left_col := pr.position.x < HudDock.screen().x * 0.5 - 1.0
	# SV-176 e16: the bottom-row panes (SUBSCRIBER + CHANNEL POINTS) put
	# their labels in the OUTER BOTTOM CORNER instead of the top corner,
	# per Mr E's ask: KIND chip on the bottom edge of the pane with
	# "Now watching: ..." right above it. Top-row panes (DIRECTOR + BITS)
	# keep the top-corner layout. The outer-side logic (left_col) still
	# picks which edge the chip hugs.
	var bottom_row := k == "subs" or k == "points"
	var kind_h := kind_lb.get_combined_minimum_size().y if kind_lb else 0.0
	var kind_w := kind_lb.get_combined_minimum_size().x if kind_lb else 0.0
	var gap := float(UiTheme.px(4))
	var top_y := m
	var label_h := lb.get_combined_minimum_size().y
	var stack_h := kind_h + gap + label_h
	# L57 / L40: keep the labels on the OUTER side of the centre Chronicle box. The box covers
	# each pane's INNER corner; on the BOTTOM row its lower half meets the panes' top edge, so
	# a wide label there must stop short of the box (ellipsised) rather than cross into it.
	var lo := m                              # inner edge of the usable band (pane-local)
	var hi := pr.size.x - m                  # outer edge
	var cbox := HudDock.centre(town)
	# For TOP-row panes the Chronicle box can overlap the TOP labels - the
	# clearance check narrows the usable band. For BOTTOM-row panes the
	# labels live at the pane's BOTTOM edge, far from the Chronicle, so no
	# clearance is needed.
	if not bottom_row and cbox.size.x > 0.0 and pr.position.y + top_y + stack_h > cbox.position.y and pr.position.y + top_y < cbox.end.y:
		if left_col:
			hi = minf(hi, cbox.position.x - pr.position.x - m)
		else:
			lo = maxf(lo, cbox.end.x - pr.position.x + m)
	var room := maxf(40.0, hi - lo)
	if pr.size.x < 100.0:
		room = maxf(room, 2000.0)          # audit A11: the pane has no size yet; do not wrap into a 40 px column
	# U248 / SV-168 (10 Dec, Mr. E live): at 150% "Now watching: a townspers..." was ellipsised. Step the
	# font down (same idea as the kind chip below) until the whole line fits the room, floor px(12)
	# (was px(16) — launch-night tune: Mr. E saw "JestSayin96 the Skarkin Duelist. Rallies there. HER..."
	# clip on a long hero name + action, so the floor was too tall for the tightest cases). Only at
	# the lowered floor does the ellipsis cut.
	var lfont := lb.get_theme_font("font")
	var lfs := fs
	while lfs > UiTheme.px(12) and lfont.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x + float(UiTheme.px(26)) > room:
		lfs -= 1
	if lfs != fs:
		lb.add_theme_font_size_override("font_size", lfs)
		want = lfont.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x + float(UiTheme.px(26))
		label_h = lb.get_combined_minimum_size().y
	# SV-168 r2: lock width to room so autowrap kicks in; recompute height to accommodate 2 lines.
	# SV-176 e16: only force the min width when the text actually needs
	# to wrap (want > room). For short text like "Now watching: Bellmire"
	# the prior unconditional `custom_minimum_size.x = room` stretched
	# the chip to the full pane width, which Mr E saw as a "huge box".
	# When the text fits, let the chip size to its content.
	# audit A11: a wrapping Label asked its height before it had its width answers for a one-word column, and the
	# chip became a dark slab down the whole pane. Wrap only a line that does not fit, and size it from the font.
	if want > room:
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size.x = room
		lb.size = Vector2(room, 0.0)
		label_h = lfont.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, room - float(UiTheme.px(26)), lfs).y \
				+ float(UiTheme.px(8))
	else:
		lb.autowrap_mode = TextServer.AUTOWRAP_OFF
		lb.custom_minimum_size.x = 0
		label_h = lfont.get_height(lfs) + float(UiTheme.px(8))     # the min size is a frame stale here
	lb.size = Vector2(minf(want, room), label_h)
	# left column flush to the inner edge; right column flush so its right edge meets the outer
	var x := lo if left_col else maxf(lo, hi - lb.size.x)
	# L62: the kind title sits above the now-watching line, aligned on the same outer edge
	if kind_lb:
		# L74 / SV-168 (10 Dec): at 150% "CHANNEL POINTS . ambient" ran off the right edge of the screen.
		# Step the title font down until the whole chip fits the room beside the Chronicle box; floor
		# px(12) matches the "Now watching" line floor so both chips scale consistently on tight panes.
		var kfont := kind_lb.get_theme_font("font")
		var kfs := UiTheme.px(UiTheme.T_PANE_LABEL)
		var kpad := float(UiTheme.px(28) + maxi(2, UiTheme.px(2)) * 2)
		while kfs > UiTheme.px(12) and kfont.get_string_size(kind_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs).x + kpad > room:
			kfs -= 1
		kind_lb.add_theme_font_size_override("font_size", kfs)
		kind_w = kind_lb.get_combined_minimum_size().x
		kind_h = kind_lb.get_combined_minimum_size().y
		kind_lb.size = Vector2(minf(kind_w, room), kind_h)
		var kx := lo if left_col else maxf(lo, hi - kind_lb.size.x)
		if bottom_row:
			# SV-176 e16: bottom row - KIND at the pane's bottom edge,
			# "Now watching" directly above it. Both labels still hug
			# the OUTER side (left on subs, right on points).
			var kind_y := pr.size.y - m - kind_h
			var label_y := kind_y - gap - label_h
			kind_lb.position = Vector2(roundf(kx), roundf(kind_y))
			lb.position = Vector2(roundf(x), roundf(label_y))
		else:
			kind_lb.position = Vector2(roundf(kx), roundf(top_y))
			top_y += kind_h + gap
			lb.position = Vector2(roundf(x), roundf(top_y))
	else:
		lb.position = Vector2(roundf(x), roundf(top_y))

## L57: a readable name for whatever a pane follows - a viewer's hero (in town or below) by
## name, else a gentle descriptor. "" when there is nothing nameable.
func _subject_name(n) -> String:
	if n == null or not (n is Node3D) or not is_instance_valid(n):
		return ""
	var hs = town.get("heroes")
	if hs is Dictionary:
		for uid in (hs as Dictionary):
			if hs[uid] == n:
				return _hero_label(_hero(String(uid)), String(uid))
	for c in town.get_children():
		if c is Delve:
			for m: Dictionary in (c as Delve).party:
				if m.get("body") == n:
					var hh: Dictionary = m.get("h", {})
					return _hero_label(hh, String(hh.get("id", "")))
	if n is Townsfolk:
		# FX-13 FX10-C: name the person ("Caravan master"), fall back to the role, then the generic line
		var tf: Townsfolk = n
		if String(tf.person_name) != "":
			return HeroBody.clamp_name(String(tf.person_name))
		if String(tf.role) != "":
			return "the " + String(tf.role)
		return "a townsperson"
	var am = town.get("animals")
	if am is Array and (am as Array).has(n):
		return "the livestock"
	var ang = town.get("anglers")
	if ang is Array:
		for a in (ang as Array):
			if is_instance_valid(a) and a.get_parent() == n:
				return "an angler at the water"
	return ""

func _hero_label(h: Dictionary, uid: String) -> String:
	if h.is_empty():
		return ""
	var nm := HeroBody.display_name(String(h.get("name", uid)))
	var sp := String(h.get("species", "")).capitalize()
	var cl := String(h.get("class", "")).capitalize()
	var who := nm
	# Mr. E ruling Dec 14 05:32 CT: "Now watching" shows just the name/handle, no "the <species> <class>".
	# var _sp := sp  # retained for future use by other code paths
	# var _cl := cl
	# U304: System 30 - the hero's prestige tier rides the card ("Veteran"); newcomers (no prestige yet) stay bare.
	var pv := int(h.get("prestige", 0))
	if pv > 0:
		var tier := String((load("res://scripts/season.gd") as GDScript).call("prestige_tier", pv))
		if tier != "" and tier != "newcomer":
			who += " \u00b7 " + tier.capitalize()
	return who

## L57: the subject the DIRECTOR pane is framing - the auto-director's current pick, else
## the eye's selection, else none (the eye is touring the town).
## SV-204-9: during a bits_summon raid the DIRECTOR pane was framing townspeople
## while 25 raiders fought in the square. Prefer raid subjects first when
## _raid_override is on: Jestiny > first live defender hero > first raider.
func _director_subject() -> Node:
	if _raid_override:
		var jes = _raid_pinned.get("bits")
		if jes != null and is_instance_valid(jes) and (jes as Node3D).is_inside_tree():
			return jes
		var subs_pin = _raid_pinned.get("subs")
		if subs_pin != null and is_instance_valid(subs_pin) and (subs_pin as Node3D).is_inside_tree():
			return subs_pin
		var pts_pin = _raid_pinned.get("points")
		if pts_pin != null and is_instance_valid(pts_pin) and (pts_pin as Node3D).is_inside_tree():
			return pts_pin
	var eye := _eye()
	if eye == null:
		return null
	var d = eye.get("director")
	if d != null and is_instance_valid(d):
		var cur = d.get("_cur")
		if cur is Dictionary and (cur as Dictionary).has("node"):
			var n = (cur as Dictionary)["node"]
			if n != null and is_instance_valid(n) and n is Node3D and (n as Node3D).is_inside_tree():
				return n as Node3D
	var sel = eye.get("selected")
	if sel != null and is_instance_valid(sel) and sel is Node3D and (sel as Node3D).is_inside_tree():
		return sel as Node3D
	return null

func _target(k: String) -> Node3D:
	if k in LANES:
		var cur: Dictionary = lanes[k]["cur"]
		if not cur.is_empty():
			return body_of(String(cur["uid"]))
		# L32a: the lane is idle - its camera follows the ambient subject
		var an = (_amb.get(k, {}) as Dictionary).get("node")
		if an != null and is_instance_valid(an) and (an as Node3D).is_inside_tree():
			# Mr E: a hero who walks into the dungeon left the pane parked on the town body at the
			# mouth until the timer ran out. Follow the hero's CURRENT body (below ground in a delve).
			if an is HeroBody and String((an as HeroBody).user_id) != "":
				var cur_b := body_of(String((an as HeroBody).user_id))
				if cur_b != null and cur_b != an and cur_b.is_inside_tree():
					(_amb[k] as Dictionary)["node"] = cur_b
					return cur_b
			return an
	return null

## the body a PAID moment holds in this lane (null while the lane is ambient) -
## the director's L24 "never the same hero twice" rule reads this, so ambient
## shots never starve the director of subjects
func paid_target(k: String) -> Node3D:
	if k in LANES and not (lanes[k]["cur"] as Dictionary).is_empty():
		return body_of(String(lanes[k]["cur"]["uid"]))
	return null

## put a pane's camera straight onto its hero (no swoop in from the last one)
func _snap(k: String) -> void:
	var t := _target(k)
	var cam: Camera3D = _panes[k]["cam"]
	if t:
		var at := RtsCamera.seen(t) + Vector3(0, 1.0, 0)
		_panes[k]["aim"] = at
		var to := _clear(_panes[k], at, at + _offset_lane(k, t), 999.0)
		if k in LANES:
			_panes[k]["see_of"] = null
			to = _good_spot(k, t, at, to, 0.0)
			if to == Vector3.INF:
				return
		cam.global_position = to
		cam.look_at(at, Vector3.UP)
	else:
		# L32a: no subject at all (the first frames of an empty town): the market wide,
		# never a blank pane
		var mp: Vector3 = town.get("_market_pos") if town and town.get("_market_pos") != null else Vector3.ZERO
		cam.global_position = mp + Vector3(0, 70, 85)
		cam.look_at(mp, Vector3.UP)

## round five: why this camera position would not show the subject; "" = it does
func _view_bad(p: Dictionary, t: Node3D, at: Vector3, pos: Vector3) -> String:
	if not t.is_visible_in_tree():
		return "subject hidden"
	var dv := _delve_of(t)
	if dv != null:
		if dv.dun == null or not is_instance_valid(dv.dun) or not (dv.dun.info as Dictionary).has("cells"):
			return "floor building"
		var cells: Dictionary = dv.dun.info["cells"]
		for i in range(1, 11):                     # the sight line, wherever it is lower than the walls
			var q := at.lerp(pos, i / 10.0)
			if q.y - dv.dun.global_position.y < 4.0 and not cells.has(dv._cell_of(q)):
				return "dungeon wall"
		return ""
	var w := town.get_world_3d()
	if w != null and w.direct_space_state != null:
		var ray := PhysicsRayQueryParameters3D.create(at, pos)
		ray.collide_with_areas = false
		var hit := w.direct_space_state.intersect_ray(ray)
		var n: Node = hit.get("collider") as Node if not hit.is_empty() else null
		while n != null and n != t:
			n = n.get_parent()
		if not hit.is_empty() and n == null:
			return "blocked"
	var eye := _eye()
	if eye != null:
		var sz: Vector2 = (p["box"] as Control).size
		eye._clear_near(at, (pos - at).length())
		if not eye.frame_clear(at, pos, (p["cam"] as Camera3D).fov, sz.x / maxf(1.0, sz.y)):
			return "wall or roof"
	return ""

func _delve_of(t: Node) -> Delve:
	var n := t.get_parent()
	while n != null:
		if n is Delve:
			return n as Delve
		n = n.get_parent()
	return null

## [turn about the subject in degrees, distance factor, height factor], tried in this order
const ANGLES := [[0, 1.0, 1.0], [45, 1.0, 1.0], [-45, 1.0, 1.0], [90, 1.0, 1.0], [-90, 1.0, 1.0], [180, 1.0, 1.0],
	[0, 0.55, 0.9], [120, 0.55, 0.9], [-120, 0.55, 0.9], [0, 0.25, 0.9]]
const HOLD_MAX := 3.0
var bad_cuts := {}               # reason -> count (logged as [CUT])
var cuts := 0

## where the camera goes: the wanted spot, or the first other angle that sees the subject. Vector3.INF =
## nothing does yet: the pane keeps its last good picture, for HOLD_MAX seconds at most
func _good_spot(l: String, t: Node3D, at: Vector3, want: Vector3, real: float) -> Vector3:
	var p: Dictionary = _panes[l]
	p["see_t"] = float(p.get("see_t", 0.0)) - real
	var fresh: bool = p.get("see_of") != t
	var turn: Array = p.get("turn", ANGLES[0])
	var spot := at + (want - at).rotated(Vector3.UP, deg_to_rad(float(turn[0]))) * Vector3(turn[1], turn[2], turn[1])
	if not fresh and float(p["see_t"]) > 0.0:
		if bool(p.get("hold", false)):
			return Vector3.INF
		return _overview(t, at) if bool(p.get("lost", false)) else spot
	p["see_t"] = 0.2
	p["see_of"] = t
	# an angle that still sees the subject is kept (6 s at least before going back to the usual one); one
	# that has just lost it gets one more look, so a passing post does not swing the camera about
	p["age"] = float(p.get("age", 0.0)) + 0.2
	if _view_bad(p, t, at, spot) == "" and (fresh or turn == ANGLES[0] or float(p["age"]) < 6.0):
		p["hold"] = false
		p["lost"] = false
		p["misses"] = 0
		return spot
	p["misses"] = int(p.get("misses", 0)) + 1
	if not fresh and int(p["misses"]) < 3 and not bool(p.get("lost", false)):
		return spot
	for a in ANGLES:                  # the usual angle first
		var s: Vector3 = at + (want - at).rotated(Vector3.UP, deg_to_rad(float(a[0]))) * Vector3(a[1], a[2], a[1])
		if _view_bad(p, t, at, s) == "":
			if a != turn or bool(p.get("hold", false)) or bool(p.get("lost", false)):
				p["cut"] = true
				cuts += 1
				p["age"] = 0.0
			p["turn"] = a
			p["hold"] = false
			p["lost"] = false
			p["held"] = 0.0
			p["misses"] = 0
			return s
	p["held"] = float(p.get("held", 0.0)) + 0.2
	if not bool(p.get("hold", false)) and not bool(p.get("lost", false)):
		var reason := _view_bad(p, t, at, want)
		bad_cuts[reason] = int(bad_cuts.get(reason, 0)) + 1
		print("[CUT] bad pane=%s reason=%s subject=%s at=%s" % [l, reason, t.name, at.snappedf(0.1)])
	p["hold"] = float(p["held"]) < HOLD_MAX
	if bool(p["hold"]):
		return Vector3.INF
	if not bool(p.get("lost", false)):
		p["cut"] = true
	p["lost"] = true                 # held long enough: the building from outside, or close overhead below
	return _overview(t, at)

func _overview(t: Node3D, at: Vector3) -> Vector3:
	return at + (Vector3(0, 6.0, 2.0) if _delve_of(t) != null else Vector3(0, 22.0, 18.0))

## L20: the pane's camera position after the eye's clearance rule (searched every 0.25 s per pane)
func _clear(p: Dictionary, at: Vector3, want: Vector3, real: float) -> Vector3:
	var eye := _eye()
	if eye == null:
		return want
	p["lift_t"] = float(p.get("lift_t", 0.0)) - real
	if float(p["lift_t"]) <= 0.0:
		p["lift_t"] = 0.25
		var sz: Vector2 = (p["box"] as Control).size
		if not p.has("mem") or real > 100.0:
			p["mem"] = {}
		p["lift"] = eye.steady_shot(p["mem"], at, want, (p["cam"] as Camera3D).fov, sz.x / maxf(1.0, sz.y), 0.25)
		# L22: a lane spread round a group keeps its side - clearance may tilt it, never swing it
		# round into a neighbour's quarter (a 70 deg swing had put two lanes 24 deg apart)
		if bool(p.get("crowd", false)):
			p["lift"] = Vector2((p["lift"] as Vector2).x, 0.0)
	# eased like the eye's (tilt and swing glide, never snap; a cut - real 999 - goes straight there)
	p["mv"] = (p.get("mv", Vector2.ZERO) as Vector2).lerp(p.get("lift", Vector2.ZERO), clampf(real * 3.0, 0.0, 1.0))
	return RtsCamera.shifted(at, want, p["mv"])

## L34: the eye's shot rebuilt from its OWN numbers (same convention as RtsCamera's placement),
## for the tick where neither the main viewport's camera nor the eye's Camera3D can be read.
## The director pane then still moves with the eye instead of holding a dead frame.
func _eye_xform(eye: RtsCamera) -> Transform3D:
	var off := Vector3(sin(eye.yaw) * cos(eye.pitch), -sin(eye.pitch), cos(eye.yaw) * cos(eye.pitch)) * eye.dist
	var t := Transform3D(Basis(), eye.focus + off)
	return t.looking_at(eye.focus + Vector3(0, 1.0, 0), Vector3.UP)

var _eye_n: RtsCamera
func _eye() -> RtsCamera:
	if not is_instance_valid(_eye_n):
		_eye_n = null
		for c in town.get_children():
			if c is RtsCamera:
				_eye_n = c
				break
	return _eye_n

## a little higher and closer below ground, where walls crowd the view.
## L38 (supervisor review of 13 recordings): above ground the eye sat too CLOSE and too
## LOW - hence backs of heads, clipped bodies and a frame full of roof or paving. Pulled
## back and raised, so a subject reads whole with some ground around it. Below stays
## tighter (walls crowd the view down there) but is lifted a little too.
func _offset_for(t: Node3D) -> Vector3:
	var deep := t.global_position.y < -20.0 or _in_delve(t)
	return Vector3(0, 9.5, 8.5) if deep else Vector3(0, 10.0, 11.5)

## ---- L22: two spotlit heroes standing together made two panes of one picture (every lane
## sat at the same offset behind its hero). When another pane's subject - another lane's hero,
## or the director's - is within CLOSE_M of a lane's hero, that lane takes its own side of the
## group and its own zoom - the four views a quarter-turn apart: bits 90 deg round from the director's
## side and close in, subs -90 deg at the usual distance, points straight opposite, further out. Measured from
## the director's camera, so no lane looks the director's way. Apart again (past APART_M,
## the gap stops it flickering): the usual view behind the hero. Each change is a cut.
const CLOSE_M := 6.0
const APART_M := 9.0
const SPREAD := {"bits": [90.0, 0.85], "subs": [-90.0, 1.05], "points": [180.0, 1.32]}

func _offset_lane(l: String, t: Node3D) -> Vector3:
	var o := _offset_for(t)
	if not l in LANES:
		return o
	var p: Dictionary = _panes[l]
	var was := bool(p.get("crowd", false))
	var near := 1.0e9
	var tp := t.global_position
	for k in LANES:
		if k == l or not (_panes[k]["box"] as Control).visible:
			continue
		var b := _target(k)
		if b:
			near = minf(near, tp.distance_to(b.global_position))
	var eye := _eye()
	if eye and (_panes["director"]["box"] as Control).visible:
		near = minf(near, tp.distance_to(eye.focus))
	var crowd := near < (APART_M if was else CLOSE_M)
	if crowd != was:
		p["crowd"] = crowd
		p["cut"] = true
	if not crowd:
		return o
	# 18 Dec: the side is chosen once, when the group forms - it used to follow the director's camera, so every
	# cut or drift up there swung this pane round
	if not was or not p.has("base"):
		var main := get_viewport().get_camera_3d() if get_viewport() else null
		var b0 := 0.0
		if main:
			var d := main.global_position - tp
			if Vector2(d.x, d.z).length() > 0.5:
				b0 = atan2(d.x, d.z)
		p["base"] = b0
	var base := float(p["base"])
	var yaw := base + deg_to_rad(float(SPREAD[l][0]))
	var k := float(SPREAD[l][1])
	var h := Vector2(o.x, o.z).length() * k
	return Vector3(sin(yaw) * h, o.y * k, cos(yaw) * h)

func _in_delve(t: Node3D) -> bool:
	var p := t.get_parent()
	while p:
		if p is Delve:
			return true
		p = p.get_parent()
	return false

var _wide_t := 0.0

func _follow(real: float) -> void:
	# L57: refresh a pane's now-watching label when its subject changes (ambient rotation,
	# a director cut). Guarded by _pane_subj so a steady shot costs nothing.
	for k in _rects.keys():
		var subj_now: Node = _director_subject() if k == "director" else _target(String(k))
		if _pane_subj.get(k) != subj_now:
			_pane_subj[k] = subj_now
			_now_watching(String(k))
	var w: Dictionary = _panes["wide"]
	if (w["box"] as Control).visible:
		_wide_t += real
		if _wide_t >= 0.25:
			_wide_t = 0.0
			(w["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	var main := get_viewport().get_camera_3d() if get_viewport() else null
	var d: Dictionary = _panes["director"]
	if (d["box"] as Control).visible:
		# L34: this used to be `if main and ...`. When get_camera_3d() returned null - which
		# happens for a frame or more when the followed subject dies, rerolls or the eye is
		# re-parented, and whenever L32a keeps disable_3d on - the block was skipped and this
		# pane silently kept its LAST transform. That is the frozen top-left pane. Now there is
		# always a source: the main camera, else the eye's own Camera3D, else the eye's numbers,
		# else a market wide. Never a stale frame. (A freed camera is non-null, so validity is
		# checked as well as null - that case came from the laptop's own L34 and is kept.)
		var dc: Camera3D = d["cam"]
		var src: Camera3D = main
		var eye := _eye()
		if (src == null or not is_instance_valid(src)) and eye != null and is_instance_valid(eye.cam):
			src = eye.cam
		if src != null and is_instance_valid(src):
			dc.global_transform = src.global_transform
			dc.fov = src.fov
			dc.far = src.far
		elif eye != null:
			dc.global_transform = _eye_xform(eye)
		else:
			var mpos = town.get("_market_pos") if town else null
			var mat: Vector3 = mpos if mpos != null else Vector3.ZERO
			dc.global_position = mat + Vector3(0, 70, 85)
			dc.look_at(mat, Vector3.UP)
	for l in LANES:
		var p: Dictionary = _panes[l]
		_lane_tag(l, real)
		if not (p["box"] as Control).visible:
			continue
		var cur: Dictionary = lanes[l]["cur"]
		var t := _target(l)
		if t:
			var cam: Camera3D = p["cam"]
			var at := RtsCamera.seen(t) + Vector3(0, 1.0, 0)
			# 18 Dec: the aim is eased like the position - aiming at the body while the camera lagged behind it shook the picture
			var aim: Vector3 = p.get("aim", at)
			aim = at if aim.distance_to(at) > 8.0 or bool(p.get("cut", false)) else aim.lerp(at, clampf(real * 4.0, 0.0, 1.0))
			p["aim"] = aim
			at = aim
			# L20: the eye's clearance rule, not a copy - tilt up over a roof in the pane's lower frame
			var want := _good_spot(l, t, at, _clear(p, at, at + _offset_lane(l, t), real), real)
			if want == Vector3.INF:
				continue                  # hold the last good picture
			if cam.global_position.distance_to(want) > 40.0 or bool(p.get("cut", false)):
				p["cut"] = false          # L22: a new side of the group is a cut, not a swoop through the heroes
				cam.global_position = want          # the hero went below (or came up): cut, don't fly
			else:
				cam.global_position = cam.global_position.lerp(want, clampf(real * 4.0, 0.0, 1.0))
			cam.look_at(at, Vector3.UP)
		var box: Control = p["box"]
		var bar: ColorRect = p["bar"]
		var f := clampf(float(cur.get("left", 0.0)) / maxf(0.01, float(cur.get("seconds", 1.0))), 0.0, 1.0)
		var bh := float(UiTheme.px(8))
		bar.position = Vector2(0, box.size.y - bh)
		bar.size = Vector2(box.size.x * f, bh)
