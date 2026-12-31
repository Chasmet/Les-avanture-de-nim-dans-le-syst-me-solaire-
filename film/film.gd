extends Node3D
## Linear, deterministic 3D short film. Fourteen dramatic scenes, no gameplay.
const KOVI=preload("res://assets/Kovi.glb")
const NIM=preload("res://assets/Nim.glb")
const Factory=preload("res://film/set_factory.gd")
const PS=preload("res://film/planet.gdshader")
const AS=preload("res://film/atmosphere.gdshader")
const TOTAL:=306.
var factory=Factory.new()
var chapters:Array=[]
var camera:Camera3D
var environment:Environment
var space_sky:Sky
var ground_sky:Sky
var sun:DirectionalLight3D
var fill:OmniLight3D
var set_root:Node3D
var terrain:Node3D
var ship:Node3D
var cockpit:Node3D
var kovi:Node3D
var nim:Node3D
var ka:AnimationPlayer
var na:AnimationPlayer
var jaw:Skeleton3D
var jaw_id:int=-1
var guide_glow:OmniLight3D
var globe:Node3D
var planet_mesh:MeshInstance3D
var atmosphere:MeshInstance3D
var planet_mat:ShaderMaterial
var ring:MeshInstance3D
var moon:MeshInstance3D
var hazard:Node3D
var dust:Array[Node3D]=[]
var beacon:Node3D
var beam:MeshInstance3D
var stars:MultiMeshInstance3D
var textures:Array[Texture2D]=[]
var fx_materials:Array[Material]=[]
var title_label:Label
var place_label:Label
var chapter_sub:Label
var fade:ColorRect
var end_label:Label
var start_at:=0.
var end_at:=TOTAL
var t:=0.
var current:=-1
var shot:=-1
var current_speaker:=""
var scene:Dictionary={}
var audio_player:AudioStreamPlayer
var qa:=false
var qa_pending:=false
var qa_i:=0
var qa_times:Array[float]=[4.,13.,24.,32.,44.,52.,64.,74.,84.,103.,118.,131.,141.,154.,162.,173.,181.,190.,205.,217.,226.,244.,268.,278.,285.,296.,304.]
var is_segment:=false

func _ready() -> void:
	var j:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://film/scenario.json"))
	chapters=j.scenes
	for i in range(11):textures.append(load("res://assets/planet_%s.jpg"%i))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start="):start_at=float(arg.get_slice("=",1));is_segment=true
		if arg.begins_with("--end="):end_at=float(arg.get_slice("=",1));is_segment=true
		if arg=="--qa":qa=true
	t=start_at
	_create_environment()
	_overlay()
	if ResourceLoader.exists("res://assets/mix.ogg") and not qa and not is_segment:
		audio_player=AudioStreamPlayer.new()
		audio_player.stream=load("res://assets/mix.ogg")
		add_child(audio_player)
		audio_player.play()
	if qa:t=qa_times[0]
	_update(t)
	print("NIM_V2_READY ",TOTAL," sec / ",chapters.size()," scenes / actual animated GLBs")

func _create_environment() -> void:
	var world:=WorldEnvironment.new()
	environment=Environment.new()
	space_sky=Sky.new()
	var sk:=ShaderMaterial.new()
	sk.shader=preload("res://film/sky.gdshader")
	space_sky.sky_material=sk
	ground_sky=Sky.new()
	var gs:=ProceduralSkyMaterial.new()
	gs.sky_top_color=Color(.10,.28,.53)
	gs.sky_horizon_color=Color(.75,.75,.49)
	gs.ground_bottom_color=Color(.17,.18,.11)
	gs.ground_horizon_color=Color(.51,.50,.31)
	gs.sun_angle_max=8.
	ground_sky.sky_material=gs
	environment.background_mode=Environment.BG_SKY
	environment.sky=space_sky
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color(.62,.72,.92)
	environment.ambient_light_energy=.42
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	world.environment=environment
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35,-34,0)
	sun.light_energy=1.4
	sun.light_color=Color(1.,.88,.72)
	sun.shadow_enabled=false
	add_child(sun)
	fill=OmniLight3D.new()
	fill.position=Vector3(0,4,5)
	fill.light_energy=.78
	fill.omni_range=22
	fill.light_color=Color(.45,.72,1.)
	add_child(fill)
	camera=Camera3D.new()
	camera.near=.1
	camera.far=240.
	camera.fov=52.
	add_child(camera)
	camera.current=true
	_stars()

