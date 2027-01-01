class_name StreetCries
extends Label3D
## What is called out in the street (docs/specs/people.md, Company), in whatever the
## street speaks: whoever sells something, when a dog comes near, and whoever tripped
## over a leash.

const HEARD := 9.0  # m from a dog
const TIME := 1.9  # s
const REST := 3.4  # s before the next
const OOF := "Ei!"
const WHISTLE := "Fiu-fiu!"
## Whoever had a blanket before them a moment ago.
const WHO_ME: Array[String] = ["Jo? Res, res.", "Me? Just standing.", "¿Yo? Paseando."]
const CRIES: Dictionary[int, Array] = {
	CrowdParty.Role.SELLER: ["Bon preu, bon preu!", "Digui, maco!", "Tres per cinc!"],
	CrowdParty.Role.HAWKER: ["Cerveza, beer, amigo!", "Cold water, one euro!"],
	CrowdParty.Role.TRICKSTER: ["On és la bola?", "Where is the ball?"],
	CrowdParty.Role.VENDOR: ["Good price, my friend!", "Barato, barato!", "Amigo, c'est pas cher!"],
	CrowdParty.Role.GUIDE: ["This way, please!", "Por aquí, por favor!"],
}

var _crowd: CrowdView
var _world: SimWorld
var _left := 0.0
var _next := 1.0
var _by := -1
var _heard := 0
var _n := 0


static func open(crowd: CrowdView, world: SimWorld) -> StreetCries:
	var s := StreetCries.new()
	s._crowd = crowd
	s._world = world
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.font_size = CapsuleView.BUBBLE_FONT
	s.outline_size = CapsuleView.BUBBLE_OUTLINE
	s.pixel_size = CapsuleView.BUBBLE_PIXEL * 0.8
	s.modulate = Color("#ffe7b0")
	s.outline_modulate = CapsuleView.BUBBLE_OUTLINE_COLOR
	s.visible = false
	crowd.add_child(s)
	return s


func _process(delta: float) -> void:
	var c := _world.crowd
	_left -= delta
	_next -= delta
	for i in c.size():
		if c.leash.reel[i] > CrowdLeash.REELS - 0.1 and _by != i:
			_say(i, OOF)
			break
	if c.blankets.whistles != _heard:
		_heard = c.blankets.whistles
		_say(c.blankets.sellers[c.blankets.by], WHISTLE)
	if _next <= 0.0:
		_next = 0.4
		var i := _nearest(c)
		if i >= 0:
			_n += 1
			_say(i, line_of(c, i, _n + i))
	visible = _left > 0.0 and _by >= 0
	if visible:
		position = _crowd.places()[_by].origin + Vector3.UP * CrowdView.SAY_HEIGHT


## What person `i` of `c` calls out, the `n`th time.
static func line_of(c: CrowdSim, i: int, n: int) -> String:
	var k := c.blankets.sellers.find(i)
	var lines: Array = WHO_ME if k >= 0 and c.blankets.away(k) else CRIES[c.role[i]]
	return lines[n % lines.size()]


func _say(i: int, what: String) -> void:
	_by = i
	_left = TIME
	_next = TIME + REST
	text = what


## Whoever has something to sell and is near a dog, never the same twice running.
func _nearest(c: CrowdSim) -> int:
	var best := -1
	var gap := HEARD * HEARD
	for i in c.size():
		if i == _by or not CRIES.has(c.role[i]) or c.reach[i] != CrowdSim.NEAR:
			continue
		for d in _world.dogs:
			var off := d.position.distance_squared_to(c.pos[i])
			if off < gap:
				gap = off
				best = i
	return best
