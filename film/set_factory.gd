extends RefCounted
## Original cinematic set geometry and spacecraft. Character meshes are the authentic WAGORA GLBs.
var rng:=RandomNumberGenerator.new()
var noise:=FastNoiseLite.new()
var ground_kind:="forest"

func _init() -> void:
	rng.seed=7391
	noise.seed=419
	noise.frequency=.088
	noise.fractal_octaves=3

func mat(c:Color,metal:float=0.,rough:float=.65,emission:float=0.) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=metal
	m.roughness=rough
	if emission>0:
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=emission
	return m

func mesh(parent:Node3D,geom:Mesh,m:Material,p:Vector3=Vector3.ZERO,scale:Vector3=Vector3.ONE) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=geom
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position=p
	n.scale=scale
	return n

func box(parent:Node3D,p:Vector3,s:Vector3,m:Material) -> MeshInstance3D:
	var g:=BoxMesh.new()
	g.size=s
	return mesh(parent,g,m,p)

func sphere(parent:Node3D,p:Vector3,s:Vector3,m:Material,detail:int=22) -> MeshInstance3D:
	var g:=SphereMesh.new()
	g.radius=1.
	g.height=2.
	g.radial_segments=detail
	g.rings=mini(detail,16)
	return mesh(parent,g,m,p,s)

func cylinder(parent:Node3D,p:Vector3,r1:float,r2:float,h:float,m:Material,segments:int=24) -> MeshInstance3D:
	var g:=CylinderMesh.new()
	g.top_radius=r1
	g.bottom_radius=r2
	g.height=h
	g.radial_segments=segments
	return mesh(parent,g,m,p)

func loft(parent:Node3D,rings:Array,m:Material,segments:int=30) -> MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size()-1):
		var a:Vector3=rings[i]
		var b:Vector3=rings[i+1]
		for j in range(segments):
			var t:=float(j)*TAU/segments
			var nt:=float(j+1)*TAU/segments
			var p:=Vector3(cos(t)*a.x,sin(t)*a.y,a.z)
			var q:=Vector3(cos(nt)*a.x,sin(nt)*a.y,a.z)
			var r:=Vector3(cos(t)*b.x,sin(t)*b.y,b.z)
			var s:=Vector3(cos(nt)*b.x,sin(nt)*b.y,b.z)
			for v in [p,r,q,q,r,s]:
				st.add_vertex(v)
	st.generate_normals()
	var g:=st.commit()
	return mesh(parent,g,m)

func wing(parent:Node3D,side:float,m:Material) -> MeshInstance3D:
	var verts:=PackedVector3Array([
		Vector3(.72*side,-.06,1.05),Vector3(3.2*side,-.10,-1.62),Vector3(2.42*side,-.10,-2.16),Vector3(.68*side,-.06,-2.05),
		Vector3(.72*side,.17,1.05),Vector3(3.2*side,.13,-1.62),Vector3(2.42*side,.13,-2.16),Vector3(.68*side,.17,-2.05)])
	var ids:=[0,2,1,0,3,2,4,5,6,4,6,7,0,1,5,0,5,4,1,2,6,1,6,5,2,3,7,2,7,6,3,0,4,3,4,7]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ids:st.add_vertex(verts[i])
	st.generate_normals()
	var g:=st.commit()
	return mesh(parent,g,m)

func spacecraft(parent:Node3D) -> Node3D:
	var ship:=Node3D.new()
	ship.name="Astra_Wagora"
	parent.add_child(ship)
	var white:=mat(Color(.81,.87,.91),.54,.32)
	white.cull_mode=BaseMaterial3D.CULL_DISABLED
	var deep:=mat(Color(.055,.105,.19),.68,.28)
	var gold:=mat(Color(.95,.49,.10),.42,.34)
	var blue:=mat(Color(.06,.68,.94),.25,.24,1.6)
	var flame:=mat(Color(.23,.72,1.0),0.,.28,3.8)
	var glass:=mat(Color(.035,.18,.27),.72,.10)
	var hull:=[Vector3(.02,.02,-3.0),Vector3(.66,.57,-2.82),Vector3(1.02,.85,-1.6),Vector3(1.08,.88,.25),Vector3(.83,.60,1.66),Vector3(.45,.34,2.38),Vector3(.026,.026,3.12)]
	loft(ship,hull,white)
	for side in [-1.,1.]:
		wing(ship,side,deep)
		var bar:=box(ship,Vector3(1.65*side,.16,-1.62),Vector3(1.7,.12,.27),gold)
		bar.rotation.y=side*.19
		if side < 0: sphere(ship,Vector3(.0,.54,1.0),Vector3(.74,.59,1.15),glass,26)
		var eng:=cylinder(ship,Vector3(1.12*side,-.18,-1.92),.42,.51,1.70,deep)
		eng.rotation.x=PI/2
		var rim:=cylinder(ship,Vector3(1.12*side,-.18,-2.81),.47,.47,.16,gold)
		rim.rotation.x=PI/2
		var gl:=cylinder(ship,Vector3(1.12*side,-.18,-2.92),.32,.32,.12,blue)
		gl.rotation.x=PI/2
		var thrust:=cylinder(ship,Vector3(1.12*side,-.18,-3.55),.14,.33,1.2,flame)
		thrust.rotation.x=-PI/2
		thrust.name="Thruster_%s"%side
		sphere(ship,Vector3(2.82*side,.08,-1.63),Vector3(.09,.06,.12),blue,12)
		var fin:=box(ship,Vector3(side*.65,.75,-2.13),Vector3(.15,1.04,.78),deep)
		fin.rotation.z=side*-.20
		fin.rotation.x=-.26
		cylinder(ship,Vector3(side*.68,-.70,-.83),.09,.09,.65,deep,12)
		box(ship,Vector3(side*.7,-.99,-.86),Vector3(.44,.12,1.06),deep)
	for z in [-1.4,-.8,-.25]:
		box(ship,Vector3(0,.84,z),Vector3(.66,.045,.11),gold)
	box(ship,Vector3(0,-.58,1.26),Vector3(.56,.07,.63),blue)
	return ship

