class_name CombatHUD
extends Control

const FONT := preload("res://ui/fonts/OpenSans-CondBold.ttf")
const PANEL := Color("101718e5")
const ICE := Color("a5c8bc")
const ORANGE := Color("deb17b")
const DANGER := Color("ff695e")
const DIM := Color("b5bcbe")

@onready var session: SessionEvents = get_node("/root/GameManager")
@onready var player := session.player
@onready var vignette: ShaderMaterial = $Damage.material
var notice := ""
var notice_time := 0.0
var status := ""
var hint := ""
var damage := 0.0
var hit := 0.0
var recoil := 0.0
var message := 0.0
var labels: Array[StreetActor] = []
var _refresh := 0.0
var card := Widgets.style(PANEL,0)

func notify(line: String) -> void:
	notice = line
	notice_time = 3

func _ready() -> void:
	session.player_fired.connect(_shot)
	session.player_damaged.connect(_hurt)
	session.hit_confirmed.connect(_confirm)

func show_death(home: Callable, start: Callable, register: Callable) -> void:
	set_process(false)
	set_physics_process(false)
	$Damage.visible = false
	var menu := Widgets.panel(self,"Вы погибли",470,home)
	Widgets.label(menu,"Снежный район    /    Москва",17,Widgets.MUTED)
	if not SaveGame.read().is_empty():
		Widgets.button(menu,"Загрузить сохранение",start.bind(true),true)
	Widgets.button(menu,"Новая игра",register)
	Widgets.button(menu,"В главное меню",home)

func _shot() -> void:
	recoil = 1.0

func _hurt() -> void:
	damage = 1.0

func _confirm(point: Vector3, amount: float, killed: bool) -> void:
	hit = 1.0
	if killed:
		message = 1.7
	if player.camera.is_position_behind(point):
		return
	var number := Widgets.label(self,str(roundi(amount)),26,ORANGE if killed else Color.WHITE)
	number.add_theme_font_override("font",FONT)
	number.add_theme_constant_override("outline_size",5)
	number.position = player.camera.unproject_position(point)+Vector2(15,-44)
	var tween := create_tween().set_parallel()
	tween.tween_property(number,"position",number.position+Vector2(21,-49),0.77)
	tween.tween_property(number,"modulate:a",0.0,0.48).set_delay(0.29)
	tween.chain().tween_callback(number.queue_free)

func _physics_process(delta: float) -> void:
	notice_time = maxf(0,notice_time-delta)
	_refresh -= delta
	if _refresh > 0:
		return
	_refresh = 0.14
	labels.clear()
	# Не выдаём позиции за стенами, проверяем только ближайшие метки в кадре.
	var cam := player.camera
	for actor: StreetActor in get_tree().get_nodes_in_group("street"):
		var point := actor.global_position + Vector3.UP*1.9
		if actor.rig.fallen or not player.visible or not player.weapon or cam.global_position.distance_squared_to(point)>12*12:
			continue
		if not cam.is_position_in_frustum(point):
			continue
		var ray := PhysicsRayQueryParameters3D.create(cam.global_position,point,3,[player.get_rid(),actor.get_rid()])
		if cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			labels.append(actor)

func _process(delta: float) -> void:
	damage = move_toward(damage,0,delta*1.8)
	hit = move_toward(hit,0,delta*4)
	recoil = move_toward(recoil,0,delta*6)
	message = maxf(0,message-delta)
	vignette.set_shader_parameter("intensity",damage*0.86)
	$Damage.visible = damage>0
	queue_redraw()

