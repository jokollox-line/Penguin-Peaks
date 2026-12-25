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
	var glacier := _descent_height(z)+shoulder+shoulder_detail
	var mountain := lerpf(other,glacier,spine)
	# Continuous frozen water surface integrated into terrain, with broad banks.
	return lerpf(river_height(x),mountain,smoothstep(RIVER_HALF_WIDTH,280.0,dist))

static func color(x: float,z: float,y: float) -> Color:
	var snow := Color(0.90,0.95,0.99)
	var rock := Color(0.40,0.48,0.57)
	var ice := Color(0.30,0.72,0.88)
	var noise := sin(x*0.012+z*0.007)*cos(z*0.017-x*0.011)
	var exposed := smoothstep(0.30,0.86,noise)*smoothstep(180.0,950.0,y)
	var shade := snow.lerp(rock,exposed*0.72)
	var icy := 1.0-smoothstep(RIVER_HALF_WIDTH-35.0,RIVER_HALF_WIDTH+30.0,river_distance(x,z))
	return shade.lerp(ice.lerp(Color(0.66,0.88,0.94),0.14+0.12*noise),icy)