func _stars() -> void:
	var sg:=SphereMesh.new()
	sg.radius=.045
	sg.height=.09
	sg.radial_segments=5
	sg.rings=3
	sg.material=factory.mat(Color(.72,.86,1),0.,.7,1.3)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=sg
	mm.instance_count=450
	for i in range(mm.instance_count):
		var r:float=factory.rng.randf_range(.4,2.1)
		var p:=Vector3(factory.rng.randf_range(-100,100),factory.rng.randf_range(-52,73),factory.rng.randf_range(-155,-34))
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),p))
	stars=MultiMeshInstance3D.new()
	stars.multimesh=mm
	add_child(stars)

func _planet(parent:Node3D,i:int) -> void:
	globe=Node3D.new()
	parent.add_child(globe)
	var sm:=SphereMesh.new()
	sm.radius=1.
	sm.height=2.
	sm.radial_segments=64
	sm.rings=36
	planet_mat=ShaderMaterial.new()
	planet_mat.shader=PS
	planet_mat.set_shader_parameter("surface_tex",textures[i])
	planet_mat.set_shader_parameter("glow",.75 if i==0 else .03)
	planet_mat.set_shader_parameter("haze",.27 if i in [2,3,5,6,7,8] else 0.)
	var tint:Color={0:Color(1,.36,.06),2:Color(.95,.60,.24),3:Color(.20,.53,1.),5:Color(.83,.58,.35),6:Color(.91,.70,.41),7:Color(.32,.82,.86),8:Color(.18,.37,1.)}.get(i,Color(.65,.66,.72))
	planet_mat.set_shader_parameter("haze_color",tint)
	planet_mesh=factory.mesh(globe,sm,planet_mat)
	var am:=ShaderMaterial.new()
	am.shader=AS
	am.set_shader_parameter("tint",tint)
	atmosphere=factory.mesh(globe,sm,am,Vector3.ZERO,Vector3.ONE*1.025)
	atmosphere.visible=i in [0,2,3,5,6,7,8]
	var ringmesh:=TorusMesh.new()
	ringmesh.inner_radius=1.23
	ringmesh.outer_radius=2.04
	ringmesh.rings=80
	ringmesh.ring_segments=16
	var sh:=Shader.new()
	sh.code="shader_type spatial;render_mode unshaded,cull_disabled;varying vec3 loc;void vertex(){loc=VERTEX;}void fragment(){float r=length(loc.xz); if (r>1.62&&r<1.69) discard;float t=.5+.3*sin(r*76.)+.1*sin(r*185.);ALBEDO=mix(vec3(.32,.24,.14),vec3(.91,.80,.62),t);}"
	var rm:=ShaderMaterial.new()
	rm.shader=sh
	ring=factory.mesh(globe,ringmesh,rm)
	ring.scale.y=.012
	ring.visible=i in [6,7]
	ring.rotation_degrees=Vector3(25,0,13) if i==6 else Vector3(72,0,55)
	globe.scale=Vector3.ONE*8.6
	globe.position=Vector3(5,5,-25)
	var mm:=ShaderMaterial.new()
	mm.shader=PS
	mm.set_shader_parameter("surface_tex",textures[1])
	moon=factory.mesh(parent,sm,mm,Vector3(-14,4,-35),Vector3.ONE*2.1)
	moon.visible=i in [3,5,6,8]

func _bounds(n:Node3D) -> AABB:
	var acc:=AABB()
	var valid:=false
	for obj in n.find_children("*","MeshInstance3D",true,false):
		var m:=obj as MeshInstance3D
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b:=n.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
		if not valid:acc=b;valid=true
		else:acc=acc.merge(b)
	return acc

func _character(p:PackedScene,h:float) -> Node3D:
	var wrap:=Node3D.new()
	set_root.add_child(wrap)
	var model=p.instantiate() as Node3D
	wrap.add_child(model)
	var b:=_bounds(model)
	var f:=h/maxf(b.size.y,.001)
	model.scale=Vector3.ONE*f
	model.position=Vector3(-b.get_center().x*f,-b.position.y*f,-b.get_center().z*f)
	return wrap

