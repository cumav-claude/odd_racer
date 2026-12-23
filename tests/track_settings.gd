extends SceneTree
## Prints every track setting. tests/check_export.sh compares the project with an exported game.

func _initialize() -> void:
	for file in ["sock_meadow", "meltdown_volcano", "brain_freeze", "midnight_carnival"]:
		var n = load("res://tracks/%s.tscn" % file).instantiate()
		for p in n.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE:
				var v = n.get(p.name)
				if v is Array and not v.is_empty() and v[0] is PackedScene:
					v = v.map(func(x): return x.resource_path)
				print("SETTING %s %s = %s" % [file, p.name, v])
		n.free()
	quit()
