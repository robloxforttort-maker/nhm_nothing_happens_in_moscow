import bpy,math,random
from mathutils import Vector
from math import pi
random.seed(1995)
bpy.ops.wm.read_factory_settings(use_empty=True)
def finish(name,color,metal,rough):
 m=bpy.data.materials.new(name); m.use_nodes=True
 node=m.node_tree.nodes.get('Principled BSDF')
 node.inputs['Base Color'].default_value=(*color,1)
 node.inputs['Metallic'].default_value=metal; node.inputs['Roughness'].default_value=rough
 return m
blued=finish('Blued Steel',(.105,.123,.145),.73,.32)
rim=finish('Burnished edges',(.28,.30,.32),.76,.28)
black=finish('Black oxide',(.022,.026,.031),.52,.49)
dark=finish('Recess',(.006,.008,.01),.1,.75)
grip=finish('Bakelite',(.17,.052,.027),.06,.38)
red=finish('Enamel',(.55,.025,.013),.1,.39)
ivory=finish('Cream',(.95,.78,.41),.05,.49)
leather=finish('Charcoal leather',(.048,.037,.029),.02,.64)
seam=finish('Waxed thread',(.135,.098,.07),.05,.59)
wool=finish('Wool',(.032,.039,.048),.0,.9)
groups={}
def shape(group,p,size,mat,bevel=.001,rot=(0,0,0),kind='block'):
 pos=(p[0],-p[2],p[1])
 if kind=='oval': bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=10,location=pos)
 elif kind=='round': bpy.ops.mesh.primitive_cylinder_add(vertices=32,location=pos)
 else: bpy.ops.mesh.primitive_cube_add(location=pos)
 ob=bpy.context.object;ob.dimensions=(size[0],size[2],size[1])
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 ob.rotation_euler=rot
 ob.data.materials.append(mat)
 if kind!='oval' and bevel:
  b=ob.modifiers.new('Soft edges','BEVEL');b.width=bevel;b.segments=3;b.harden_normals=True
  w=ob.modifiers.new('Normals','WEIGHTED_NORMAL');w.keep_sharp=True
  bpy.ops.object.convert(target='MESH')
 elif kind=='oval': bpy.ops.object.shade_smooth()
 groups.setdefault(group,[]).append(ob)
def link(group,a,b,width,mat):
 a,b=Vector(a),Vector(b)
 v=b-a
 shape(group,(a+b)/2,(width,v.length,width),mat,width*.21,Vector((v.x,-v.z,v.y)).to_track_quat('Z','Y').to_euler())
S='Slide';F='Body';H='Hands'
shape(S,(0,0,0),(.046,.046,.226),blued,.009)
shape(S,(0,.020,-.014),(.032,.012,.189),blued,.0055)
shape(S,(0,.026,-.013),(.014,.001,.172),black,.0003)
shape(F,(0,-.024,-.007),(.043,.023,.192),black,.005)
shape(S,(.011,.017,.007),(.028,.017,.05),dark,.004)
shape(S,(.011,.017,.01),(.027,.017,.041),rim,.004)
shape(F,(0,-.069,.066),(.043,.144,.071),black,.013,(-.22,0,0))
shape(F,(0,-.091,.078),(.045,.116,.066),grip,.012,(-.22,0,0))
shape('Magazine',(0,-.145,.092),(.048,.015,.072),black,.004,(-.18,0,0))
shape('Magazine',(0,-.097,.082),(.029,.087,.048),blued,.004,(-.19,0,0))
for s in [-1,1]:
 for j in range(10):
  shape(S,(s*.023,.001,.044+j*.006),(.0014,.029,.0026),black,.0005,(-.23,0,0))
  shape(S,(s*.023,.001,.0455+j*.006),(.0013,.028,.0006),rim,.00025,(-.23,0,0))
 shape(S,(s*.013,.031,.088),(.012,.012,.016),black,.0016)
 shape(S,(s*.013,.032,.0961),(.004,.001,.004),ivory,.00025,(pi/2,0,0),'round')
 shape(S,(s*.021,-.015,0),(.002,.001,.203),rim,.0004)
 for j in range(17):
  shape(F,(s*.0226,-.054-.0046*j,.063+.001*j),(.001,.002,.038),black,.0004,(.22,0,0))
 for j in range(2):
  shape(F,(s*.022,-.027,.023+j*.05),(.002,.01,.01),rim,.0004,(0,pi/2,0),'round')
 shape(S,(s*.023,.004,.024),(.003,.009,.009),red,.0004,(0,pi/2,0),'round')
 shape(S,(s*.026,.002,.038),(.006,.012,.037),black,.002,(-.13,0,0))
shape(S,(0,.031,-.1),(.005,.012,.014),black,.001)
shape(S,(0,.033,-.092),(.003,.003,.001),ivory,.0003)
for y,rad,col in [(-.114,.029,rim),(-.116,.019,dark)]:
 shape(F,(0,.003,y),(rad,.004,rad),col,.0005,(pi/2,0,0),'round')
shape(S,(0,0,.113),(.031,.037,.005),dark,.002)
shape(F,(0,-.006,.118),(.016,.032,.012),black,.004,(-.23,0,0))
shape(F,(0,.011,.122),(.022,.011,.016),blued,.002)
for i in range(5): shape(F,(0,.016,.117+i*.0026),(.02,.0012,.001),rim,.00035)
pts=[(0,-.028,-.027),(0,-.054,-.023),(0,-.068,-.014),(0,-.073,.005),(0,-.071,.04)]
for a,b in zip(pts,pts[1:]):link(F,a,b,.008,black)
link(F,(0,-.034,.008),(0,-.06,.015),.009,blued)
for j in range(22):
 shape(S,(random.choice([-1,1])*.0205,.020,random.uniform(-.088,.087)),(.00065,.0005,random.uniform(.001,.008)),rim,.0002)
# Силуэт перчаток со швами, манжетами и отдельными пальцами.
for side in [-1,1]:
 shape(H,(side*.034,-.092,.084),(.059,.109,.096),leather,0,(.21,side*.12,0),'oval')
 shape(H,(side*.079,-.168,.199),(.109,.125,.31),wool,0,(.55,0,side*.43),'oval')
 shape(H,(side*.055,-.133,.135),(.101,.107,.056),leather,.017,(.55,0,side*.35))
 shape(H,(side*.058,-.13,.141),(.102,.108,.011),seam,.005,(.55,0,side*.35))
 for i in range(3):
  shape(H,(side*.021,-.078-.022*i,.033),(.067,.028,.048),leather,0,(.15,0,side*.17),'oval')
shape(H,(-.031,-.055,.071),(.033,.038,.091),leather,0,(.29,0,0),'oval')
shape(H,(-.049,-.069,.049),(.03,.032,.107),leather,0,(.23,0,-.11),'oval')
for i in range(8): shape(H,(-.041,-.048+.002*i,.098-.006*i),(.002,.002,.0045),seam,.0006,(.29,0,0))
for name,objs in groups.items():
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0]
 bpy.ops.object.join()
 o=bpy.context.object;o.name=name
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.export_scene.gltf(filepath='/tmp/nhm_prop.glb',export_format='GLB',export_yup=True)
