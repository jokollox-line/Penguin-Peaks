class_name PeakRangeTerrain extends RefCounted
## Kilometre-scale deterministic geography. Metres, not scaled-up props.
const SUMMIT_X := -2000.0
const SUMMIT_Z := -3400.0
const SUMMIT_HEIGHT := 1780.0
const RIVER_HALF_WIDTH := 140.0
# Monotone south-facing glacier with varied pitches and a gentle river runout.
# The centre is wide enough for a forgiving first descent, not a narrow slide.
const DESCENT := [
	[-5000.0,230.0],[-4600.0,550.0],[-4200.0,1000.0],[-3800.0,1570.0],
	[-3440.0,1780.0],[-3400.0,1780.0],[-3320.0,1758.0],[-3000.0,1640.0],
	[-2600.0,1440.0],[-2100.0,1260.0],[-1720.0,1000.0],[-1400.0,870.0],
	[-900.0,650.0],[-300.0,495.0],[400.0,305.0],[900.0,210.0],
	[1500.0,139.0],[2000.0,57.0],[2240.0,24.0],[2400.0,22.0],
	[2600.0,27.0],[3200.0,95.0],[4000.0,165.0],[5000.0,220.0]
]

static func river_z(x: float) -> float:
	var dx := x-SUMMIT_X
	return 2400.0+280.0*sin(dx*0.00072)+100.0*sin(dx*0.0016)

static func river_height(x: float) -> float:
	return 18.0+0.0012*(x+5000.0)

static func river_distance(x: float,z: float) -> float:
	return absf(z-river_z(x))

static func summit() -> Vector3:
	return Vector3(SUMMIT_X,SUMMIT_HEIGHT,SUMMIT_Z)

static func river_reached(p: Vector3) -> bool:
	return river_distance(p.x,p.z)<RIVER_HALF_WIDTH-30.0 and absf(p.y-river_height(p.x))<3.0

static func _descent_height(z: float) -> float:
	for i in range(DESCENT.size()-1):
		var a: Array = DESCENT[i]
		var b: Array = DESCENT[i+1]
		if z<=b[0]:
			return lerpf(a[1],b[1],clampf((z-float(a[0]))/(float(b[0])-float(a[0])),0.0,1.0))
	return DESCENT.back()[1]

static func _massif(x: float,z: float,cx: float,cz: float,rx: float,rz: float) -> float:
	return exp(-1.6*(((x-cx)/rx)**2+((z-cz)/rz)**2))

static func height(x: float,z: float) -> float:
	var river := river_z(x)
	var dist := absf(z-river)
	var low := river_height(x)+18.0+55.0*smoothstep(160.0,1500.0,dist)
	var peaks := 1450.0*_massif(x,z,2700.0,-3120.0,1400.0,1800.0)
	peaks += 980.0*_massif(x,z,800.0,-4250.0,1000.0,900.0)
	peaks += 790.0*_massif(x,z,-4300.0,-1400.0,880.0,1700.0)
	peaks += 680.0*_massif(x,z,3350.0,-250.0,1150.0,1300.0)
	peaks += 540.0*_massif(x,z,2600.0,4100.0,1550.0,950.0)
	peaks += 430.0*_massif(x,z,-3900.0,4260.0,1000.0,950.0)
	var rough := (40.0*sin(x*0.0024+z*0.0016)+22.0*sin(z*0.008-x*0.005)+9.0*sin(x*0.019+z*0.009))*smoothstep(80.0,400.0,peaks)
	var other := low+peaks+rough
	var dx := absf(x-SUMMIT_X)
	var spine := 1.0-smoothstep(360.0,1500.0,dx)
	# Broad glacial fall line with curved sidebanks and rocky shoulders.
	# Centre samples stay smooth and monotone, with no rails or artificial walls.
	var shoulder := 58.0*smoothstep(85.0,330.0,dx)*(1.0-smoothstep(330.0,840.0,dx))
	shoulder *= smoothstep(-3300.0,-2800.0,z)*(1.0-smoothstep(1650.0,2200.0,z))
	var shoulder_detail := 18.0*sin(z*0.006+x*0.004)*smoothstep(100.0,450.0,dx)
	var glacier := _descent_height(z)+shoulder+shoulder_detail+freeride_relief(x,z)
	var mountain := lerpf(other,glacier,spine)
	# Continuous frozen water surface integrated into terrain, with broad banks.
	return lerpf(river_height(x),mountain,smoothstep(RIVER_HALF_WIDTH,280.0,dist))

