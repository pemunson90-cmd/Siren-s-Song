extends RefCounted
# A control that just left a screen location still owns a closing tap there.
# Only chart press admission uses this seat, never live UI hit-testing.
const CLOSE_MS = preload("res://src/presentation/ui_style.gd").TAP_AFTER_CLOSE_MS
var current := Rect2()
var previous := Rect2()
var until_ms := -1

func update(next: Rect2) -> void:
 if current.has_area() and not current.is_equal_approx(next):
  previous=current
  until_ms=Time.get_ticks_msec()+CLOSE_MS
 current=next

func clear() -> void:
 current=Rect2()
 previous=Rect2()
 until_ms=-1

func blocks_chart_press(point: Vector2) -> bool:
 return Time.get_ticks_msec()<until_ms and previous.has_point(point)
