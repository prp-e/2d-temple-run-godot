extends Node2D

enum Mode { TITLE, RUN, PAUSED, OVER, OPTIONS }
enum Kind { LOG, FIRE, ROPE, COIN }

class Encounter:
	var kind: int
	var x: float
	var y: float
	var resolved := false

	func _init(type: int, left: float, top: float) -> void:
		kind = type
		x = left
		y = top

const W := 480
const H := 270
const FLOOR := 221.0
const PLAYER := 133.0
const ART_SCALE := 4.0
const TUTORIAL_LENGTH := 60.0
const TUTORIAL_WAVES := [
	[4.0, Kind.LOG], [10.0, Kind.LOG], [17.0, Kind.FIRE], [23.0, Kind.FIRE],
	[30.0, Kind.ROPE], [37.0, Kind.ROPE], [45.0, Kind.LOG], [50.0, Kind.FIRE],
	[55.0, Kind.ROPE],
]
const DAY_LENGTH := 240.0
const JUMP_SPEED := 310.0
const START_SPEED := 108.0
const MAX_SPEED := 254.0
const REDUCED_MAX_SPEED := 218.0
const DEMON_WIDTH := 98.0
const TITLE_ACTIONS := ["Start Run", "Options", "Quit Game"]
const PAUSE_ACTIONS := ["Resume", "Back To Main Menu", "Quit Game", "Motion"]
const CAUGHT_ACTIONS := ["Run Again", "Back To Main Menu", "Quit Game"]
const SAVE_PATH := "user://emberbound.cfg"
const DAWN_BLEND := 12.0
const BACKDROP_OFFSETS := [64.0, 142.0, 100.0, 64.0, 100.0, 125.0, 109.0]
const FORESTS := [
	preload("res://assets/ember/forest.png"),
	preload("res://assets/ember/day_2.png"),
	preload("res://assets/ember/day_3.png"),
	preload("res://assets/ember/day_4.png"),
	preload("res://assets/ember/day_5.png"),
	preload("res://assets/ember/day_6.png"),
	preload("res://assets/ember/day_7.png"),
]
const TITLE_ART := preload("res://assets/ember/ember_watch.png")
const GROUND := preload("res://assets/ember/path.png")
const FERNS := preload("res://assets/ember/ferns.png")
const LOG := preload("res://assets/ember/trunk.png")
const FIRE := preload("res://assets/ember/fire.png")
const ROPE := preload("res://assets/ember/rope.png")
const COIN := preload("res://assets/ember/coin.png")
const RUNNER := preload("res://assets/ember/explorer.png")
const SPIRIT := preload("res://assets/ember/demon.png")
const RunAudio := preload("res://tools/run_audio.gd")
const CREAM := Color("#f9e3b8")
const GOLD := Color("#ffc76f")
const FADED := Color("#b4bda0")
const PANEL := Color("#122321")
const RED := Color("#f4876c")
const MENU_CREAM := Color("#fff1d2")
const MENU_EMBER := Color("#ef9050")

var mode := Mode.TITLE
var rng := RandomNumberGenerator.new()
var encounters: Array[Encounter] = []
var jump_buffer := 0.0
var slide_held := false
var was_sliding := false
var foot := FLOOR
var velocity := 0.0
var elapsed := 0.0
var animation := 0.0
var stride_phase := 0.0
var distance := 0.0
var spacing := 0.0
var health := 3
var coins := 0
var record := 0
var hit_time := 0.0
var pickup_time := 0.0
var last_kind := -1
var repeat_count := 0
var tutorial_wave := 0
var previous_distance := 0.0
var previous_foot := FLOOR
var demon_x := 7.0
var pause_selection := 0
var front_selection := 0
var menu_font := SystemFont.new()
var reduced_motion := true
var audio := RunAudio.new()

func _ready() -> void:
	menu_font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	menu_font.font_weight = 400
	add_child(audio)
	rng.randomize()
	var save := ConfigFile.new()
	if save.load(SAVE_PATH) == OK:
		record = maxi(0, int(save.get_value("run", "record", 0)))
		reduced_motion = bool(save.get_value("accessibility", "reduced_motion", true))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		slide_held = false
		if mode == Mode.RUN:
			pause_run()