func _anim(n:Node) -> AnimationPlayer:
	for a in n.find_children("*","AnimationPlayer",true,false):return a as AnimationPlayer
	return null

func _play(p:AnimationPlayer,w:String) -> void:
	if not is_instance_valid(p):return
	for a in p.get_animation_list():
		if str(a).ends_with(w):
			if p.current_animation!=a:
				p.get_animation(a).loop_mode=Animation.LOOP_LINEAR
				p.play(a,.20)
			return

func _field(type:String) -> void:
	hazard=Node3D.new()
	set_root.add_child(hazard)
	var palette:Color=Color(.28,.23,.20) if type=="asteroids" else Color(.70,.80,.89)
	var m:=factory.mat(palette,0.,.91)
	var g:=SphereMesh.new()
	g.radius=1.
	g.height=2.
	g.radial_segments=9
	g.rings=6
	g.material=m
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=g
	mm.instance_count=140 if type=="asteroids" else 90
	for i in range(mm.instance_count):
		var r:float=factory.rng.randf_range(.16,1.9 if type=="asteroids" else .62)
		var p:=Vector3(factory.rng.randf_range(-22,22),factory.rng.randf_range(-4,7),factory.rng.randf_range(-38,10))
		if absf(p.y)<1.9 and absf(p.x)<4: p.y+=3.8
		mm.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(factory.rng.randf()*TAU,factory.rng.randf()*TAU,factory.rng.randf()*TAU)).scaled(Vector3(r,r*.68,r*1.4)),p))
	var a:=MultiMeshInstance3D.new()
	a.multimesh=mm
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hazard.add_child(a)
	for i in range(4):
		var rock:=factory.sphere(hazard,Vector3(0,0,-12-i*5),Vector3(1.7,1.,1.4) if type=="asteroids" else Vector3(.65,.45,.55),m,12)
		rock.name="Rock_%d"%i

func _dust() -> void:
	var m:=factory.mat(Color(.82,.48,.25,.32),0.,.95)
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(27):
		var s:float=factory.rng.randf_range(.07,.20)
		var p:=factory.sphere(set_root,Vector3(0,0,0),Vector3(s,s,s),m,6)
		dust.append(p)

func _setup(idx:int) -> void:
	current=idx
	shot=-1
	scene=chapters[idx]
	if is_instance_valid(set_root):set_root.free()
	set_root=Node3D.new()
	add_child(set_root)
	factory.rng.seed=7391+idx*149
	dust=[]
	terrain=null;hazard=null;globe=null;ring=null;moon=null;beacon=null;beam=null
	var kind:String=scene.kind
	var surface:=kind in ["forest","launch","mercury","moon","mars","pluto","return"]
	var sky_kind:=kind in ["forest","launch","mars","return"]
	environment.sky=ground_sky if sky_kind else space_sky
	stars.visible=not sky_kind
	if sky_kind:
		var gs:=ground_sky.sky_material as ProceduralSkyMaterial
		if kind=="mars":
			gs.sky_top_color=Color(.37,.23,.19);gs.sky_horizon_color=Color(.80,.45,.23)
		else:
			gs.sky_top_color=Color(.115,.30,.55);gs.sky_horizon_color=Color(.88,.77,.49)
	environment.ambient_light_energy=.48 if surface else .36
	environment.ambient_light_color=Color(.68,.76,.90)
	sun.light_color=Color(1.,.88,.72)
	sun.light_energy=1.55 if surface else 1.22
	sun.rotation_degrees=Vector3(-34,-43,0)
	fill.light_energy=.65
	if surface:
		terrain=factory.terrain(set_root,kind)
	ship=factory.spacecraft(set_root)
	cockpit=factory.cockpit(set_root)
	kovi=_character(KOVI,1.97)
	nim=_character(NIM,.96)
	ka=_anim(kovi);na=_anim(nim)
	jaw=null;jaw_id=-1
	for n in kovi.find_children("*","Skeleton3D",true,false):
		jaw=n as Skeleton3D
		jaw_id=jaw.find_bone("jaw")
		if jaw_id>=0:break
	guide_glow=OmniLight3D.new()
	guide_glow.light_color=Color(.24,.56,1.)
	guide_glow.light_energy=.40
	guide_glow.omni_range=3.
	nim.add_child(guide_glow)
	_play(ka,"Kovi_Idle_Breathe")
	_play(na,"Nim_Idle_Hover")
	_planet(set_root,int(scene.planet))
	if kind=="asteroids":globe.visible=false;moon.visible=false;_field("asteroids")
	if kind=="saturn":_field("ice")
	if kind=="mars" or kind=="mercury":_dust()
	if kind in ["forest","pluto","return"]:
		beacon=factory.beacon(set_root,Vector3(4.7,factory.ground_height(4.7,-.8),-.8))
		var bm:=factory.mat(Color(.13,.74,1.,.35),0.,.4,1.5)
		bm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		beam=factory.cylinder(set_root,Vector3(4.7,6,-.8),.13,.42,12.,bm,14)
		beam.visible=false
	place_label.text=scene.title
	# Landmark names only, not a presentation slide.
	chapter_sub.text=""