static func color(x: float,z: float,y: float) -> Color:
	# Warm ivory crests, cool blue slate shoulders and saturated glacier ice.
	# Broad flowing strata follow the existing mountain; this is palette only.
	var snow := Color(0.96,0.97,0.92)
	var blue_snow := Color(0.77,0.88,0.93)
	var rock := Color(0.35,0.48,0.58)
	var ice := Color(0.12,0.61,0.70)
	var fine := sin(x*0.012+z*0.007)*cos(z*0.017-x*0.011)
	var strata := sin(x*0.004-z*0.003+0.54*sin(z*0.007))
	var exposed := smoothstep(0.40,0.92,strata*0.73+fine*0.27)*smoothstep(220.0,900.0,y)
	var shade := snow.lerp(blue_snow,0.25+0.14*fine).lerp(rock,exposed*0.80)
	var distance := river_distance(x,z)
	var icy := 1.0-smoothstep(RIVER_HALF_WIDTH-35.0,RIVER_HALF_WIDTH+30.0,distance)
	var ribbon := 0.14+0.10*sin(x*0.018+z*0.009)+0.08*fine
	return shade.lerp(ice.lerp(Color(0.57,0.86,0.92),ribbon),icy)

# Off-axis terrain features preserve the original central descent.
# Smooth envelopes avoid discontinuities in streamed terrain collision.
static func freeride_relief(x: float,z: float) -> float:
	var offset := x-SUMMIT_X
	var west_line := -260.0+45.0*sin((z+2800.0)*0.004)
	var east_line := 300.0+55.0*sin((z+1900.0)*0.003)
	var west_envelope := smoothstep(-3100.0,-2800.0,z)*(1.0-smoothstep(-650.0,-250.0,z))
	var east_envelope := smoothstep(-2300.0,-1900.0,z)*(1.0-smoothstep(1200.0,1700.0,z))
	var west := exp(-pow((offset-west_line)/65.0,2.0))*west_envelope
	var east := exp(-pow((offset-east_line)/80.0,2.0))*east_envelope
	var central_guard := smoothstep(100.0,175.0,absf(offset))
	# West: a winding recessed gully. East: broad rolling freestyle terrain.
	var rollers := 13.0*sin((z+1900.0)*0.045)+5.0*sin((z+1900.0)*0.09)
	return central_guard*(-32.0*west+east*rollers+technical_relief(offset,z))

# Additional corridors are outside the central race and the first two freeride lines.
static func technical_relief(offset: float,z: float) -> float:
	var avalanche_line := -570.0+70.0*sin((z+2900.0)*0.005)
	var avalanche_window := smoothstep(-3200.0,-2800.0,z)*(1.0-smoothstep(-400.0,100.0,z))
	var avalanche_cross := (offset-avalanche_line)/95.0
	var avalanche := avalanche_window*(-48.0*exp(-avalanche_cross*avalanche_cross)+18.0*exp(-pow((absf(avalanche_cross)-1.4)/0.55,2.0)))
	var falls_line := 570.0+55.0*sin((z+1200.0)*0.003)
	var falls_cross := exp(-pow((offset-falls_line)/100.0,2.0))
	var falls := 0.0
	for lip in [-1250.0,-500.0,250.0,950.0]:
		var d := z-float(lip)
		falls += 18.0*exp(-pow((d+45.0)/55.0,2.0))-24.0*exp(-pow((d-65.0)/85.0,2.0))
	var meadow_line := 420.0+90.0*sin(z*0.002)
	var meadow_window := smoothstep(950.0,1200.0,z)*(1.0-smoothstep(1850.0,2150.0,z))
	var meadow := -9.0*exp(-pow((offset-meadow_line)/125.0,2.0))*meadow_window
	return avalanche+falls_cross*falls+meadow+specialty_relief(offset,z)

