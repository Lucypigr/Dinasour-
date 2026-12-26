extends SceneTree
## Exercise the actual game font chain. Never let a system font mask a missing glyph.
func _initialize():
	var theme:Theme=preload("res://ParkTheme.gd").create_theme()
	var font:Font=theme.default_font
	var available:={}
	for face:Font in [font]+font.fallbacks:
		for c in face.get_supported_chars():available[c]=true
	var required:={}
	var non_ascii:=RegEx.create_from_string("[^\\x00-\\x7E]+")
	for name in DirAccess.get_files_at("res://"):
		if name.get_extension() not in ["gd","tscn","tres"] or name.ends_with("Font.gd") or name=="ParkUIFallback.gd":continue
		for part in non_ascii.search_all(FileAccess.get_file_as_string("res://"+name)):
			for c in part.get_string():required[c]=name
	var missing:PackedStringArray=[]
	for c in required:
		if not available.has(c):missing.append(c+" in "+required[c])
	if not required.has("伯") or not missing.is_empty():
		print("FAIL refresh with tools/refresh_ui_font.py ",", ".join(missing))
		quit(1)
		return
	print("PASS embedded coverage ",required.size()," characters, ",font.fallbacks.size()+1," font files")
	quit()
