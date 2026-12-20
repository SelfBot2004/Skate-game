"""Author a disposable J19 telemetry runner from the tracked stock seam gate."""
from pathlib import Path

source=Path("tests/j19_three_arm_stock_crossing.gd")
out=Path("tests/j19_three_arm_focus.gd")


def once(a,b):
    global text
    if text.count(a)!=1:
        raise ValueError("Unexpected baseline runner source: "+a)
    text=text.replace(a,b,1)


text=source.read_text()
once("lateral:float)->Dictionary:", "lateral:float,force:bool)->Dictionary:")
once("var r:=Rider.new()", """var r:CharacterBody3D=Rider.new() if not force else load("res://tests/diagnostics/e03_normal_load_candidate.gd").new()""")
once("var owners:={}", "var owners:={}\n\tvar solver_events:Array[Dictionary]=[]")
p="\t\tawait physics_frame\n\t\tawait process_frame\n\t\tp=r.global_position"
once(p, """		var incoming:=r.velocity
		var floor_before:=r.is_on_floor()
		var normal_before:=r.get_floor_normal() if floor_before else Vector3.ZERO
		await physics_frame
		await process_frame
		p=r.global_position""")
once("""		for j in r.get_slide_collision_count():
			var collision:=r.get_slide_collision(j)
			if collision.get_normal().y<.70:wrong_side+=1
""","""		var slides:Array=[]
		for j in r.get_slide_collision_count():
			var collision:=r.get_slide_collision(j)
			var norm:=collision.get_normal()
			var at:=collision.get_position()
			var owner:=collision.get_collider() as Node
			slides.append({"owner":label(owner) if owner!=null else "unknown",
				"normal":[norm.x,norm.y,norm.z],"position":[at.x,at.y,at.z],
				"angle_from_up_deg":rad_to_deg(acos(clampf(norm.y,-1.,1.)))})
			if norm.y<.70:wrong_side+=1
		var has_side:=slides.any(func(item):return item.normal[1]<.70)
		if not r.is_on_floor() or has_side:
			var now:=r.velocity
			var g:Vector3=floor_hit.get("normal",Vector3.ZERO)
			solver_events.append({"tick":tick,"since_seam_m":distance,"world":[p.x,p.y,p.z],
				"floor_before":floor_before,"floor_after":r.is_on_floor(),"prior_normal":[normal_before.x,normal_before.y,normal_before.z],
				"in_velocity":[incoming.x,incoming.y,incoming.z],"out_velocity":[now.x,now.y,now.z],
				"ray_normal":[g.x,g.y,g.z],"ray_face_index":floor_hit.get("face_index",-1),
				"slides":slides})
""")
once('"settled_start":settled,','"force_trial":force,"solver_events":solver_events,"settled_start":settled,')
a=text.index("\tfor arm:String in ARMS:")
b=text.index('\tprint("J19_THREE_ARM_STOCK ',a)
text=text[:a]+'''	for arm:String in ["east","south"]:
		for force:bool in [false,true]:
			for offset:float in [-.015,0.,.015]:
				var a:=await one(terrain,arm,-1.,offset,force)
				results.append(a)
				reached+=int(a.get("crossed",false))
				strict+=int(a.strict)
		print("J19_STOCK_PHASE completed focus "+arm)
'''+text[b:]
text=text.replace("J19_THREE_ARM_STOCK ","J19_FOCUS_TELEMETRY ").replace("strict!=18 or stops!=30","strict!=12 or stops!=30")
if out.exists():
    raise ValueError("Do not replace a pre-existing focus script; use a clean disposable checkout")
out.write_text(text)
