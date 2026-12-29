class_name PassportView
extends Control

func registration(game: Node) -> void:
	var card := Widgets.panel(self,"Паспортный стол",510,game.home)
	Widgets.label(card,"Снежный район    /    23 декабря 1995 года",16,Widgets.MUTED)
	var first := _entry(card,"Имя","Алексей")
	var last := _entry(card,"Фамилия","Орлов")
	var error := Widgets.label(card,"",15,Widgets.ORANGE)
	Widgets.button(card,"Получить паспорт и начать",func() -> void:
		if first.text.strip_edges()=="" or last.text.strip_edges()=="":
			error.text = "Заполните оба поля"
			return
		game.start(false,{"first":first.text.strip_edges(),"last":last.text.strip_edges()})
	,true)

func _entry(card: Control, title: String, value: String) -> LineEdit:
	Widgets.label(card,title)
	var field := LineEdit.new()
	field.text = value
	field.max_length = 24
	card.add_child(field)
	return field

func display(person: Citizen, close: Callable) -> void:
	var card := Widgets.panel(self,"С С С Р     /     П А С П О Р Т",760,close)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel",Widgets.style(Color("e2d6b9"),24))
	card.add_child(paper)
	var row := Widgets.row(paper)
	var image := SubViewportContainer.new()
	image.custom_minimum_size = Vector2(160,200)
	row.add_child(image)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(160,200)
	viewport.own_world_3d = true
	image.add_child(viewport)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.position = Vector3(0,1.7,-.56)
	camera.rotation.y = PI
	camera.fov = 42
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("aaa597")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = .68
	var sun := DirectionalLight3D.new()
	viewport.add_child(sun)
	sun.rotation_degrees = Vector3(-28,150,0)
	var face := PedestrianRig.new()
	viewport.add_child(face)
	face.build(false,5)
	Occupation.dress(face,Occupation.Role.CLERK)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var text := Widgets.column(row,16)
	Widgets.label(text,"МОСКВА   •   ОВД СНЕЖНОГО РАЙОНА",16,Color("812e27"))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fields := Widgets.label(text,person.identity().replace("\n","\n\n"),19,Color("302821"))
	fields.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Widgets.label(text,"ПРОПИСАН     /     ИГРОВОЙ ДОКУМЕНТ",15,Color("70423b"))
