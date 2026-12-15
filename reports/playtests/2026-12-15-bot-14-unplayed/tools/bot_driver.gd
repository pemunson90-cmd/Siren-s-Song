# COPY of scripts/critic/driver.gd (main 8429254) with one added command, `eval`. Bot run of 15 Dec 2026.
extends SceneTree
# Critic play kit driver, version 4.
#
# Runs the game's own main scene and turns JSON requests into real parsed input
# events. It never calls game code, reads simulation or save state, or changes
# a save. The one thing it reads from the scene is the text and rectangle of
# interface labels (`labels`), as an aid for aiming taps. A blind critic plays
# through it from screenshots. Two exceptions: the `debug` command (WP-120), which
# hands a line to the game's debug console (root and fun rounds), and the
# `state`, `order` and `run` commands (WP-123), which let a tester who judges play
# rather than pixels read what a player can know and give the player's own orders
# through game/src/play_api/play_api.gd. They work in a windowless (--headless) run.
#
# Protocol: the client writes one request file `<control>/request-<id>.json`
# (written under a temporary name, then renamed). The driver executes it and
# writes `<control>/result-<id>.json` the same way. One file per request, so a
# reply is never overwritten and never half-read. Requests run in name order.
#
# Environment: PLAYKIT_CONTROL (folder), PLAYKIT_SIZE (`WIDTHxHEIGHT`, optional).

var control := ""
var busy := false
var wanted_size := Vector2i.ZERO
var served := {}
var game = null # WP-120: the running main scene, used by the `debug` command and (WP-123) state, order and run
# WP-123: loaded at run time so an older kit without the module still starts (the three commands then answer an error).
var PlayApi = null
const TOUCH_COMMANDS := ["click", "hold", "drag", "pinch", "wheel", "screenshot", "labels"]


func _initialize() -> void:
	Input.emulate_mouse_from_touch = true
	control = OS.get_environment("PLAYKIT_CONTROL")
	var parts := OS.get_environment("PLAYKIT_SIZE").split("x")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		var size := Vector2i(int(parts[0]), int(parts[1]))
		if size.x > 0 and size.y > 0:
			wanted_size = size
	call_deferred("_launch")


func _launch() -> void:
	if _headless() and wanted_size != Vector2i.ZERO:
		# The headless display server cannot resize a native window. Size the
		# SceneTree root before the game computes its layout and touch metrics.
		root.size = wanted_size
	var main = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = main.instantiate()
	root.add_child(game)
	if ResourceLoader.exists("res://src/play_api/play_api.gd"):
		PlayApi = load("res://src/play_api/play_api.gd")
	if wanted_size != Vector2i.ZERO and not _headless():
		await process_frame
		# The desktop may be smaller than the requested client area. The window
		# is allowed to extend past it; captures read the full rendered viewport.
		DisplayServer.window_set_position(Vector2i.ZERO)
		DisplayServer.window_set_size(wanted_size)


func _process(_delta: float) -> bool:
	if busy or control.is_empty():
		return false
	var names: Array = []
	var dir := DirAccess.open(control)
	if dir == null:
		return false
	for name in dir.get_files():
		if name.begins_with("request-") and name.ends_with(".json") and not served.has(name):
			names.append(name)
	if names.is_empty():
		return false
	names.sort()
	busy = true
	_serve(names[0])
	return false


func _serve(name: String) -> void:
	# A request is served once even if the rename below fails (file lock).
	served[name] = true
	var path := control.path_join(name)
	var id := name.trim_prefix("request-").trim_suffix(".json")
	var raw := FileAccess.get_file_as_string(path)
	if raw.begins_with(String.chr(0xfeff)):
		raw = raw.substr(1)
	var parser := JSON.new()
	var result: Dictionary
	if parser.parse(raw) != OK or not parser.data is Dictionary:
		result = {"ok": false, "error": "Request is not a JSON object: %s" % parser.get_error_message()}
	else:
		result = await _execute(parser.data)
	result["id"] = id
	DirAccess.rename_absolute(path, control.path_join("done-" + name))
	var temporary := control.path_join("result-%s.tmp" % id)
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	DirAccess.rename_absolute(temporary, control.path_join("result-%s.json" % id))
	if result.get("quit", false):
		quit()
		return
	busy = false


# WP-123: a windowless run (Godot --headless) has no rendered viewport: screenshots, taps and labels have nothing to act on.
func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _to_window(pos: Vector2) -> Vector2:
	return pos * Vector2(DisplayServer.window_get_size()) / Vector2(root.get_texture().get_image().get_size())