func _overlay() -> void:
	var c:=CanvasLayer.new()
	add_child(c)
	var rect:=Control.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	c.add_child(rect)
	rect.scale=get_viewport().get_visible_rect().size/Vector2(960,540)
	rect.size=Vector2(960,540)
	var bar1:=ColorRect.new();bar1.color=Color.BLACK;bar1.size=Vector2(960,19);rect.add_child(bar1)
	var bar2:=ColorRect.new();bar2.color=Color.BLACK;bar2.position=Vector2(0,521);bar2.size=Vector2(960,19);rect.add_child(bar2)
	title_label=_label(rect,Vector2(34,36),Vector2(890,122),38,Color(1.,.94,.76))
	title_label.text="LES AVENTURES DE NIM\nLE PHARE DES ÉTOILES"
	place_label=_label(rect,Vector2(40,442),Vector2(875,46),24,Color(.92,.97,1.))
	chapter_sub=_label(rect,Vector2(40,486),Vector2(870,28),12,Color(.78,.87,.94))
	end_label=_label(rect,Vector2(20,68),Vector2(920,115),37,Color(1,.95,.8))
	end_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	end_label.text="FIN\nÀ bientôt, explorateurs !"
	fade=ColorRect.new();fade.color=Color.BLACK;fade.size=Vector2(960,540);rect.add_child(fade)

func _label(parent:Control,p:Vector2,s:Vector2,fs:int,col:Color)->Label:
	var l:=Label.new()
	l.position=p;l.size=s
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",col)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.92))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	parent.add_child(l)
	return l

func _camera(p:Vector3,target:Vector3,fov:float)->void:
	camera.position=p
	camera.fov=fov
	if p.distance_to(target)>.05:camera.look_at(target,Vector3.UP)

func _show_surface(on:bool)->void:
	if is_instance_valid(terrain):terrain.visible=on
	cockpit.visible=false
	kovi.visible=true;nim.visible=true
	ship.visible=true
	if is_instance_valid(hazard):hazard.visible=false
	if is_instance_valid(beacon):beacon.visible=on