func _input(event: InputEvent) -> void:
	if front_menu_visible() and event is InputEventMouse:
		handle_front_mouse(event)
	if menu_visible():
		if event is InputEventMouseMotion:
			var hovered := pause_option_at(get_local_mouse_position())
			if hovered >= 0:
				pause_selection = hovered
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var clicked := pause_option_at(get_local_mouse_position())
			if clicked >= 0:
				activate_pause_option(clicked)
	if event is not InputEventKey or event.echo:
		return
	if event.physical_keycode == KEY_DOWN:
		slide_held = event.pressed and mode == Mode.RUN
	if not event.pressed:
		return
	if event.physical_keycode == KEY_F11:
		toggle_fullscreen()
		return
	if event.physical_keycode == KEY_M:
		toggle_motion()
		return
	if front_menu_visible():
		handle_front_key(event.physical_keycode)
		return
	if menu_visible():
		handle_pause_key(event.physical_keycode)
		return
	match event.physical_keycode:
		KEY_SPACE:
			if mode == Mode.RUN:
				jump_buffer = 0.13
		KEY_ESCAPE, KEY_P:
			if mode == Mode.RUN:
				pause_run()

func front_menu_visible() -> bool:
	return mode == Mode.TITLE or mode == Mode.OPTIONS

func front_actions() -> Array:
	if mode == Mode.TITLE:
		return TITLE_ACTIONS
	var motion := "Reduced" if reduced_motion else "Full"
	var display := "Windowed" if get_window().mode == Window.MODE_WINDOWED else "Full Screen"
	return ["Motion: " + motion, "Display: " + display, "Back"]

func front_option_bounds(index: int) -> Rect2:
	return Rect2(26.0, 120.0 + index * 27.0, 140.0, 25.0)

func handle_front_mouse(event: InputEventMouse) -> void:
	var point := get_global_transform_with_canvas().affine_inverse() * event.position
	for index in range(front_actions().size()):
		if not front_option_bounds(index).has_point(point):
			continue
		if event is InputEventMouseMotion:
			front_selection = index
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			front_selection = index
			activate_front_option(index)
		return

func handle_front_key(key: int) -> void:
	match key:
		KEY_UP:
			front_selection = posmod(front_selection - 1, front_actions().size())
		KEY_DOWN:
			front_selection = posmod(front_selection + 1, front_actions().size())
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			activate_front_option(front_selection)
		KEY_ESCAPE:
			if mode == Mode.OPTIONS:
				return_to_title(1)

func activate_front_option(index: int) -> void:
	if mode == Mode.OPTIONS:
		match index:
			0:
				toggle_motion()
			1:
				toggle_fullscreen()
			2:
				return_to_title(1)
		return
	match index:
		0:
			start_run()
		1:
			mode = Mode.OPTIONS
			front_selection = 0
		2:
			get_tree().quit()

func return_to_title(selection := 0) -> void:
	mode = Mode.TITLE
	front_selection = selection

func pause_run() -> void:
	mode = Mode.PAUSED
	pause_selection = 0
	slide_held = false
	previous_distance = distance
	previous_foot = foot

func menu_visible() -> bool:
	return mode == Mode.PAUSED or mode == Mode.OVER

func menu_actions() -> Array:
	return PAUSE_ACTIONS if mode == Mode.PAUSED else CAUGHT_ACTIONS

func toggle_motion() -> void:
	reduced_motion = not reduced_motion
	write_save()

func handle_pause_key(key: int) -> void:
	match key:
		KEY_UP:
			pause_selection = posmod(pause_selection - 1, menu_actions().size())
		KEY_DOWN:
			pause_selection = posmod(pause_selection + 1, menu_actions().size())
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			activate_pause_option(pause_selection)
		KEY_ESCAPE, KEY_P:
			if mode == Mode.PAUSED:
				activate_pause_option(0)

func pause_option_bounds(index: int) -> Rect2:
	return Rect2(130, 111.0 + index * 29.0, 220, 24)

func pause_option_at(point: Vector2) -> int:
	for index in range(menu_actions().size()):
		if pause_option_bounds(index).has_point(point):
			return index
	return -1

func activate_pause_option(index: int) -> void:
	match index:
		0:
			if mode == Mode.OVER:
				start_run()
			else:
				mode = Mode.RUN
		1:
			save_record()
			reset_run()
			return_to_title()
		2:
			save_record()
			get_tree().quit()
		3:
			toggle_motion()

func toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode == Window.MODE_WINDOWED:
		window.mode = Window.MODE_FULLSCREEN
		return
	var work_area := DisplayServer.screen_get_usable_rect(window.current_screen)
	window.mode = Window.MODE_WINDOWED
	var width := floori(minf(work_area.size.x * 0.9, work_area.size.y * 0.9 * W / H))
	window.size = Vector2i(width, floori(float(width) * H / W))
	window.position = work_area.position + (work_area.size - window.size) / 2

func start_run() -> void:
	reset_run()
	mode = Mode.RUN

func reset_run() -> void:
	encounters.clear()
	foot = FLOOR
	previous_foot = FLOOR
	velocity = 0.0
	jump_buffer = 0.0
	elapsed = 0.0
	animation = 0.0
	stride_phase = 0.0
	distance = 0.0
	previous_distance = 0.0
	demon_x = 7.0
	slide_held = false
	was_sliding = false
	spacing = 0.0
	health = 3
	coins = 0
	hit_time = 0.0
	pickup_time = 0.0
	last_kind = -1
	repeat_count = 0
	tutorial_wave = 0
	queue_redraw()

func _physics_process(delta: float) -> void:
	if mode == Mode.RUN:
		step_run(delta)

func _process(delta: float) -> void:
	if mode == Mode.RUN:
		animation += delta
		var pace := (run_speed() - START_SPEED) / (speed_cap() - START_SPEED)
		var previous_stride := stride_phase
		stride_phase = fposmod(stride_phase + delta * lerpf(9.1, 11.6, pace), 4.0)
		if mode == Mode.RUN and foot >= FLOOR and not sliding() and hit_time == 0.0:
			if floori(previous_stride / 2.0) != floori(stride_phase / 2.0):
				audio.play_step()
	if mode == Mode.RUN:
		demon_x = lerpf(demon_x, demon_target(), 1.0 - exp(-delta * 1.5))
	audio.update_fire(fire_proximity() if mode == Mode.RUN else 0.0, delta)
	audio.update_music(mode == Mode.RUN, menu_visible(), delta)
	queue_redraw()

func fire_proximity() -> float:
	var closest := 125.0
	for item in encounters:
		if item.kind == Kind.FIRE:
			closest = minf(closest, absf(item.x + 18.0 - distance - PLAYER))
	return 1.0 - closest / 125.0

func step_run(delta: float) -> void:
	previous_distance = distance
	previous_foot = foot
	elapsed += delta
	var speed := run_speed()
	var travel := speed * delta
	distance += travel
	hit_time = maxf(0.0, hit_time - delta)
	pickup_time = maxf(0.0, pickup_time - delta)
	if jump_buffer > 0.0 and foot >= FLOOR:
		velocity = -JUMP_SPEED
		audio.play_cue(RunAudio.Cue.JUMP)
		jump_buffer = 0.0
	jump_buffer = maxf(0.0, jump_buffer - delta)
	if velocity < 0.0 or foot < FLOOR:
		velocity += 890.0 * delta
		foot = minf(FLOOR, foot + velocity * delta)
		if foot >= FLOOR:
			velocity = 0.0
			audio.play_cue(RunAudio.Cue.LAND)
	var is_sliding := sliding()
	if is_sliding and not was_sliding:
		audio.play_cue(RunAudio.Cue.SLIDE)
	was_sliding = is_sliding
	if elapsed < TUTORIAL_LENGTH:
		spawn_tutorial()
	else:
		spacing -= travel
		if spacing <= 0.0:
			spawn_pattern(speed)
	var body := player_bounds()
	for item in encounters:
		if item.resolved or not body.intersects(encounter_bounds(item)):
			continue
		item.resolved = true
		if item.kind == Kind.COIN:
			coins += 1
			audio.play_cue(RunAudio.Cue.COIN)
			pickup_time = 0.24
		else:
			take_hit()
			if mode == Mode.OVER:
				break
	encounters = encounters.filter(func(item: Encounter) -> bool: return item.x > distance - 70.0)

func run_speed() -> float:
	var chase_time := maxf(0.0, elapsed - TUTORIAL_LENGTH)
	var practice_speed := START_SPEED + minf(elapsed, TUTORIAL_LENGTH) * 0.34
	return lerpf(practice_speed, speed_cap(), 1.0 - exp(-chase_time / 105.0))

func speed_cap() -> float:
	return REDUCED_MAX_SPEED if reduced_motion else MAX_SPEED

