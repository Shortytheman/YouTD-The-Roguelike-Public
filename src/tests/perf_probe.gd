class_name PerfProbe


# Measures where game time goes, for performance tests (see
# the "late" test in lan_smoke_test.gd). Off unless a test turns
# it on, then the measured code adds its time and counts here.
# Times include the time of anything called from inside.


static var enabled: bool = false
static var _time_usec: Dictionary = {}
static var _counts: Dictionary = {}


static func add_time(key: String, usec: int):
	_time_usec[key] = _time_usec.get(key, 0) + usec
	_counts[key] = _counts.get(key, 0) + 1


static func add_count(key: String):
	_counts[key] = _counts.get(key, 0) + 1


# The keys with the most time, as lines of text, and starts
# measuring again
static func take_report(line_count: int) -> Array[String]:
	var lines: Array[String] = []
	var time_keys: Array = _time_usec.keys()
	time_keys.sort_custom(func(a, b): return _time_usec[a] > _time_usec[b])
	for key in time_keys.slice(0, line_count):
		lines.append("%7.1fms %6dx %s" % [_time_usec[key] / 1000.0, _counts[key], key])

	var count_keys: Array = _counts.keys().filter(func(key): return !_time_usec.has(key))
	count_keys.sort_custom(func(a, b): return _counts[a] > _counts[b])
	for key in count_keys.slice(0, line_count):
		lines.append("         %6dx %s" % [_counts[key], key])

	_time_usec.clear()
	_counts.clear()

	return lines


static func get_key_for(object: Object) -> String:
	var script: Script = object.get_script()
	if script == null:
		return object.get_class()

	return script.resource_path.get_file()


# For a timer, the function its timeout calls, so the time of
# what the timer does is counted there
static func get_update_key(node: Node) -> String:
	if node is ManualTimer:
		var connections: Array = node.timeout.get_connections()
		if connections.is_empty():
			return "timer (nothing connected)"
		var callable: Callable = connections[0]["callable"]
		var target: Object = callable.get_object()
		if target == null:
			return "timer -> ?"

		return "timer -> %s.%s" % [get_key_for(target), callable.get_method()]

	return "update " + get_key_for(node)