func _ground_action(local:float,d:float,kind:String)->void:
	_show_surface(true)
	var progress:=clampf(local/d,0.,1.)
	var s:=0 if progress<.30 else (1 if progress<.68 else 2)
	var walking:=true
	var x:=lerpf(-9.,4.7,clampf(progress/.74,0,1))
	var z:=1.0+sin(local*.27)*.35
	if kind=="return":x=lerpf(7.,4.7,clampf((local-8.)/9.,0.,1.));z=lerpf(1.,-.1,progress);walking=local>8 and local<17.
	elif kind=="forest":x=lerpf(-10.,7.,clampf(progress/.94,0.,1.))
	else:walking=progress<.68
	var h:=factory.ground_height(x,z)
	var jump:=0.
	if kind=="moon":
		jump=maxf(0.,sin(local*1.72))*1.36 if walking else 0.
		_play(ka,"Kovi_Jump" if walking else "Kovi_Celebrate")
	elif kind=="forest":
		_play(ka,"Kovi_Run" if progress<.83 else "Kovi_Enter_Wagon")
	elif kind=="return":
		_play(ka,"Kovi_Walk" if walking else ("Kovi_Celebrate" if local>18 else "Kovi_Idle_Look_Around"))
	else:
		_play(ka,"Kovi_Run" if walking else "Kovi_Interact")
	kovi.position=Vector3(x,h+jump+.03,z)
	kovi.rotation=Vector3(0.,PI*.46 if walking else .12+sin(local*.9)*.13,0.)
	if kind=="return":kovi.rotation.y=-PI*.46 if walking else .16
	var nimx:=x+1.6+sin(local*1.75)*.6
	if kind=="pluto":nimx=lerpf(x+1.4,4.7,clampf((progress-.55)*3,0.,1.))
	nim.position=Vector3(nimx,factory.ground_height(nimx,z)+1.55+sin(local*3.)*.28,z-.72+cos(local*1.1)*.52)
	nim.rotation=Vector3(sin(local*1.5)*.11,.75+sin(local*1.2)*.40,cos(local*2.)*.10)
	_play(na,"Nim_Fly_Forward" if walking else ("Nim_Light_Pulse" if kind=="pluto" or kind=="return" else "Nim_Inspect"))
	var ship_x:=7. if kind in ["forest","return"] else -8.
	var ship_h:=factory.ground_height(ship_x,0.)+1.15
	ship.position=Vector3(ship_x,ship_h,-.3)
	ship.rotation=Vector3(0.,-.25,0.)
	ship.scale=Vector3.ONE*.85
	if kind=="return" and local<8:
		var descend:=clampf(local/7.6,0.,1.)
		ship.position=Vector3(lerpf(16.,7.,descend),ship_h+12.*pow(1.-descend,1.9),lerpf(-12.,-.3,descend))
		ship.rotation=Vector3(.18*(1.-descend),-.72+.47*descend,.08*sin(local))
		kovi.visible=false;nim.visible=false
	if kind=="return" and local>=8:kovi.visible=true;nim.visible=true
	for n in ship.get_children():
		if str(n.name).begins_with("Thruster"):n.visible=kind=="return" and local<7.9
	globe.visible=kind in ["mercury","moon","mars","pluto"]
	globe.position=Vector3(8.5,12.7,-43)
	globe.scale=Vector3.ONE*(5.2 if kind=="moon" else 4.1)
	if kind=="moon":
		planet_mat.set_shader_parameter("surface_tex",textures[3])
	elif kind=="mercury":
		planet_mat.set_shader_parameter("surface_tex",textures[0])
		planet_mat.set_shader_parameter("glow",.70)
	elif kind=="mars":planet_mat.set_shader_parameter("surface_tex",textures[3]);globe.scale=Vector3.ONE*2.3
	elif kind=="pluto":planet_mat.set_shader_parameter("surface_tex",textures[8]);globe.scale=Vector3.ONE*2.8
	moon.visible=false
	if is_instance_valid(beacon):
		var crystal=beacon.get_node("Crystal") as MeshInstance3D
		crystal.rotation.y=local*.8
		crystal.scale=Vector3(.42,.58,.42)*(1.+sin(local*4.)*.07)
		if is_instance_valid(beam):beam.visible=kind=="return" and local>16.
		if kind=="pluto" and progress>.68:
			beacon.position=Vector3(4.7,factory.ground_height(4.7,-.8)+.3+sin(local*2.)*.18,-.8)
	for i in range(dust.size()):
		var p:Node3D=dust[i]
		var f:=fposmod(local*.78+i*.25,1.)
		p.position=Vector3(x-1.6-f*3.+sin(i)*.45,h+.12+f*.42,z+cos(i*3.)*.8)
		p.scale=Vector3.ONE*(.08+f*.14)
	if kind=="return" and local<8:
		_camera(ship.position+Vector3(-8.5,4.6,10.5),ship.position+Vector3(.4,.1,0),47.)
	elif s==0:
		_camera(Vector3(x-4.,h+3.4,z+7.7),Vector3(x+1.9,h+1.1,z-.4),52.)
	elif s==1:
		_camera(Vector3(x+2.6,h+1.8,z+4.0),Vector3(x+.3,h+1.25,z-.15),49.)
	else:
		_camera(Vector3(x-2.6+sin(local*.26)*1.5,h+2.5,z+4.8),Vector3(x+.5,h+1.1,z-.1),45.)
	if kind=="forest" and progress>.68:
		_camera(Vector3(8.,4.8,11.),Vector3(4.2,1.5,0),52.)
	if kind=="return" and local>18:
		_camera(Vector3(7.+sin(local*.14)*2.,3.7,7.),Vector3(4.7,1.8,-.4),52.)

