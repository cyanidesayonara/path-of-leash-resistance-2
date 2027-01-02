class_name SessionViews
extends RefCounted
## Builds core world views and opens optional views (snacks, festival streets,
## street pests) on a Session so app/session.gd stays under the file cap.


static func build_core(s: Session) -> void:
	s.view = CapsuleView.new()
	s.rope_view = RopeView.new()
	s.pigeons = PigeonView.new()
	s.hazard_view = HazardView.new()
	s.crowd_view = CrowdView.new()
	s.petanca_view = PetancaView.new()
	s.gegant_view = GegantView.new()
	s.castellers_view = CastellersView.new()
	s.ambient_life = AmbientLife.new()
	s.skyline = SkylineLandmarks.new()
	s.dog_vfx = DogVfx.new()
	s.weather = WeatherView.new()
	s.leash_sound = LeashSound.new()
	s.barri_audio = BarriAudio.new()
	var views: Array[Node] = [
		s.view,
		s.rope_view,
		s.pigeons,
		s.hazard_view,
		s.crowd_view,
		s.petanca_view,
		s.gegant_view,
		s.castellers_view,
		s.ambient_life,
		s.skyline,
		s.dog_vfx,
		s.weather,
		s.leash_sound,
		s.barri_audio,
	]
	for child: Node in views:
		s.add_child(child)


static func open(s: Session) -> void:
	SnackView.open(s, s.world)
	FestaView.open(s, s.world, s.layout, s.greybox)
	s.pest_view = PestView.open(s, s.world)
	BellRopeView.open(s, s.world)
	LeashLettersView.open(s, s.world)
	BuriedFindView.open(s, s.world)
	StreetScenesView.open(s, s.world, s.greybox)