# Route metadata for discovery, map overlays and future start gates.
static func freeride_routes() -> Array[Dictionary]:
	return [
		{"id":"classic","name":"Classic Descent","difficulty":1,"offset":0.0,"start_z":-3400.0,"end_z":2240.0},
		{"id":"west_gully","name":"West Gully","difficulty":2,"offset":-260.0,"start_z":-2800.0,"end_z":-650.0},
		{"id":"freestyle_ridge","name":"Freestyle Ridge","difficulty":3,"offset":300.0,"start_z":-1900.0,"end_z":1200.0},
		{"id":"avalanche_pass","name":"Avalanche Pass","difficulty":4,"offset":-570.0,"start_z":-2800.0,"end_z":-400.0},
		{"id":"frozen_falls","name":"Frozen Falls","difficulty":4,"offset":570.0,"start_z":-1450.0,"end_z":1150.0},
		{"id":"glacier_meadows","name":"Glacier Meadows","difficulty":1,"offset":420.0,"start_z":1200.0,"end_z":1850.0},
		{"id":"halfpipe","name":"Glacier Halfpipe","difficulty":3,"offset":-820.0,"start_z":-2200.0,"end_z":-1100.0},
		{"id":"twin_peaks","name":"Twin Peaks","difficulty":4,"offset":820.0,"start_z":-2700.0,"end_z":-1400.0},
		{"id":"serpent","name":"Serpent Valley","difficulty":2,"offset":-410.0,"start_z":-100.0,"end_z":1600.0},
		{"id":"ice_canyon","name":"Ice Canyon","difficulty":4,"offset":-820.0,"start_z":-850.0,"end_z":750.0},
		{"id":"playground","name":"Penguin Playground","difficulty":1,"offset":790.0,"start_z":1200.0,"end_z":1800.0},
		{"id":"crystal_basin","name":"Crystal Basin","difficulty":2,"offset":1050.0,"start_z":-1100.0,"end_z":-500.0},
		{"id":"spine","name":"The Spine","difficulty":4,"offset":-1050.0,"start_z":-3000.0,"end_z":-1800.0},
		{"id":"express","name":"Glacier Express","difficulty":2,"offset":1050.0,"start_z":-3100.0,"end_z":-1700.0},
		{"id":"dunes","name":"Snow Dunes","difficulty":2,"offset":1050.0,"start_z":-100.0,"end_z":1000.0},
		{"id":"labyrinth","name":"The Labyrinth","difficulty":3,"offset":-1050.0,"start_z":-1200.0,"end_z":1000.0},
		{"id":"thunder","name":"Thunder Ridge","difficulty":4,"offset":-1280.0,"start_z":-2800.0,"end_z":-1300.0},
		{"id":"highway","name":"Penguin Highway","difficulty":1,"offset":1280.0,"start_z":-3000.0,"end_z":-1300.0},
		{"id":"corkscrew","name":"The Corkscrew","difficulty":3,"offset":-1280.0,"start_z":-950.0,"end_z":450.0},
		{"id":"frostbite","name":"Frostbite Valley","difficulty":4,"offset":1280.0,"start_z":-950.0,"end_z":450.0},
		{"id":"sunset","name":"Sunset Slopes","difficulty":1,"offset":-1000.0,"start_z":1300.0,"end_z":2000.0},
		{"id":"divide","name":"The Great Divide","difficulty":4,"offset":-650,"start_z":-3300,"end_z":-2850},
		{"id":"paradise","name":"Penguin Paradise","difficulty":1,"offset":650,"start_z":450,"end_z":1050},
		{"id":"blue_ice","name":"Blue Ice Run","difficulty":3,"offset":-650,"start_z":850,"end_z":1750},
		{"id":"devil","name":"Devil's Drop","difficulty":4,"offset":450,"start_z":-3100,"end_z":-2400},
		{"id":"snowpark","name":"Snowpark Valley","difficulty":2,"offset":-250,"start_z":450,"end_z":1500},
		{"id":"rollercoaster","name":"The Rollercoaster","difficulty":3,"offset":850,"start_z":-1300,"end_z":-400},
		{"id":"hidden","name":"Hidden Glacier","difficulty":3,"offset":-1250,"start_z":700,"end_z":1600},
		{"id":"aurora","name":"Aurora Ridge","difficulty":2,"offset":1250,"start_z":650,"end_z":1550},
		{"id":"finale","name":"Flightless Finale","difficulty":4,"offset":250,"start_z":1550,"end_z":2150}
	]