func _text(at: Vector2, text: String, pixels: int, color := Color.WHITE, center := false) -> void:
	if center:
		at.x -= FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x/2
	draw_string_outline(FONT,at+Vector2(0,1),text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,4,Color("07101ac9"))
	draw_string(FONT,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _draw() -> void:
	if not session.in_play or not is_instance_valid(player):
		return
	var mid := size*0.5
	if notice_time>0:
		var tint := ORANGE
		tint.a = minf(1,notice_time*2)
		_text(Vector2(29,95),notice,18,tint)
	var occupied: Array[Rect2] = []
	for actor: StreetActor in labels:
		if not is_instance_valid(actor) or actor.rig.fallen or player.camera.is_position_behind(actor.global_position):
			continue
		var at := player.camera.unproject_position(actor.global_position+Vector3.UP*2.08)
		var area := Rect2(at-Vector2(40,6),Vector2(80,12))
		# Каждое смещение поднимает подпись на одну строку.
		while occupied.any(func(other: Rect2) -> bool: return area.intersects(other)):
			area.position.y -= 13
		occupied.append(area)
		at.y = area.position.y+6
		var color := DANGER if actor.armed else ICE
		draw_rect(Rect2(at-Vector2(36,1),Vector2(72,6)),PANEL)
		draw_rect(Rect2(at-Vector2(35,0),Vector2(70*actor.health.health/actor.health.max_health,4)),color)
	var width := FONT.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	draw_style_box(card,Rect2(26,24,width+47,45))
	draw_rect(Rect2(26,31,4,31),ORANGE)
	_text(Vector2(47,54),status,19)
	var hint_size := FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	draw_style_box(card,Rect2(26,size.y-129,hint_size+28,35))
	_text(Vector2(40,size.y-105),hint,17)
	# Здоровье и значок медицинского креста.
	var base := Vector2(26,size.y-84)
	draw_style_box(card,Rect2(base,Vector2(259,58)))
	var hp := player.health.health
	var tint := ICE if hp>30 else DANGER
	draw_rect(Rect2(base+Vector2(16,25),Vector2(22,8)),tint)
	draw_rect(Rect2(base+Vector2(23,18),Vector2(8,22)),tint)
	_text(base+Vector2(53,39),str(ceili(hp)),30)
	for i: int in 10:
		var pos := base+Vector2(108+13*i,22)
		draw_rect(Rect2(pos,Vector2(10,14)),Color("495668"))
		draw_rect(Rect2(pos,Vector2(10*clampf(hp/10-i,0,1),14)),tint)
	if player.visible and player.weapon:
		_draw_weapon(mid,player.weapon)
	if message>0:
		_text(mid+Vector2(0,74),"НПС убит",23,ORANGE,true)

func _draw_weapon(mid: Vector2, gun: Weapon) -> void:
	var origin := Vector2(size.x-280,size.y-96)
	draw_style_box(card,Rect2(origin,Vector2(254,70)))
	for i: int in 3:
		var top := origin+Vector2(18+i*8,24)
		draw_circle(top,2.5,ORANGE)
		draw_rect(Rect2(top-Vector2(2.5,0),Vector2(5,19)),ORANGE)
	_text(origin+Vector2(58,43),"%02d" % gun.ammo,34,DANGER if gun.ammo<=3 else Color.WHITE)
	_text(origin+Vector2(101,42),"/ %02d" % gun.reserve,21,DIM)
	_text(origin+Vector2(161,40),"ПИСТОЛЕТ",16,ORANGE)
	for i: int in gun.data.magazine_size:
		draw_rect(Rect2(origin+Vector2(16+i*18.6,54),Vector2(15,4)),ORANGE if i<gun.ammo else Color("425368"))
	if gun.blocked:
		_text(mid+Vector2(0,57),"Бег" if player.running else "Препятствие",16,DIM,true)
		return
	mid = player.camera.unproject_position(player.camera.global_position+player.pose.direction(player.camera)*10)
	if gun.reloading:
		_text(mid+Vector2(0,47),"Перезарядка",18,Color.WHITE,true)
		draw_rect(Rect2(mid+Vector2(-53,57),Vector2(106,4)),PANEL)
		draw_rect(Rect2(mid+Vector2(-53,57),Vector2(106*gun.reload_progress,4)),ORANGE)
		return
	var radius := (3.0 if gun.aiming else 8.0)+recoil*13.0
	for direction: Vector2 in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
		var a := mid + direction*radius
		var b := a + direction*(4 if gun.aiming else 8)
		draw_line(a,b,PANEL,4)
		draw_line(a,b,Color.WHITE,2)
		if hit>0:
			var d := direction.rotated(PI/4)
			draw_line(mid+d*8,mid+d*16,ORANGE,3)
	draw_circle(mid,1.8,ICE)
