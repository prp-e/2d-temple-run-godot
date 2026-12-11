extends Node

enum Cue { COIN, JUMP, LAND, HIT, STEP_LEFT, STEP_RIGHT, SLIDE }

const COIN := preload("res://assets/audio/coin.wav")
const GRAVEL := preload("res://assets/audio/gravel.ogg")
const LEAVES_LEFT := preload("res://assets/audio/leaves01.ogg")
const LEAVES_RIGHT := preload("res://assets/audio/leaves02.ogg")
const LAND := preload("res://assets/audio/landing.wav")
const FIRE := preload("res://assets/audio/fire.ogg")
const THEME := preload("res://assets/audio/moonlit_rainforest_chase.ogg")

var cues: Array[AudioStreamPlayer] = []
var fire: AudioStreamPlayer
var music: AudioStreamPlayer
var left_step := true

func _ready() -> void:
	cues.append(add_player(COIN, -21.0, 3))
	cues.append(add_player(GRAVEL, -24.0))
	cues.append(add_player(LAND, -25.0))
	cues.append(add_player(LAND, -19.0))
	cues[Cue.HIT].pitch_scale = 0.82
	cues.append(add_player(LEAVES_LEFT, -23.0))
	cues.append(add_player(LEAVES_RIGHT, -24.0))
	cues.append(add_player(GRAVEL, -21.0))
	cues[Cue.SLIDE].pitch_scale = 0.68
	var crackle := FIRE.duplicate() as AudioStreamOggVorbis
	crackle.loop = true
	fire = add_player(crackle, -60.0)
	var theme := THEME.duplicate() as AudioStreamOggVorbis
	theme.loop = true
	music = add_player(theme, -17.0)
	music.play()

func add_player(stream: AudioStream, volume: float, polyphony := 1) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	player.max_polyphony = polyphony
	add_child(player)
	return player

func play_cue(cue: Cue) -> void:
	if not cues.is_empty():
		cues[cue].play()

func play_step() -> void:
	play_cue(Cue.STEP_LEFT if left_step else Cue.STEP_RIGHT)
	left_step = not left_step

func update_fire(proximity: float, delta: float) -> void:
	if proximity > 0.0 and not fire.playing:
		fire.volume_linear = 0.0
		fire.play()
	fire.volume_linear = lerpf(fire.volume_linear, proximity * 0.15, 1.0 - exp(-delta * 9.0))
	if proximity <= 0.0 and fire.volume_linear < 0.001:
		fire.stop()

func update_music(in_run: bool, obscured: bool, delta: float) -> void:
	var target_db := -25.0 if obscured else (-21.0 if in_run else -17.0)
	music.volume_db = lerpf(music.volume_db, target_db, 1.0 - exp(-delta * 3.5))
