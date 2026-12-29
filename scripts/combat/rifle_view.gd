extends Node3D
const Art := preload("res://scripts/city/field_art.gd")
func _ready() -> void:
	var steel := "34363b"
	var black := "202127"
	ServiceArt.block(self,Vector3(0,.01,.221),Vector3(.055,.116,.268),black).rotation.x = .089
	ServiceArt.block(self,Vector3(0,.015,0),Vector3(.062,.093,.265),steel)
	ServiceArt.block(self,Vector3(0,.059,.012),Vector3(.057,.02,.221),"505057")
	ServiceArt.block(self,Vector3(0,-.083,.035),Vector3(.042,.139,.053),black).rotation.x = -.27
	for i: int in 8:
		ServiceArt.block(self,Vector3(0,-.047-i*.026,-.072-i*i*.0011),Vector3(.042,.041,.078),black).rotation.x = i*.08
	for i: int in 15:
		ServiceArt.block(self,Vector3(0,.01,-.136-.012*i),Vector3(.057,.074,.011),black if i%2 else steel)
	ServiceArt.block(self,Vector3(0,.009,-.414),Vector3(.023,.023,.235),steel)
	ServiceArt.block(self,Vector3(0,.046,-.456),Vector3(.018,.074,.022),black)
	ServiceArt.block(self,Vector3(0,.01,-.531),Vector3(.034,.034,.063),black)
	ServiceArt.block(self,Vector3(0,.041,-.268),Vector3(.026,.025,.175),steel)
	for i: int in 4:
		ServiceArt.block(self,Vector3(-.032,.018,.065-i*.04),Vector3(.004,.008,.009),"787880")
	if get_parent() is Weapon and get_parent().wielder is Walker:
		Art.round_part(self,Vector3(-.031,-.041,-.206),Vector3(.087,.103,.142),"353135")
		ServiceArt.block(self,Vector3(-.138,-.134,-.092),Vector3(.097,.106,.337),"38434c").rotation = Vector3(.54,-.74,0)
		Art.round_part(self,Vector3(.014,-.075,.06),Vector3(.085,.122,.115),"353135")
