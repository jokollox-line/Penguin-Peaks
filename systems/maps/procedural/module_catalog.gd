class_name CourseModuleCatalog extends RefCounted
## Each row is an independently reusable profile, in stable v1 order.
## id, family, length, extra descent, bank change, half-width change, bend, bias, tier, S-bend
const ROWS := [
	["gentle_glide", "Glide", 24, 0.0, -0.8, 1.0, 0.0, 0.0, 1, false],
	["wide_meadow", "Glide", 28, 0.5, -0.5, 2.0, 0.0, 0.0, 1, false],
	["snow_shelf", "Glide", 20, -0.7, -1.2, 1.0, 0.0, 0.0, 1, false],
	["fast_lane", "Glide", 32, 2.0, 0.2, 0.0, 0.0, 0.0, 2, false],
	["narrow_shelf", "Glide", 22, 0.2, -0.6, -1.5, 0.0, 0.0, 2, false],
	["ridge_spine", "Glide", 26, 1.0, 0.0, -2.0, 0.0, 0.0, 3, false],
	["left_sweep", "Sweep", 26, 0.5, 0.0, 0.8, -2.2, 0.8, 1, false],
	["right_sweep", "Sweep", 26, 0.5, 0.0, 0.8, 2.2, -0.8, 1, false],
	["left_carve", "Sweep", 30, 1.5, 0.8, 0.0, -3.5, 1.0, 2, false],
	["right_carve", "Sweep", 30, 1.5, 0.8, 0.0, 3.5, -1.0, 2, false],
	["left_hook", "Sweep", 28, 2.0, 1.1, -0.8, -5.0, 1.2, 3, false],
	["right_hook", "Sweep", 28, 2.0, 1.1, -0.8, 5.0, -1.2, 3, false],
	["baby_halfpipe", "Pipe", 24, 0.0, 0.3, 0.5, 0.0, 0.0, 1, false],
	["open_halfpipe", "Pipe", 30, 0.7, 0.6, 1.5, 0.0, 0.0, 1, false],
	["deep_halfpipe", "Pipe", 30, 1.5, 2.0, 0.0, 0.0, 0.0, 2, false],
	["wide_bowl", "Pipe", 32, 1.0, 1.0, 2.0, 0.0, 0.0, 2, false],
	["ice_gully", "Pipe", 28, 2.0, 2.1, -1.0, 0.0, 0.0, 3, false],
	["high_wall", "Pipe", 32, 1.7, 3.0, -0.4, 0.0, 0.0, 3, false],
	["little_dip", "Descent", 24, 1.4, -0.3, 0.8, 0.0, 0.0, 1, false],
	["long_drop", "Descent", 32, 2.5, 0.1, 0.8, 0.0, 0.0, 1, false],
	["blue_chute", "Descent", 30, 4.0, 0.5, -0.5, 0.0, 0.0, 2, false],
	["stepped_descent", "Descent", 24, 4.0, 0.5, 0.0, 0.0, 0.0, 2, false],
	["steep_chute", "Descent", 32, 6.2, 1.0, -0.8, 0.0, 0.0, 3, false],
	["avalanche_run", "Descent", 34, 7.0, 1.5, 0.0, 0.0, 0.0, 3, false],
	["easy_slalom_left", "Slalom", 28, 0.4, 0.1, 0.5, -2.4, 0.4, 1, true],
	["easy_slalom_right", "Slalom", 28, 0.4, 0.1, 0.5, 2.4, -0.4, 1, true],
	["crossbank_left", "Slalom", 32, 1.4, 0.8, 0.0, -4.5, 0.9, 2, true],
	["crossbank_right", "Slalom", 32, 1.4, 0.8, 0.0, 4.5, -0.9, 2, true],
	["needle_left", "Slalom", 34, 2.0, 1.3, -1.2, -6.0, 1.2, 3, true],
	["needle_right", "Slalom", 34, 2.0, 1.3, -1.2, 6.0, -1.2, 3, true],
]

static func all() -> Array[ParametricCourseModule]:
	var result: Array[ParametricCourseModule] = []
	for row: Array in ROWS:
		var module := ParametricCourseModule.new()
		module.id = row[0]
		module.family = row[1]
		module.length_m = row[2]
		module.extra_drop = row[3]
		module.bank_delta = row[4]
		module.width_delta = row[5]
		module.lateral = row[6]
		module.bias = row[7]
		module.difficulty = row[8]
		module.double_curve = row[9]
		result.append(module)
	return result