func _touch(index: int, pos: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = _to_window(pos)
	event.pressed = down
	Input.parse_input_event(event)


func _move(index: int, from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = _to_window(to)
	event.relative = _to_window(to - from)
	Input.parse_input_event(event)


func _number(c: Dictionary, key: String, fallback: float) -> float:
	var value = c.get(key, fallback)
	return float(value) if (value is float or value is int) else fallback


func _point(c: Dictionary, x_key: String, y_key: String) -> Vector2:
	return Vector2(_number(c, x_key, 0), _number(c, y_key, 0))


# Screenshots may only be written inside the kit folder (two levels above the
# slot's control folder), so a mistyped path cannot overwrite a file elsewhere.
func _inside_kit(path: String) -> bool:
	var kit := control.get_base_dir().get_base_dir().replace("\\", "/").to_lower()
	var target := path.replace("\\", "/").to_lower()
	return not kit.is_empty() and not target.contains("..") and target.begins_with(kit + "/")


func _execute(c: Dictionary) -> Dictionary:
	var result := {"command": c.get("command", ""), "ok": true}
	var pos := _point(c, "x", "y")
	var command: String = str(c.get("command", ""))
	if _headless() and command in TOUCH_COMMANDS:
		result["ok"] = false
		result["error"] = "Headless run: there is no window, so %s is unavailable. Use state, order and run." % command
		return result
	if command in ["state", "order", "run"] and (PlayApi == null or game == null):
		result["ok"] = false
		result["error"] = "This kit's game has no play_api module (make a new kit from a newer ref)"
		return result
	match command:
		"click":
			_touch(0, pos, true)
			await process_frame
			_touch(0, pos, false)
		"hold":
			_touch(0, pos, true)
			await create_timer(clampf(_number(c, "seconds", 0.8), 0.0, 10.0)).timeout
			_touch(0, pos, false)
		"drag":
			var finish := _point(c, "to_x", "to_y")
			var steps := clampi(int(_number(c, "steps", 20)), 1, 600)
			var seconds := clampf(_number(c, "seconds", 0.5), 0.0, 20.0)
			_touch(0, pos, true)
			var last := pos
			for i in range(1, steps + 1):
				var next := pos.lerp(finish, float(i) / steps)
				_move(0, last, next)
				last = next
				await create_timer(seconds / steps).timeout
			_touch(0, finish, false)
		"pinch":
			# Two fingers on a horizontal line through (x, y), moving from
			# `from_gap` pixels apart to `to_gap` pixels apart.
			var from_gap := _number(c, "from_gap", 200)
			var to_gap := _number(c, "to_gap", 400)
			var steps := clampi(int(_number(c, "steps", 20)), 1, 600)
			var seconds := clampf(_number(c, "seconds", 0.5), 0.0, 20.0)
			var a := pos - Vector2(from_gap / 2.0, 0)
			var b := pos + Vector2(from_gap / 2.0, 0)
			_touch(0, a, true)
			_touch(1, b, true)
			for i in range(1, steps + 1):
				var gap := lerpf(from_gap, to_gap, float(i) / steps)
				var next_a := pos - Vector2(gap / 2.0, 0)
				var next_b := pos + Vector2(gap / 2.0, 0)
				_move(0, a, next_a)
				_move(1, b, next_b)
				a = next_a
				b = next_b
				await create_timer(seconds / steps).timeout
			_touch(0, a, false)
			_touch(1, b, false)
		"key":
			var keycode := OS.find_keycode_from_string(str(c.get("key", "")))
			for pressed in [true, false]:
				var event := InputEventKey.new()
				event.keycode = keycode
				event.pressed = pressed
				Input.parse_input_event(event)
				await process_frame
		"wheel":
			# Mouse wheel at a point: the only way to scroll a menu on a PC without a touchscreen
			# (Godot's ScrollContainer scrolls by finger only where a touchscreen exists).
			# Positive notches scroll down. This is an operator aid, not a player gesture.
			var notches := clampi(int(_number(c, "notches", 3)), -60, 60)
			for i in absi(notches):
				for pressed in [true, false]:
					var event := InputEventMouseButton.new()
					event.button_index = MOUSE_BUTTON_WHEEL_DOWN if notches > 0 else MOUSE_BUTTON_WHEEL_UP
					event.position = _to_window(pos)
					event.global_position = event.position
					event.pressed = pressed
					event.factor = 1.0
					Input.parse_input_event(event)
				await process_frame
		"back":
			# The Android back button reaches the game as this notification.
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		"wait":
			await create_timer(clampf(_number(c, "seconds", 1), 0.0, 120.0)).timeout
		"screenshot":
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			result["native_size"] = [image.get_width(), image.get_height()]
			var scale := clampf(_number(c, "scale", 1.0), 0.1, 1.0)
			if scale < 1.0:
				image.resize(int(image.get_width() * scale), int(image.get_height() * scale), Image.INTERPOLATE_LANCZOS)
			result["path"] = str(c.get("path", ""))
			result["saved_size"] = [image.get_width(), image.get_height()]
			if _inside_kit(result["path"]):
				result["error"] = image.save_png(result["path"])
				result["ok"] = result["error"] == OK
			else:
				result["error"] = "Screenshot path must be inside the kit folder"
				result["ok"] = false
		"geometry":
			if _headless():
				result["headless"] = true
				result["layout_window_size"] = str(root.size)
				result["visible_rect"] = str(root.get_visible_rect())
				return result
			result["texture_size"] = str(root.get_texture().get_image().get_size())
			result["visible_rect"] = str(root.get_visible_rect())
			result["window_size"] = str(DisplayServer.window_get_size())
			result["screen_size"] = str(DisplayServer.screen_get_size())
		"labels":
			var labels: Array = []
			_labels(root, labels)
			result["labels"] = labels
		"batch":
			# Runs several commands in order and stops at the first failure.
			var results: Array = []
			for step in c.get("steps", []):
				if not step is Dictionary or step.get("command", "") in ["batch", "quit"]:
					results.append({"ok": false, "error": "A batch step must be a plain command"})
					result["ok"] = false
					break
				var step_result: Dictionary = await _execute(step)
				results.append(step_result)
				if not step_result.get("ok", false):
					result["ok"] = false
					break
			result["results"] = results
		"state":
			# WP-123: everything a player can know now (game/src/play_api/play_api.gd). Reads what the HUD reads.
			result.merge(PlayApi.state(game, c), true)
		"order":
			# WP-123: the player's own orders by name, through the code the taps reach. No teleport, no shortcut.
			result.merge(await PlayApi.order(game, c), true)
		"run":
			# WP-123: run the dive for N game seconds at a speed; stops at locks, cards, losses and the dive's end.
			result.merge(await PlayApi.run(game, c), true)
		"debug":
			# WP-120: runs one line of the game's own debug console (for root's checks and fun rounds, not blind
			# interface critics). It marks the profile DEV exactly as typing the line would. A release build has no
			# console and answers an error.
			var console = game.get("debug_console") if game != null else null
			if console == null:
				result["ok"] = false
				result["error"] = "This build has no debug console"
			else:
				result["line"] = str(c.get("line", ""))
				result["reply"] = str(console.execute(result["line"]))
		"eval":
			# Bot run, 15 Dec 2026: one expression against the running game, used only to start a dive the way the
			# launch button does and to read facts for the log. Lives in this report folder, not in the game.
			var expression := Expression.new()
			if expression.parse(str(c.get("expr", "")), ["game"]) != OK:
				result["ok"] = false
				result["error"] = expression.get_error_text()
			else:
				var value = expression.execute([game], self, true)
				if expression.has_execute_failed():
					result["ok"] = false
					result["error"] = expression.get_error_text()
				else:
					result["value"] = str(value)
		"quit":
			result["quit"] = true
		_:
			result["ok"] = false
			result["error"] = "Unknown command"
	return result


func _labels(node: Node, output: Array) -> void:
	var layer_visible := true
	var ancestor := node
	while ancestor != null:
		if ancestor is CanvasLayer and not ancestor.visible:
			layer_visible = false
		ancestor = ancestor.get_parent()
	if node is Control and node.is_visible_in_tree() and layer_visible:
		if node is Label or node is Button or node is RichTextLabel:
			var image_size := Vector2(root.get_texture().get_image().get_size())
			var pixel_scale := image_size / Vector2(DisplayServer.window_get_size())
			var transform: Transform2D = Transform2D.IDENTITY.scaled(pixel_scale) * root.get_final_transform() * node.get_global_transform_with_canvas()
			var rect: Rect2 = transform * Rect2(Vector2.ZERO, node.size)
			if rect.intersects(Rect2(Vector2.ZERO, image_size)) and not str(node.text).is_empty():
				output.append({"text": node.text, "rect": [int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)]})
	for child in node.get_children():
		_labels(child, output)