func demon_target() -> float:
	var practice_speed := START_SPEED + TUTORIAL_LENGTH * 0.34
	var lead := clampf((run_speed() - practice_speed) / (speed_cap() - practice_speed), 0.0, 1.0)
	return lerpf(7.0, -245.0, lead) + (3 - health) * 18.0

func spawn_tutorial() -> void:
	while tutorial_wave < TUTORIAL_WAVES.size() and elapsed >= TUTORIAL_WAVES[tutorial_wave][0]:
		var kind: int = TUTORIAL_WAVES[tutorial_wave][1]
		add_pattern(kind, float(W + 20))
		tutorial_wave += 1

func spawn_pattern(speed: float) -> void:
	var kind := rng.randi_range(Kind.LOG, Kind.ROPE)
	if kind == last_kind and repeat_count >= 2:
		kind = (kind + rng.randi_range(1, 2)) % 3
	repeat_count = repeat_count + 1 if kind == last_kind else 1
	last_kind = kind
	var difficulty := clampf((elapsed - TUTORIAL_LENGTH) / 180.0, 0.0, 1.0)
	var rhythm := lerpf(1.98, 1.03, difficulty)
	add_pattern(kind, float(W + 48))
	spacing = speed * (rhythm + rng.randf_range(0.0, lerpf(0.42, 0.17, difficulty)))

func add_pattern(kind: int, offset: float) -> void:
	var left := distance + offset
	var top := FLOOR - 30.0
	match kind:
		Kind.FIRE:
			top = FLOOR - 36.0
		Kind.ROPE:
			top = FLOOR - 68.0
	encounters.append(Encounter.new(kind, left, top))
	for index in range(5):
		var coin_y := FLOOR - 14.0
		if kind != Kind.ROPE:
			coin_y -= sin(index * PI / 4.0) * 47.0
		encounters.append(Encounter.new(Kind.COIN, left - 36.0 + index * 24.0, coin_y))

func sliding() -> bool:
	return slide_held and foot >= FLOOR

func player_bounds() -> Rect2:
	var height := 11.0 if sliding() else 31.0
	return Rect2(PLAYER - 9.0, foot - height, 18.0, height - 2.0)

func encounter_bounds(item: Encounter) -> Rect2:
	var x := item.x - distance
	match item.kind:
		Kind.LOG:
			return Rect2(x + 7.0, FLOOR - 16.0, 32.0, 16.0)
		Kind.FIRE:
			return Rect2(x + 7.0, FLOOR - 25.0, 22.0, 25.0)
		Kind.ROPE:
			return Rect2(x + 5.0, item.y, 43.0, 57.0)
		_:
			return Rect2(x + 2.0, item.y + 2.0, 12.0, 12.0)

func take_hit() -> void:
	hit_time = 0.34
	audio.play_cue(RunAudio.Cue.HIT)
	if elapsed < TUTORIAL_LENGTH:
		return
	health -= 1
	if health > 0:
		return
	mode = Mode.OVER
	pause_selection = 0
	save_record()

func save_record() -> void:
	var result := meters()
	if result <= record:
		return
	record = result
	write_save()

func write_save() -> void:
	var save := ConfigFile.new()
	save.set_value("run", "record", record)
	save.set_value("accessibility", "reduced_motion", reduced_motion)
	save.save(SAVE_PATH)

func meters() -> int:
	return int(distance / 7.0)

func day_number() -> int:
	return floori(elapsed / DAY_LENGTH) + 1

func backdrop_index() -> int:
	return (day_number() - 1) % FORESTS.size()

func daylight() -> float:
	var cycle := fposmod(elapsed, DAY_LENGTH) / DAY_LENGTH
	return 0.5 + 0.5 * cos(TAU * cycle)

func _draw() -> void:
	if front_menu_visible():
		draw_title()
		return
	var blend := Engine.get_physics_interpolation_fraction() if mode == Mode.RUN else 1.0
	var visual_distance := lerpf(previous_distance, distance, blend)
	var visual_foot := lerpf(previous_foot, foot, blend)
	var lead := camera_lead(visual_distance)
	var camera := visual_distance - lead
	var sun := daylight()
	draw_world(camera, sun)
	draw_encounters(sun, camera)
	draw_actors(sun, visual_foot, lead)
	draw_foreground(scenery_scroll(camera), sun)
	draw_hud()
	if menu_visible():
		draw_pause_menu()

