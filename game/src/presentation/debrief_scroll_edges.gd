extends Control
var source:ScrollContainer
var host:Control
var at_top:=true
var at_end:=true

func _ready()->void:
 top_level=true;mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=3;hide()

func _process(_dt:float)->void:
 if not source.is_visible_in_tree() or host.screen!="debrief":hide();return
 var bar:=source.get_v_scroll_bar()
 var top:=bar.value<=1.
 var bottom:=bar.max_value-bar.page-bar.value<=1.
 if top and bottom:hide();return
 var rect:=source.get_global_rect()
 rect.size.x-=bar.size.x if bar.visible else 0.
 if global_position!=rect.position:global_position=rect.position
 if size!=rect.size:size=rect.size;queue_redraw()
 if at_top!=top or at_end!=bottom:at_top=top;at_end=bottom;queue_redraw()
 show()

func _draw()->void:
 var fade:=minf(12.,size.y*.5)
 var ink:=Color(.012,.037,.051,.94)
 var clear:=Color(ink,0.)
 if not at_top:
  draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0.),Vector2(size.x,fade),Vector2(0.,fade)]),PackedColorArray([ink,ink,clear,clear]))
 if not at_end:
  draw_polygon(PackedVector2Array([Vector2(0.,size.y-fade),size-Vector2(0.,fade),size,Vector2(0.,size.y)]),PackedColorArray([clear,clear,ink,ink]))
