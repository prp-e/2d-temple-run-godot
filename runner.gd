extends Node2D

enum Mode { TITLE, RUN, PAUSED, OVER }
enum Kind { LOG, FIRE, ROPE, COIN }

class Encounter:
	var kind: int
	var x: float
	var y: float
	var resolved := false