func _cockpit_view(local:float,kind:String)->void:
	cockpit.visible=true
	ship.visible=false
	if is_instance_valid(terrain):terrain.visible=false
	if is_instance_valid(hazard):hazard.visible=false
	if is_instance_valid(beacon):beacon.visible=false
	kovi.visible=true;nim.visible=true
	cockpit.position=Vector3.ZERO
	var jitter:=sin(local*9.)*.045 if kind in ["asteroids","venus","sun","neptune","saturn"] else sin(local*2.1)*.018
	kovi.position=Vector3(-1.08,.40+jitter,-.22)
	kovi.rotation=Vector3(0.,-.04+sin(local*.9)*.06,0.)
	_play(ka,"Kovi_Drive_Wagon")
	nim.position=Vector3(1.06,1.20+sin(local*2.8)*.16,-.16)
	nim.rotation=Vector3(jitter,.10+sin(local*1.1)*.2,jitter)
	_play(na,"Nim_Warn" if kind in ["asteroids","sun","venus"] else "Nim_Curious")
	globe.visible=kind!="asteroids"
	globe.position=Vector3(4.0,3.8,-16.)
	globe.scale=Vector3.ONE*(5.8 if kind=="saturn" else 7.)
	moon.visible=false
	var shake:=.10 if kind in ["asteroids","venus","neptune"] else .025
	_camera(Vector3(sin(local*.4)*.68+jitter,1.85+cos(local*.7)*.10,4.35+sin(local*.31)*.17),Vector3(.03,1.30+jitter,0.),55.)
	camera.rotation.z=sin(local*7.)*shake

func _space_action(local:float,d:float,kind:String)->void:
	var p:=clampf(local/d,0.,1.)
	var shot_no:=0 if p<.31 else (1 if p<.64 else 2)
	if kind=="asteroids":shot_no=0 if p<.20 else (1 if p<.40 else (2 if p<.70 else 3))
	if shot_no==1 or (shot_no==3 and kind=="asteroids"):
		_cockpit_view(local,kind)
		return
	cockpit.visible=false
	kovi.visible=false;nim.visible=false
	if is_instance_valid(terrain):terrain.visible=false
	if is_instance_valid(beacon):beacon.visible=false
	ship.visible=true
	ship.scale=Vector3.ONE*.83
	var maneuver:=sin(local*.72)
	var intense:=kind in ["sun","asteroids","neptune","venus","saturn"]
	var bank:=maneuver*(.44 if intense else .16)
	ship.position=Vector3(lerpf(-5.8,5.8,p)+sin(local*.55)*(.95 if intense else .35),1.2+sin(local*.67)*(.95 if intense else .35),2.1-p*8.2)
	ship.rotation=Vector3(.06+cos(local*.45)*.13,1.14+sin(local*.24)*.29,bank)
	for n in ship.get_children():
		if str(n.name).begins_with("Thruster"):
			n.visible=true
			n.scale.y=1.1+sin(local*17.)*.18
	globe.visible=kind!="asteroids"
	var planet_size:float={"sun":10.4,"venus":8.3,"jupiter":12.5,"saturn":7.8,"uranus":8.,"neptune":9.2,"launch":8.5}.get(kind,8.)
	globe.scale=Vector3.ONE*planet_size
	globe.position=Vector3(4.6+sin(local*.08)*3.,4.5,-25.+(p*4.8 if shot_no==2 else 0.))
	if kind=="saturn":globe.position=Vector3(6.,4.1,-31.)
	if kind=="launch":globe.position=Vector3(-3.2,-4.1,-24.);globe.scale=Vector3.ONE*14.
	moon.visible=kind in ["jupiter","saturn","neptune","launch"]
	moon.position=globe.position+Vector3(cos(local*.29)*14.,sin(local*.31)*3.+2.,sin(local*.29)*5.)
	if is_instance_valid(hazard):
		hazard.visible=true
		hazard.rotation.y=local*.028
		hazard.position=Vector3(0,0,local*.46-5)
		for j in range(4):
			var rock=hazard.get_node("Rock_%d"%j) as Node3D
			var a:=fposmod(local*.22+j*.21,1.)
			rock.position=Vector3(((-1. if j%2==0 else 1.)*(2.5+sin(a*TAU)*1.1)),.15+cos(a*TAU)*1.1,-24.+a*38.)
			rock.rotation=Vector3(local*.42+j,local*.57,local*.19)
	if shot_no==0:
		_camera(ship.position+Vector3(7.5,3.8,10.4),ship.position+Vector3(1.9,.45,-4.8),55.)
	else:
		var angle:=p*2.6+float(current)*.41
		var off:=Vector3(cos(angle)*10.,3.2+sin(angle)*1.8,10.+sin(angle)*3.)
		_camera(ship.position+off,ship.position.lerp(globe.position,.15) if kind!="asteroids" else ship.position+Vector3(.3,0.,-2.),53.)
	if intense:
		camera.rotation.z+=sin(local*5.7)*.030
	if kind=="saturn" and shot_no==2:
		_camera(ship.position+Vector3(5.5,3.1,10.5),globe.position.lerp(ship.position,.74),61.)

