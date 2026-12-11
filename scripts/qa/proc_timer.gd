## scripts/qa/proc_timer.gd — lightweight per-script _process profiler
## Autoload: ProcTimer. Add s("label")/e("label") around code blocks.
## Prints a ranked report every REPORT_EVERY seconds to stdout.
extends Node

const REPORT_EVERY := 5.0

var _acc := {}     # label -> { total_us: int, count: int, start: int }
var _report_t := REPORT_EVERY
var _frame_start := 0
var _frame_total := 0
var _frame_count := 0

func _ready() -> void:
	process_priority = -1000   # run first to capture frame start

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _frame_start > 0:
		_frame_total += (now - _frame_start)
		_frame_count += 1
	_frame_start = now
	_report_t -= delta
	if _report_t <= 0.0:
		_report_t = REPORT_EVERY
		_print_report()

## Call at the START of a timed block
func s(label: String) -> void:
	if not _acc.has(label):
		_acc[label] = { "total_us": 0, "count": 0, "start": 0 }
	_acc[label]["start"] = Time.get_ticks_usec()

## Call at the END of a timed block
func e(label: String) -> void:
	if not _acc.has(label):
		return
	var d: Dictionary = _acc[label]
	var elapsed := Time.get_ticks_usec() - int(d["start"])
	d["total_us"] = int(d["total_us"]) + elapsed
	d["count"] = int(d["count"]) + 1

func _print_report() -> void:
	if _frame_count == 0:
		return
	var avg_frame := _frame_total / _frame_count
	print("[PROC_TIMER] ---- report (", _frame_count, " frames, avg frame gap ", 
		"%.1f" % (avg_frame / 1000.0), " ms) ----")
	# Collect and sort by total_us descending
	var entries: Array = []
	for label in _acc:
		var d: Dictionary = _acc[label]
		var count := int(d["count"])
		if count == 0:
			continue
		var total := int(d["total_us"])
		var avg := total / count
		var per_frame := total / _frame_count  # us per frame, spread across all frames
		entries.append({ "label": label, "total": total, "count": count, "avg": avg, "per_frame": per_frame })
	entries.sort_custom(func(a, b): return int(a["per_frame"]) > int(b["per_frame"]))
	for ent in entries:
		print("[PROC_TIMER]   %s: %.2f ms/frame (%.2f ms/call x %d calls, %d frames)" % [
			str(ent["label"]),
			int(ent["per_frame"]) / 1000.0,
			int(ent["avg"]) / 1000.0,
			int(ent["count"]),
			_frame_count
		])
	# Reset accumulators
	for label in _acc:
		_acc[label]["total_us"] = 0
		_acc[label]["count"] = 0
	_frame_total = 0
	_frame_count = 0
	print("[PROC_TIMER] ---- end ----")