func cockpit(parent:Node3D) -> Node3D:
	var room:=Node3D.new()
	room.name="Cockpit"
	parent.add_child(room)
	var shell:=mat(Color(.075,.12,.20),.45,.42)
	var seat:=mat(Color(.18,.29,.45),.15,.42)
	var trim:=mat(Color(.31,.44,.53),.52,.38)
	var screen:=mat(Color(.06,.58,.84),.1,.38,1.55)
	var amber:=mat(Color(.95,.48,.12),.04,.55,.72)
	box(room,Vector3(0,-.22,.15),Vector3(5.3,.44,5.7),shell)
	box(room,Vector3(-2.51,.65,.0),Vector3(.22,1.6,5.3),shell)
	box(room,Vector3(2.51,.65,0),Vector3(.22,1.6,5.3),shell)
	box(room,Vector3(0,2.82,-.6),Vector3(5.1,.18,4.0),shell)
	box(room,Vector3(0,.12,-2.7),Vector3(5.2,.72,.26),trim)
	for sx in [-1.,1.]:
		box(room,Vector3(sx*2.35,1.78,-2.38),Vector3(.16,2.2,.22),trim)
		var rib:=box(room,Vector3(sx*1.72,2.42,-2.40),Vector3(.14,1.72,.19),trim)
		rib.rotation.z=sx*.56
		box(room,Vector3(sx*2.30,.64,.0),Vector3(.06,.08,4.35),screen)
		box(room,Vector3(sx*1.08,.26,-.38),Vector3(.89,.30,.90),seat)
		box(room,Vector3(sx*1.08,.86,-.82),Vector3(.89,1.25,.18),seat)
		box(room,Vector3(sx*1.08,1.56,-.82),Vector3(.63,.24,.21),trim)
		var board:=box(room,Vector3(sx*1.1,.69,1.02),Vector3(1.56,.23,.61),trim)
		board.rotation.x=-.14
		for i in range(5):
			var xx:float=sx*1.1-.58+i*.29
			box(room,Vector3(xx,.83,1.06),Vector3(.22,.038,.27),screen if i!=3 else amber)
		cylinder(room,Vector3(sx*1.1,.84,1.6),.07,.08,.23,shell,12)
		sphere(room,Vector3(sx*1.1,.96,1.6),Vector3(.13,.12,.13),amber,12)
	return room

func ground_height(x:float,z:float) -> float:
	var a:=noise.get_noise_2d(x,z)
	var h:=a*.77
	if ground_kind=="forest" or ground_kind=="return" or ground_kind=="launch":
		h=a*.57+maxf(absf(x)-13.,0.)*.13
	elif ground_kind=="moon" or ground_kind=="mercury":
		h=a*1.1+maxf(absf(z)-12.,0.)*.11
	elif ground_kind=="mars":
		h=a*.88+pow(maxf(absf(z)-13.,0.),1.2)*.10
	elif ground_kind=="pluto":
		h=a*.63+maxf(absf(x)-12.,0.)*.18
	return h