func _launch(local:float,d:float)->void:
	if local<8.5:
		_show_surface(true)
		environment.sky=ground_sky;stars.visible=false
		kovi.visible=false;nim.visible=false
		var f:=clampf(local/8.5,0.,1.)
		var h:=factory.ground_height(7,0)+1.15
		ship.position=Vector3(7.-2.*f,h+20.*pow(f,1.9),-1.-9.*f)
		ship.rotation=Vector3(-.25*f,-.2,-.18*f)
		ship.scale=Vector3.ONE*.85
		globe.visible=false;moon.visible=false
		for n in ship.get_children():
			if str(n.name).begins_with("Thruster"):n.visible=true;n.scale.y=1.1+sin(local*18)*.22
		_camera(Vector3(15.-f*2.,3.+f*12.,10.-f*2.),ship.position+Vector3(0.,1.1,0),49.)
	else:
		environment.sky=space_sky;stars.visible=true
		_space_action(local-8.5,d-8.5,"launch")

func _lip() -> void:
	if not is_instance_valid(jaw) or jaw_id<0 or not kovi.visible:return
	if current_speaker=="Kovi":
		var mouth:=.035+.19*absf(sin(t*22.4))*absf(sin(t*8.1))
		jaw.set_bone_pose_rotation(jaw_id,jaw.get_bone_pose_rotation(jaw_id)*Quaternion(Vector3.RIGHT,mouth))
	if is_instance_valid(guide_glow):
		guide_glow.light_energy=.52+.19*sin(t*16.) if current_speaker=="Nim" else .34

func _update(time:float)->void:
	var idx:=chapters.size()-1
	for i in range(chapters.size()):
		if time<float(chapters[i].end):idx=i;break
	if idx!=current:_setup(idx)
	var local:=maxf(time-float(scene.start),0.)
	var d:float=float(scene.end)-float(scene.start)
	var kind:String=scene.kind
	current_speaker=""
	for line in scene.lines:
		if time>=float(line[0]) and time<float(line[1]):current_speaker=line[2];break
	if kind=="launch":_launch(local,d)
	elif kind in ["forest","mercury","moon","mars","pluto","return"]:_ground_action(local,d,kind)
	else:_space_action(local,d,kind)
	if is_instance_valid(planet_mesh):planet_mesh.rotation.y=time*.095
	title_label.visible=idx==0 and local<4.6
	place_label.visible=idx!=0 and local<3.6
	end_label.visible=kind=="return" and local>21.
	if end_label.visible:place_label.visible=false
	var edge:=minf(local,d-local)
	fade.color=Color(0,0,0,clampf(1.-edge/.33,0.,1.))
	call_deferred("_lip")

func _process(delta:float)->void:
	if qa:
		if qa_pending:return
		qa_pending=true
		_update(t)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://render/qa_%03d.png"%int(t))
		qa_i+=1
		if qa_i>=qa_times.size():get_tree().quit();return
		t=qa_times[qa_i]
		qa_pending=false
		return
	_update(t)
	t+=delta
	if t>=end_at:
		print("NIM_V2_COMPLETE ",t)
		get_tree().quit()
