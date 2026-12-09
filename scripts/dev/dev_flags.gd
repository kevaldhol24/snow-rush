class_name DevFlags
extends RefCounted
## Command-line dev flags (after `--`): see docs/TECH.md. `has("--still")`, `value("--seed=", "0")`.

static func args() -> PackedStringArray:
	return OS.get_cmdline_user_args()

static func has(flag: String) -> bool:
	return flag in OS.get_cmdline_user_args()

## The text after `prefix` ("--seed=") in the first argument that starts with it, else `fallback`.
static func value(prefix: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

## --batch_stats: triangles per scenery model, the obstacle and feature lists, the first bridge/trunk; then quit.
static func print_batch_stats(river: River, seed_value: int) -> void:
	print("BATCH dc=%d %s" % [river.batch.draw_calls(), river.batch.stats()])
	var near_o := []
	for o in river.obstacles:
		near_o.append("%s@%d vis=%s y=%.1f z=%.1f" % [o.kind, int(o.d), o.node.visible, o.node.global_position.y, o.node.global_position.z])
	print("OBST ", " ".join(near_o))
	var fs := []
	for f in river.features:
		fs.append("%s@%d" % [f.kind, int(f.d)])
	print("FEAT ", " ".join(fs))
	var seen := {}
	river.reset(seed_value)
	for i in 400:
		river.update(i * 10.0)
		for o in river.obstacles:
			if o.kind in ["bridge", "trunk"] and not seen.has(o.kind):
				seen[o.kind] = o.d
	print("FIRST ", seen)
