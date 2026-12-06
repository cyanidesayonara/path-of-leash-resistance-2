extends Node
## Boot: maps input, then hands over to the session. The only scene file;
## everything else is built from code and data (ARCHITECTURE.md rule 8).


func _ready() -> void:
	InputSetup.install()
	print("PoLR 2 %s" % ProjectSettings.get_setting("application/config/version"))
	add_child(Session.new())