func terrain(parent:Node3D,kind:String) -> Node3D:
	ground_kind=kind
	var land:=Node3D.new()
	parent.add_child(land)
	var cols:Dictionary={"forest":[Color(.16,.29,.12),Color(.35,.48,.17)],"return":[Color(.17,.30,.12),Color(.40,.50,.15)],"launch":[Color(.15,.26,.12),Color(.38,.47,.18)],"mercury":[Color(.21,.21,.23),Color(.58,.52,.45)],"moon":[Color(.25,.25,.27),Color(.63,.62,.58)],"mars":[Color(.32,.11,.065),Color(.82,.43,.21)],"pluto":[Color(.32,.39,.45),Color(.76,.79,.78)]}
	var palette:Array=cols.get(kind,[Color(.2,.2,.3),Color(.5,.4,.4)])
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N:=66
	var step:=1.3
	for z in range(N-1):
		for x in range(N-1):
			for uv in [Vector2(x,z),Vector2(x,z+1),Vector2(x+1,z),Vector2(x+1,z),Vector2(x,z+1),Vector2(x+1,z+1)]:
				var xx:float=(uv.x-N/2.)*step
				var zz:float=(uv.y-N/2.)*step
				var h:=ground_height(xx,zz)
				var grad:=Vector3(ground_height(xx-.08,zz)-ground_height(xx+.08,zz),.16,ground_height(xx,zz-.08)-ground_height(xx,zz+.08)).normalized()
				var t:=clampf(.50+noise.get_noise_2d(xx*2.3+40.,zz*2.3)*.65,0.,1.)
				st.set_color(palette[0].lerp(palette[1],t))
				st.set_normal(grad)
				st.add_vertex(Vector3(xx,h,zz))
	var m:=mat(Color.WHITE,0.,.91)
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh(land,st.commit(),m)
	var rockmat:=mat(palette[0].lerp(palette[1],.46),0.,.98)
	var rockgeo:=SphereMesh.new()
	rockgeo.radius=1.
	rockgeo.height=2.
	rockgeo.radial_segments=10
	rockgeo.rings=6
	rockgeo.material=rockmat
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=rockgeo
	multi.instance_count=180
	for i in range(multi.instance_count):
		var xx:=rng.randf_range(-32,32)
		var zz:=rng.randf_range(-32,32)
		var s:=rng.randf_range(.15,1.15)
		if absf(zz)<3.2 and absf(xx)<15: zz+=5.5
		var base:=Basis.from_euler(Vector3(rng.randf()*TAU,rng.randf()*TAU,rng.randf()*TAU)).scaled(Vector3(s,s*.48,s*.78))
		multi.set_instance_transform(i,Transform3D(base,Vector3(xx,ground_height(xx,zz)+.10*s,zz)))
	var rocks:=MultiMeshInstance3D.new()
	rocks.multimesh=multi
	rocks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(rocks)
	for i in range(20):
		var angle:=float(i)*TAU/20.
		var r:=rng.randf_range(31,43)
		var xx:=cos(angle)*r
		var zz:=sin(angle)*r
		var s:=rng.randf_range(3.,7.5)
		var peak:=cylinder(land,Vector3(xx,ground_height(xx,zz)+s*.45,zz),rng.randf_range(.1,s*.30),s,s*rng.randf_range(1.3,2.3),rockmat,8)
		peak.rotation.z=rng.randf_range(-.24,.24)
	if kind in ["forest","return","launch"]:
		var trunk:=mat(Color(.22,.13,.06),0.,.92)
		var canopy1:=mat(Color(.075,.25,.095),0.,.82)
		var canopy2:=mat(Color(.16,.39,.15),0.,.86)
		for i in range(43):
			var xx:=rng.randf_range(-28,28)
			var zz:=rng.randf_range(-29,-4.8)
			if absf(xx)<5. and zz>-9.:continue
			var h:=rng.randf_range(2.5,6.0)
			var yy:=ground_height(xx,zz)
			cylinder(land,Vector3(xx,yy+h*.34,zz),h*.052,h*.078,h*.68,trunk,9)
			for j in range(3):
				cylinder(land,Vector3(xx,yy+h*(.51+j*.21),zz),.06,h*(.27-j*.052),h*.62,canopy1 if j%2==0 else canopy2,10)
		var padmat:=mat(Color(.11,.18,.21),.55,.50)
		var padlight:=mat(Color(.12,.72,.92),.15,.45,1.6)
		var pad_y:=ground_height(7,0)
		cylinder(land,Vector3(7,pad_y+.04,0),4.4,4.7,.22,padmat,48)
		for j in range(16):
			var a:=float(j)*TAU/16
			box(land,Vector3(7+cos(a)*4.19,pad_y+.18,sin(a)*4.19),Vector3(.28,.11,.28),padlight)
	return land

func beacon(parent:Node3D,p:Vector3) -> Node3D:
	var b:=Node3D.new()
	b.name="Wagora_Beacon"
	parent.add_child(b)
	b.position=p
	var base:=mat(Color(.09,.17,.22),.7,.34)
	var brass:=mat(Color(.87,.49,.10),.52,.28)
	var glow:=mat(Color(.10,.85,1.),.05,.25,2.4)
	cylinder(b,Vector3(0,.09,0),.40,.53,.18,base,24)
	cylinder(b,Vector3(0,.55,0),.24,.34,.86,brass,24)
	var crystal:=sphere(b,Vector3(0,1.15,0),Vector3(.42,.58,.42),glow,12)
	crystal.name="Crystal"
	var ringgeo:=TorusMesh.new()
	ringgeo.inner_radius=.46
	ringgeo.outer_radius=.56
	ringgeo.rings=24
	ringgeo.ring_segments=10
	var ring:=mesh(b,ringgeo,glow,Vector3(0,1.05,0))
	ring.rotation.z=.38
	ring.name="BeaconRing"
	return b
