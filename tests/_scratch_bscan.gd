extends "res://tests/test_brain_with_ball.gd"
## Scratch: when he bounces it with one man about, over a grid. Not committed. SUITE's own scene, one row a line.
func scan() -> void:
	for ran: float in [3.0, 4.0, 5.0, 7.0, 9.0]:
		for far: float in [-9.0, -5.0, -3.0, 8.0, 11.0, 14.0, 18.0, 22.0, 26.0, 30.0, 35.0, 40.0, 45.0, 50.0, 55.0, 60.0]:
			for going: float in [0.0, 0.5, 1.0]:
				for wide: float in [0.0, 12.0]:
					var at := Vector2(-10.0, 3.0)
					var way := Vector2(1.0, 0.0)
					var there := [[6, at, 80, 50, 50, 50, {"kicking": 75, "handballing": 75}], [24, at + way * far + Vector2(0.0, wide), 80, 50, 50, 90]]
					for k in 36:
						if k != 6 and k != 24:
							there.append([k, Vector2(-62.0, 34.0 - 1.9 * k), 55, 50, 50, 50, {"kicking": 60, "handballing": 60}])
					var w = _choice_world(6, there)
					var mv = w.men[6]["move"]
					mv.set_velocity(way * mv.top)
					w.men[24]["move"].set_velocity((at - (w.men[24]["move"].pos as Vector2)).normalized() * w.men[24]["move"].top * going)
					w._holder = 6
					w._held_from = w.steps - 2 * w.react_steps
					w._ran = ran
					var mind = w._minds[6]
					var view = w.view(6)
					mind._got_at = view.t - 2.0 * float(w.react_steps) * float(w.step_s)
					_weighed(w, 6)
					var run: Dictionary = mind._best_run(view, w.ground, view.pos_of(6), w.ground.goal_centre(1))
					if bool(run["bounce"]):
						print("BOUNCES ran %.0f man %.0f m on, %.0f across, going %.1f of his top: worth %.5f" % [ran, far, wide, going, run["worth"]])
