extends Control
const RULES := preload("res://resources/response.tres")
const NAMES := ["Кулаки","Пистолет","Автомат","Гранаты","Бомбы","Аптечка"]
const STEP := TAU/6.
const GOLD := Color("ecc286")
const FONT := preload("res://ui/fonts/russoone/RussoOne-Regular.ttf")
var selection := 0
var pointer := Vector2.ZERO
var previous := 1.
var game: Node

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	previous = Engine.time_scale
	Engine.time_scale = RULES.wheel_scale
	selection = game.player.slot
	game.player.choosing = true

func _exit_tree() -> void:
	Engine.time_scale = previous
	if is_instance_valid(game.player): game.player.choosing = false

func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = (pointer+event.relative).limit_length(141.)
		if pointer.length()>20: selection = posmod(roundi((pointer.angle()+PI*.5)/STEP),6)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			selection = posmod(selection+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),6)
			pointer = Vector2.ZERO
	queue_redraw()

func caption(center: Vector2, title: String, pixels: int, color: Color) -> void:
	draw_string(FONT,center-Vector2(FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x*.5,0),title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _draw() -> void:
	var center := size*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("09101768"))
	draw_circle(center,215,Color("10151aec"))
	draw_arc(center,213,0,TAU,128,GOLD,2,true)
	for i: int in 6:
		var angle := i*STEP-PI*.5
		var mid := center+Vector2.from_angle(angle)*145
		var available: bool = i==0 or game.player.arms.has(i)
		var color := Color.WHITE if available else Color("828689")
		if selection==i:
			draw_arc(center,147,angle-.504,angle+.504,40,Color("865633") if available else Color("413c39"),119,true)
		draw_line(center,center+Vector2.from_angle(angle+STEP*.5)*211,Color("797062"),1.4)
		var pos := mid-Vector2(0,11)
		if i==0:
			for j: int in 4: draw_rect(Rect2(pos+Vector2(-21+j*11,-17+abs(j-1)*2),Vector2(9,18)),color)
			draw_rect(Rect2(pos+Vector2(-20,3),Vector2(40,13)),color)
		elif i<3:
			var length := 31 if i==1 else 48
			draw_rect(Rect2(pos+Vector2(-length,-11),Vector2(length*2-7,12)),color)
			draw_line(pos+Vector2(-17,-3),pos+Vector2(-23,17),color,10)
			if i==2:
				draw_line(pos+Vector2(6,-3),pos+Vector2(14,17),color,10)
				draw_rect(Rect2(pos+Vector2(-56,-9),Vector2(19,18)),color)
				draw_line(pos+Vector2(30,-6),pos+Vector2(57,-6),color,5)
		else:
			draw_arc(pos,10,PI,TAU,20,color,4,true)
			draw_rect(Rect2(pos-Vector2(14,0),Vector2(28,17)),color)
		caption(mid+Vector2(0,29),NAMES[i],15,color)
	draw_circle(center,85,Color("0d1319"))
	draw_arc(center,85,0,TAU,80,GOLD,1.5,true)
	caption(center,NAMES[selection],19,GOLD)
	var item := game.player.arms.get(selection) as Weapon
	var text := "Рукопашный бой" if not selection else "Недоступно"
	if item: text = "%d  /  %d"%[item.ammo,item.reserve]
	caption(center+Vector2(0,23),text,14,Color.WHITE)
