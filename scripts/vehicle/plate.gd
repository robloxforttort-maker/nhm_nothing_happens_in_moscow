class_name MoscowPlate
extends Node3D
## Вымышленная комбинация. Буквы из общей части кириллицы и латиницы.
const LETTERS := "АВЕКМНОРСТУХ"
const FONT := preload("res://ui/fonts/OpenSans-CondBold.ttf")

static func generate() -> String:
	var letters := ""
	for i: int in 3:
		letters += LETTERS[randi_range(0,LETTERS.length()-1)]
	return "%s%03d%s" % [letters[0],randi_range(1,999),letters.right(2)]

static func valid(value: String) -> bool:
	if value.length()!=6 or value.substr(1,3)=="000":
		return false
	for i: int in [1,2,3]:
		if not "0123456789".contains(value[i]):
			return false
	for i: int in [0,4,5]:
		if not LETTERS.contains(value[i]):
			return false
	return true

func build(value: String) -> void:
	_rect(0,0,0,.52,.112,Color.BLACK)
	_rect(0,0,.005,.51,.102,Color("f6f5e9"))
	_rect(.13,0,.009,.004,.105,Color.BLACK)
	_text(value[0],-.214,-.008,66)
	_text(value.substr(1,3),-.103,0,88)
	_text(value.right(2),.058,-.008,66)
	_text("77",.192,.017,62)
	_text("RUS",.164,-.031,23)
	for i: int in 3:
		_rect(.216,-.023-i*.009,.009,.049,.009,[Color.WHITE,Color("124489"),Color("c52628")][i])
	for x: float in [-.244,.246]:
		_rect(x,0,.009,.008,.008,Color.BLACK)

func _rect(x: float,y: float,z: float,w: float,h: float,tint: Color) -> void:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(w,h,.006)
	part.mesh = shape
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.material_override = PedestrianRig.surface(tint)
	part.position = Vector3(x,y,z)
	add_child(part)

func _text(value: String,x: float,y: float,pixels: int) -> void:
	var label := Label3D.new()
	label.text = value
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.font = FONT
	label.font_size = pixels
	label.pixel_size = .00116
	label.outline_size = 0
	label.modulate = Color("0b0e11")
	label.position = Vector3(x,y,.014)
	add_child(label)
