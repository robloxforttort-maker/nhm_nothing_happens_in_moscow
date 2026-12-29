class_name RigBatch
extends RefCounted
## Библиотека общая. Выбор деталей зависит только от сохранённого номера жителя.
const LIBRARY: MeshLibrary = preload("res://scenes/people/wardrobe.res")
const CLOTH := preload("res://scenes/people/winter.gdshader")
const COATS := ["4a514a","33373c","5a3633","6d6454","374551","534749","383631","714438","2c353d","89492f","373e40"]
const SCARVES := ["a59377","714035","473537","525a54","b4a58a","4e5360"]
const HAIR := ["493027","684231","382b24","8b6947","4a3a2f"]
static var materials: Dictionary[String,ShaderMaterial] = {}
var cloth: ShaderMaterial
var height := 1.0
var coat: ShaderMaterial

static func mesh(label: String) -> Mesh:
	return LIBRARY.get_item_mesh(LIBRARY.find_item_by_name(label))

static func distant() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH
	mat.set_shader_parameter("distant",true)
	return mat

func piece(bone: Node3D, label: String, scale := Vector3.ONE, offset := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh(label)
	# Для силуэта тени достаточно причёски, шапки, верхней одежды и ног.
	# Исключаем мелкие накладки и плотную сетку лица из проходов теней.
	if label.begins_with("head") or label.begins_with("moustache") or label.begins_with("glove") or label in ["vest","apron","stripes"]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.material_override = cloth
	part.scale = scale
	part.position = offset
	bone.add_child(part)
	return part

func assemble(rig: PedestrianRig, serial: int, role: Occupation.Role) -> void:
	var female := serial%3==0 and not rig.armed
	var worker := role in [Occupation.Role.SELLER,Occupation.Role.CASHIER,Occupation.Role.CLERK]
	var age := (serial/3+serial%3)%3
	var style := 2 if rig.armed else (3 if role==Occupation.Role.JANITOR else serial%4)
	var hat := (serial+serial/5)%4
	var hair := 1+serial/3%2 if female else 0
	var boots := int(female or serial%5==1)
	var width := (.845 if female else .915)+.028*((serial*3)%5)
	height = (.958 if female else .982)+.012*(serial%5)
	var dye: String = COATS[serial%COATS.size()]
	if style==2:
		dye = "28272a" if rig.armed or serial%8==2 else "4e382d"
	elif style==1:
		dye = ["674836","493b31","88654a","483e38"][serial/4%4]
	elif serial%12==0:
		dye = "9c442b"
	if role==Occupation.Role.MILITIA:
		style = 3
		hat = 2
		dye = "405466"
	var fur := "b9a487" if style==1 else "51463e"
	if worker:
		fur = "693438" if role==Occupation.Role.SELLER else "355051"
	rig.trim = Color(dye)
	rig.skin = Color(["d39b7d","deab91","c99175","dba38a","b98568"][serial%5])
	var colors := PackedVector3Array()
	for hex: String in ["ffffff",dye,SCARVES[(serial+age)%6],["302a26","4a4035","3d3935","554438"][serial%4] if hat else SCARVES[serial%6],
			HAIR[serial%5] if age<2 else "867b6c","394659" if serial%2 else "383638",
			"382923" if serial%3==1 else "262326",rig.skin.to_html(false),fur]:
		var c := Color(hex)
		colors.append(Vector3(c.r,c.g,c.b))
	var key := str(colors)+str(serial%12==0)
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = CLOTH
		mat.set_shader_parameter("weave",preload("res://scenes/people/weave.png"))
		mat.set_shader_parameter("dyes",colors)
		mat.set_shader_parameter("tartan",serial%12==0)
		materials[key] = mat
	cloth = materials[key]
	# Смещаем только геометрию. Координаты суставов и физических зон неизменны.
	var crown := Vector3.UP*((height-1)*1.24+.016)
	var form := Vector3(width,height,1.+(width-1)*.66)
	piece(rig.head,"head%d%d"%[int(female),age],Vector3.ONE,crown)
	piece(rig.head,"hair%d"%hair,Vector3.ONE,crown)
	if not female and serial%5==1:
		piece(rig.head,"moustache%d"%age,Vector3.ONE,crown)
	if not worker and hat!=3:
		piece(rig.head,"hat%d"%hat,Vector3.ONE,crown)
	var jacket := piece(rig.torso,"coat%d"%style,form)
	if rig.armed:
		piece(rig.torso,"vest",form)
	if style==0:
		coat = cloth.duplicate() as ShaderMaterial
		jacket.material_override = coat
	if worker:
		piece(rig.torso,"apron",form)
	if role==Occupation.Role.JANITOR:
		piece(rig.torso,"stripes",form)
		piece(rig.elbows[1],"broom",Vector3.ONE,Vector3(0,-.31,-.08)).rotation.x = .28
	for i: int in 2:
		var side := 2*i-1
		var inset := Vector3.RIGHT*side*(width*.253-.278)
		piece(rig.hands[i],"arm%d_%d"%[style,side],form,inset+Vector3.UP*(height-1)*.39)
		piece(rig.elbows[i],"sleeve%d"%style,form,inset)
		piece(rig.elbows[i],"glove%d"%side,Vector3.ONE,inset)
		piece(rig.legs[i],"thigh",Vector3(width,1,width))
		piece(rig.knees[i],"shin%d"%boots)
		piece(rig.feet[i],"shoe%d"%boots)