func camera_lead(travel: float) -> float:
	return 40.0 * (1.0 - exp(-travel / 260.0)) + 48.0 * (1.0 - exp(-travel / 2900.0))

func scenery_scroll(world_distance: float) -> float:
	return 0.0 if reduced_motion else world_distance

func draw_world(trail_scroll: float, sun: float) -> void:
	var scroll := scenery_scroll(trail_scroll)
	var jungle_tint := Color("#3a4d6c").lerp(Color("#bbcac1"), sun)
	var ground_tint := Color("#606e88").lerp(Color("#bfb8a6"), sun)
	draw_backdrop(scroll, jungle_tint)
	if reduced_motion:
		var soil := Color("#172027").lerp(Color("#34392a"), sun)
		var surface := Color("#384148").lerp(Color("#787255"), sun)
		draw_rect(Rect2(0, FLOOR - 2, W, H - FLOOR + 2), soil)
		draw_rect(Rect2(0, FLOOR - 2, W, 6), surface)
		ground_tint.a = 0.28
	else:
		draw_rect(Rect2(0, FLOOR, W, H - FLOOR), Color("#14201d"))
	wrap_layer(GROUND, trail_scroll, Rect2(0, FLOOR - 2, 119, H - FLOOR + 3), ground_tint)
	for index in range(0 if reduced_motion else 16):
		var x := fposmod(index * 159.0 - scroll * 0.26, W)
		var y := 80.0 + fposmod(index * 37.0 + animation * 3.0, 133.0)
		var glow := 0.31 + sin(animation * 3.2 + index) * 0.27
		draw_rect(Rect2(x, y, 0.65, 0.65), Color(0.98, 0.83, 0.48, glow))

func draw_backdrop(scroll: float, tint: Color) -> void:
	var index := backdrop_index()
	var parallax := scroll * 0.11
	var tile := Rect2(0, 0, 692, 236)
	var dawn := fposmod(elapsed, DAY_LENGTH)
	if day_number() > 1 and dawn < DAWN_BLEND:
		var previous := posmod(index - 1, FORESTS.size())
		wrap_layer(FORESTS[previous], parallax + BACKDROP_OFFSETS[previous], tile, tint)
		tint.a *= smoothstep(0.0, DAWN_BLEND, dawn)
	wrap_layer(FORESTS[index], parallax + BACKDROP_OFFSETS[index], tile, tint)

func draw_foreground(scroll: float, sun: float) -> void:
	var tint := Color("#323f5e").lerp(Color("#75816a"), sun)
	var offset := -fposmod(scroll * 0.64 + 47.0, 221.0)
	for index in range(4):
		var x := offset + index * 221.0
		draw_texture_rect(FERNS, Rect2(x, 237.0 + index % 2 * 6.0, 121, 44), false, tint)

func wrap_layer(texture: Texture2D, scroll: float, tile: Rect2, tint: Color) -> void:
	var step := floori(scroll / tile.size.x)
	var left := tile.position.x - fposmod(scroll, tile.size.x)
	for index in range(ceili(float(W) / tile.size.x) + 1):
		var x := left + index * tile.size.x
		var width := tile.size.x if (step + index) % 2 == 0 else -tile.size.x
		draw_texture_rect(texture, Rect2(x, tile.position.y, width, tile.size.y), false, tint)

func draw_encounters(sun: float, camera: float) -> void:
	var tint := Color("#858db7").lerp(Color.WHITE, sun)
	for item in encounters:
		var pos := Vector2(item.x - camera, item.y)
		match item.kind:
			Kind.LOG:
				draw_texture_rect(LOG, Rect2(pos, Vector2(44, 30)), false, tint)
			Kind.FIRE:
				draw_fire(pos)
			Kind.ROPE:
				var rope_top := Vector2(pos.x, FLOOR - 43)
				for strap in [8, 44]:
					var anchor := rope_top + Vector2(strap, 1)
					draw_line(anchor - Vector2(0, 60), anchor, Color("#9b815b") * tint, 1.4)
				draw_texture_rect(ROPE, Rect2(rope_top, Vector2(52, 32)), false, tint)
			Kind.COIN:
				if not item.resolved:
					var spin := 1.0 if reduced_motion else maxf(0.19, absf(cos(animation * 5.7 + pos.x * 0.02)))
					draw_coin(pos, spin)

