extends "res://characters/LinkedSkin.gd"

var action := 1.0

func _process(delta):
	if not is_visible_in_tree(): return
	var actor = get_parent()
	var run: float = actor.sprint
	var stride: float = sin(actor.gait)*actor.moving
	var lift: float = cos(actor.gait)*actor.moving
	var idle: float = sin(actor.breath)*(1.0-actor.moving)
	var chest := Vector3(.055+.24*run+.025*idle,.13*stride+.055*idle,.045*lift)
	var left := Vector3(.13-.42*stride,.08,.13+.05*idle)
	var right := Vector3(-.16+.42*stride,-.12,-.14-.05*idle)
	var slot := floori(action*.5)-1
	var t := fposmod(action,2.0)
	var load_up := smoothstep(0,.48,t)*(1.0-smoothstep(.48,.68,t))
	var hit := smoothstep(.48,.68,t)*(1.0-smoothstep(.7,1,t))
	var pulse := sin(PI*t)
	var eye := 1.0
	match slot:
		0: # Slash
			chest.y += -.93*load_up+.98*hit
			left += Vector3(-2.46,.35,1.02)*load_up+Vector3(-1.38,-1.04,-.45)*hit
			right.x += .65*hit
		1: # Mass Infection
			chest += Vector3(-.24,-.7,.14)*load_up+Vector3(.42,.86,-.12)*hit
			left += Vector3(-2.82,.34,.44)*load_up+Vector3(-1.05,-.69,.38)*hit
			right += Vector3(-2.52,-.28,-.54)*load_up+Vector3(-1.11,.65,-.42)*hit
		2: # Entanglement
			chest.y += -.84*load_up+.72*hit
			right += Vector3(.81,-.4,-.83)*load_up+Vector3(-1.66,.24,.04)*hit
			left += Vector3(-.96,-.3,.57)*load_up
		4: # Raise a minion
			chest.x += .48*load_up-.23*hit
			left += Vector3(-1.93,0,.78)*pulse
			right += Vector3(-2.23,0,-.8)*hit
			eye += 1.4*pulse
		5: # Unstable Eye
			left += Vector3(-2.24,-.4,-.55)*pulse
			chest.z -= .18*pulse
			eye += 2.15*pulse
		6: # Close-range finishing stroke
			chest += Vector3(-.19,-.89,.22)*load_up+Vector3(.59,.83,0)*hit
			left += Vector3(-2.94,0,.42)*load_up+Vector3(-.9,-.35,.1)*hit
			right += Vector3(-1.78,0,-.41)*pulse
			eye += hit
	# Carry the blades behind the hands, easing back into the original combat grip.
	var carry := 1.0
	if slot >= 0:
		carry = 1.0-smoothstep(0,.29,t)+smoothstep(.77,1,t)
	var pump := sin(actor.gait-.3)*float(actor.moving)*lerpf(.29,.79,run)
	left = left.lerp(Vector3(.035-pump-.27*run+.035*idle,.04,-.065),carry)
	right = right.lerp(Vector3(.035+pump-.27*run-.035*idle,-.04,.065),carry)
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var pitch := left.x if i==0 else right.x
		var grip := Basis(Vector3.RIGHT,-pitch-chest.x+.055*idle)
		grip *= Basis(Vector3.UP,side*(PI-.09))*Basis(Vector3.RIGHT,-.025)
		var attack := Basis(Vector3.RIGHT,.65)*Basis(Vector3.UP,side*.46)
		sword_grips[i].basis = Basis.IDENTITY.slerp(grip*attack.inverse(),carry)
		sword_grips[i].position.z = lerpf(.28,.045,carry)
	if actor.wave_left > 0:
		left = actor.limbs[3].rotation * Vector3(-1,-1,1)
	# Pivot the upper body at the waist and keep the foot cycle independent.
	var waist := Vector3.UP*.64
	var sway := Vector3(.036*lift,.025*idle-.052*stride*stride,0)
	basis = Basis.from_euler(chest)
	position = waist+sway-basis*waist
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var hip := waist+Vector3(.16*side,.1*maxf(0,side*lift),0)
		joints[i].position = basis.inverse()*(hip+sway-position)
		joints[i].basis = basis.inverse()*Basis(Vector3.RIGHT,side*stride*lerpf(.45,.84,run))
	joints[2].rotation = left
	joints[3].rotation = right
	$EyeFlare.scale = Vector3(eye,sqrt(eye),1)
	elapsed += delta*(1.0+.45*run+1.2*hit)
	move_links()