static func freeride_center(route_id: String,z: float) -> float:
	match route_id:
		"west_gully": return SUMMIT_X-260.0+45.0*sin((z+2800.0)*0.004)
		"freestyle_ridge": return SUMMIT_X+300.0+55.0*sin((z+1900.0)*0.003)
		"avalanche_pass": return SUMMIT_X-570.0+70.0*sin((z+2900.0)*0.005)
		"frozen_falls": return SUMMIT_X+570.0+55.0*sin((z+1200.0)*0.003)
		"glacier_meadows": return SUMMIT_X+420.0+90.0*sin(z*0.002)
		"halfpipe": return SUMMIT_X-820.0
		"twin_peaks": return SUMMIT_X+820.0
		"serpent": return SUMMIT_X-410.0+110.0*sin(z*0.006)
		"ice_canyon": return SUMMIT_X-820.0+40.0*sin(z*0.004)
		"playground": return SUMMIT_X+790.0
		"crystal_basin": return SUMMIT_X+1050.0
		"spine": return SUMMIT_X-1050.0+30.0*sin(z*0.004)
		"express": return SUMMIT_X+1050.0
		"dunes": return SUMMIT_X+1050.0
		"labyrinth": return SUMMIT_X-1050.0+65.0*sin(z*0.008)
		"thunder": return SUMMIT_X-1280.0
		"highway": return SUMMIT_X+1280.0
		"corkscrew": return SUMMIT_X-1280.0+45.0*sin(z*0.012)
		"frostbite": return SUMMIT_X+1280.0+35.0*sin(z*0.009)
		"sunset": return SUMMIT_X-1000.0
		"divide": return SUMMIT_X-650.0
		"paradise": return SUMMIT_X+650.0
		"blue_ice": return SUMMIT_X-650.0
		"devil": return SUMMIT_X+450.0
		"snowpark": return SUMMIT_X-250.0
		"rollercoaster": return SUMMIT_X+850.0
		"hidden": return SUMMIT_X-1250.0
		"aurora": return SUMMIT_X+1250.0
		"finale": return SUMMIT_X+250.0
		_: return SUMMIT_X

static func freeride_route_points(route: Dictionary,spacing: float = 25.0) -> PackedVector3Array:
	var points := PackedVector3Array()
	var start := float(route["start_z"])
	var finish := float(route["end_z"])
	var count := maxi(1,ceili((finish-start)/maxf(1.0,spacing)))
	for i in range(count+1):
		var z := lerpf(start,finish,float(i)/float(count))
		var x := freeride_center(str(route["id"]),z)
		points.append(Vector3(x,height(x,z),z))
	return points

static func _route_window(z: float,start: float,finish: float) -> float:
	return smoothstep(start-180.0,start,z)*(1.0-smoothstep(finish,finish+180.0,z))

static func specialty_relief(offset: float,z: float) -> float:
	var pipe_cross := (offset+820.0)/90.0
	var pipe := (-42.0*exp(-pipe_cross*pipe_cross)+28.0*exp(-pow((absf(pipe_cross)-1.0)/0.38,2.0)))*_route_window(z,-2200.0,-1100.0)
	var twin := (38.0*exp(-pow((z+2350.0)/150.0,2.0))+42.0*exp(-pow((z+1750.0)/150.0,2.0))-16.0*exp(-pow((z+2050.0)/120.0,2.0)))*exp(-pow((offset-820.0)/120.0,2.0))*_route_window(z,-2700.0,-1400.0)
	var serpent_cross := (offset+410.0-110.0*sin(z*0.006))/85.0
	var serpent := -24.0*exp(-serpent_cross*serpent_cross)*_route_window(z,-100.0,1600.0)
	var canyon_cross := (offset+820.0-40.0*sin(z*0.004))/65.0
	var canyon := (-52.0*exp(-canyon_cross*canyon_cross)+20.0*exp(-pow((absf(canyon_cross)-1.3)/0.5,2.0)))*_route_window(z,-850.0,750.0)
	var playground := (6.0*sin(z*0.045)+3.0*sin(z*0.075))*exp(-pow((offset-790.0)/130.0,2.0))*_route_window(z,1200.0,1800.0)
	return pipe+twin+serpent+canyon+playground+regional_relief(offset,z)