func draw_coin(pos: Vector2, width: float = 1.0) -> void:
	draw_texture_rect(COIN, Rect2(pos.x + 8.0 * (1.0 - width), pos.y, 16.0 * width, 16), false)

func draw_fire(pos: Vector2) -> void:
	var heat := 0.0 if reduced_motion else sin(animation * 9.0 + pos.x * 0.035)
	var height := 35.0 + heat * 1.6
	draw_circle(pos + Vector2(18, 30), 20.0 + heat, Color(1.0, 0.42, 0.14, 0.08))
	draw_texture_rect(FIRE, Rect2(pos.x, FLOOR - height, 36, height), false)
	for index in range(0 if reduced_motion else 7):
		var life := fposmod(animation * 1.5 + index * 0.29, 1.0)
		var spark := Vector2(6.0 + index * 3.7 + sin(life * 4.0 + index) * 4.0, 27.0 - life * 33.0)
		draw_rect(Rect2(pos + spark, Vector2(0.7, 0.7)), Color(1, 0.61, 0.25, 1.0 - life))

func draw_actors(sun: float, visual_foot: float, lead: float) -> void:
	var tint := Color("#d0cbe8").lerp(Color("#fff8e9"), sun)
	var spirit_x := demon_x + lead
	if mode == Mode.OVER:
		spirit_x = PLAYER + lead - 91.0
	if spirit_x > -DEMON_WIDTH:
		var demon_frame := int(animation * 11.0) % 8
		actor_frame(SPIRIT, Vector2(spirit_x, FLOOR - 73.0), Vector2i(98, 74),
			demon_frame % 4, floori(demon_frame / 4.0), tint, Color("#090b10bc"), Color("#d28a6544"))
	var row := 0
	var column := int(stride_phase)
	if visual_foot < FLOOR - 0.05:
		row = 1
		column = clampi(int((velocity + JUMP_SPEED) / (JUMP_SPEED / 2.0)), 0, 3)
	if sliding():
		row = 2
		column = 2 + int(animation * 9.0) % 2
	if hit_time > 0.0 or mode == Mode.OVER:
		row = 3
		column = clampi(int((0.34 - hit_time) * 11.8), 0, 3)
	var x := PLAYER + lead
	var pos := Vector2(x - 27.0, visual_foot - 55.0)
	actor_frame(RUNNER, pos, Vector2i(54, 56), column, row, tint, Color("#090f12e6"), Color("#ffe4aaab"))
	if pickup_time > 0.0:
		print_left("+1", Vector2(x + 13.0, visual_foot - 44.0 - (0.24 - pickup_time) * 31.0), 10, GOLD)

func actor_frame(sheet: Texture2D, pos: Vector2, size: Vector2i, column: int, row: int, tint: Color, outline: Color, rim: Color) -> void:
	for offset in [Vector2(-0.75, 0), Vector2(0.75, 0), Vector2(0, -0.75), Vector2(0, 0.75)]:
		frame(sheet, pos + offset, size, column, row, outline)
	frame(sheet, pos + Vector2(-0.45, -0.65), size, column, row, rim)
	frame(sheet, pos, size, column, row, tint)

func frame(sheet: Texture2D, pos: Vector2, size: Vector2i, column: int, row := 0, tint := Color.WHITE) -> void:
	var cell := Vector2(size)
	draw_texture_rect_region(sheet, Rect2(pos, cell), Rect2(Vector2(column, row) * cell * ART_SCALE, cell * ART_SCALE), tint)

func draw_hud() -> void:
	draw_rect(Rect2(10, 9, 460, 33), Color("#122321ec"))
	draw_line(Vector2(10, 42), Vector2(470, 42), Color("#61745a"))
	print_left("DISTANCE", Vector2(20, 21), 8, FADED)
	print_left("%05d m" % meters(), Vector2(20, 35), 12, CREAM)
	draw_coin(Vector2(124, 17))
	print_left("%03d" % coins, Vector2(143, 30), 12, GOLD)
	print_left("DAY %02d" % (day_number()), Vector2(222, 22), 9, CREAM)
	draw_rect(Rect2(222, 28, 54, 4), Color("#354840"))
	draw_rect(Rect2(222, 28, 54.0 * daylight(), 4), GOLD)
	print_left("SPIRIT", Vector2(373, 28), 9, FADED)
	for index in range(3):
		var color := RED if index < health else Color("#3d5147")
		var x := 414.0 + index * 15.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 18), Vector2(x + 5, 24), Vector2(x, 31), Vector2(x - 5, 24)]), color)
	if elapsed < TUTORIAL_LENGTH:
		draw_tutorial()
	elif elapsed < TUTORIAL_LENGTH + 4.0:
		draw_rect(Rect2(115, 237, 250, 22), Color("#122321ed"))
		print_center("The chase is on  /  Three hits end the run", 252, 11, CREAM)