static func regional_relief(offset: float,z: float) -> float:
	var basin_r := pow((offset-1050.0)/155.0,2.0)+pow((z+800.0)/290.0,2.0)
	var basin := -70.0*exp(-basin_r*2.0)+25.0*exp(-pow((sqrt(basin_r)-0.85)/0.23,2.0))
	var spine_cross := (offset+1050.0-30.0*sin(z*0.004))/48.0
	var ridge := 65.0*exp(-spine_cross*spine_cross)*_route_window(z,-3000.0,-1800.0)
	var express := -38.0*exp(-pow((offset-1050.0)/105.0,2.0))*_route_window(z,-3100.0,-1700.0)
	var dunes := (18.0*sin(z*0.035)+7.0*sin(z*0.065))*exp(-pow((offset-1050.0)/135.0,2.0))*_route_window(z,-100.0,1000.0)
	var labyrinth := 0.0
	for side in [-1.0,1.0]:
		var center := -1050.0+float(side)*65.0*sin(z*0.008)
		labyrinth -= 28.0*exp(-pow((offset-center)/48.0,2.0))
	labyrinth *= _route_window(z,-1200.0,1000.0)
	return basin+ridge+express+dunes+labyrinth+outer_relief(offset,z)

static func outer_relief(offset: float,z: float) -> float:
	var thunder := 0.0
	for crest in [-2550.0,-2100.0,-1650.0]:
		var d := z-float(crest)
		thunder += 26.0*exp(-pow((d+55.0)/90.0,2.0))-35.0*exp(-pow((d-75.0)/100.0,2.0))
	thunder *= exp(-pow((offset+1280.0)/85.0,2.0))*_route_window(z,-2800.0,-1300.0)
	var highway := -24.0*exp(-pow((offset-1280.0)/110.0,2.0))*_route_window(z,-3000.0,-1300.0)
	var cork_cross := (offset+1280.0-45.0*sin(z*0.012))/65.0
	var cork := (-30.0*exp(-cork_cross*cork_cross)+18.0*sin(z*0.012)*cork_cross*exp(-cork_cross*cork_cross))*_route_window(z,-950.0,450.0)
	var frost_cross := (offset-1280.0-35.0*sin(z*0.009))/45.0
	var frost := -42.0*exp(-frost_cross*frost_cross)*_route_window(z,-950.0,450.0)
	var sunset := (4.0*sin(z*0.018)-10.0)*exp(-pow((offset+1000.0)/130.0,2.0))*_route_window(z,1300.0,2000.0)
	return thunder+highway+cork+frost+sunset+signature_relief(offset,z)

static func signature_relief(offset: float,z: float) -> float:
	var divide := -48.0*exp(-pow((z+3070.0)/95.0,2.0))*exp(-pow((offset+650.0)/100.0,2.0))*_route_window(z,-3300.0,-2850.0)
	var paradise_r := pow((offset-650.0)/140.0,2.0)+pow((z-750.0)/270.0,2.0)
	var paradise := -24.0*exp(-paradise_r*2.0)+10.0*exp(-pow((sqrt(paradise_r)-0.85)/0.3,2.0))
	var blue := -22.0*exp(-pow((offset+650.0)/75.0,2.0))*_route_window(z,850.0,1750.0)
	var devil := (28.0*exp(-pow((z+2900.0)/110.0,2.0))-38.0*exp(-pow((z+2700.0)/140.0,2.0)))*exp(-pow((offset-450.0)/80.0,2.0))*_route_window(z,-3100.0,-2400.0)
	var park := (8.0*sin(z*0.045)+4.0*sin(z*0.075))*exp(-pow((offset+250.0)/65.0,2.0))*_route_window(z,450.0,1500.0)
	var roller := 20.0*sin(z*0.027)*exp(-pow((offset-850.0)/75.0,2.0))*_route_window(z,-1300.0,-400.0)
	var hidden := -45.0*exp(-pow((offset+1250.0)/80.0,2.0))*_route_window(z,700.0,1600.0)
	var aurora := 45.0*exp(-pow((offset-1250.0)/75.0,2.0))*_route_window(z,650.0,1550.0)
	var finale := (12.0*sin(z*0.055)-15.0)*exp(-pow((offset-250.0)/60.0,2.0))*_route_window(z,1550.0,2150.0)
	return divide+paradise+blue+devil+park+roller+hidden+aurora+finale