func draw_tutorial() -> void:
	var message := "Follow the gold to collect it."
	if elapsed >= 4.0:
		message = "SPACE   Jump over the fallen trunk"
	if elapsed >= 17.0:
		message = "SPACE   Jump over the fire"
	if elapsed >= 30.0:
		message = "HOLD DOWN   Slide beneath the rope"
	if elapsed >= 45.0:
		message = "SPACE   Jump the trunk and the fire ahead"
	if elapsed >= 55.0:
		message = "HOLD DOWN   Slide under the final rope"
	if hit_time > 0.0:
		message = "Keep practicing. Hits cost no health here."
	var remaining := ceili(TUTORIAL_LENGTH - elapsed)
	draw_rect(Rect2(76, 230, 328, 32), Color("#122321ee"))
	draw_rect(Rect2(76, 230, 328.0 * elapsed / TUTORIAL_LENGTH, 2), GOLD)
	print_center("TUTORIAL   %02ds" % remaining, 243, 8, GOLD)
	print_center(message, 256, 11, CREAM)

func draw_title() -> void:
	draw_texture_rect(TITLE_ART, Rect2(0, 0, W, H), false)
	var options := mode == Mode.OPTIONS
	if options:
		draw_rect(Rect2(19, 110, 150, 100), Color("#050d18d9"))
	var labels := front_actions()
	for index in range(labels.size()):
		var bounds := front_option_bounds(index)
		var baseline := bounds.position + Vector2(4, 17)
		var size := 13 if options else 16
		var label: String = labels[index]
		if index == front_selection:
			var width := menu_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size * int(ART_SCALE)).x / ART_SCALE
			var y := bounds.end.y - 3.0
			draw_rect(Rect2(bounds.position.x - 3.0, y, minf(width + 17.0, bounds.size.x), 1.0), MENU_EMBER)
		draw_set_transform(baseline, 0.0, Vector2.ONE / ART_SCALE)
		draw_string(menu_font, Vector2.ZERO, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size * int(ART_SCALE), MENU_CREAM)
		draw_set_transform(Vector2.ZERO)
	if options:
		print_left("Esc  Back", Vector2(30, 218), 8, FADED)

func draw_pause_menu() -> void:
	var paused := mode == Mode.PAUSED
	var actions := menu_actions()
	var footer_y := 119.0 + actions.size() * 29.0
	draw_rect(Rect2(0, 42, W, H - 42), Color("#0c1719b8"))
	draw_rect(Rect2(94, 60, 292, footer_y - 49.0), PANEL)
	draw_line(Vector2(94, 60), Vector2(386, 60), GOLD)
	print_center("Trail paused" if paused else "The spirit caught you", 89, 22, CREAM)
	print_center("%d m   /   %d gold   /   Best %d m" % [meters(), coins, maxi(record, meters())], 102, 9, FADED)
	for index in range(actions.size()):
		var bounds := pause_option_bounds(index)
		var selected := index == pause_selection
		var label: String = actions[index]
		if label == "Motion":
			label = "Motion: Reduced" if reduced_motion else "Motion: Full"
		draw_rect(bounds, GOLD if selected else Color("#2c413a"))
		print_center(label, bounds.position.y + 16, 11, PANEL if selected else CREAM)
	var help := "↑ ↓  Select     Enter  Confirm"
	if paused:
		help += "     Esc  Resume"
	print_center(help, footer_y, 9, FADED)

func print_left(value: String, pos: Vector2, size: int, color: Color) -> void:
	draw_set_transform(pos, 0.0, Vector2.ONE / ART_SCALE)
	draw_string(ThemeDB.fallback_font, Vector2.ZERO, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size * int(ART_SCALE), color)
	draw_set_transform(Vector2.ZERO)

func print_center(value: String, y: float, size: int, color: Color) -> void:
	var width := ThemeDB.fallback_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size * int(ART_SCALE)).x / ART_SCALE
	print_left(value, Vector2(roundf((W - width) / 2.0), y), size, color)
