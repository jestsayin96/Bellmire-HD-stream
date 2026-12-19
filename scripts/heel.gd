extends RefCounted
## How a pet follows (19 Dec): straight to heel when nothing is in the way, otherwise along the
## crumbs of where its owner really walked, so it goes round walls and through doors and gates the
## same way. Left more than FAR behind, or going nowhere for STUCK seconds, it is set down at heel.

const FAR := 25.0
const STUCK := 7.0

var crumbs: Array[Vector3] = []
var jumps := 0
var _t := 0.0
var _aim := Vector3.INF
var _at := Vector3.INF
var _stuck := 0.0

## where to walk now; returns Vector3.INF when the pet should be moved to heel at once
func aim(town: Node, me: Vector3, owner_at: Vector3, heel: Vector3, delta: float) -> Vector3:
	if crumbs.is_empty() or Vector2(owner_at.x - crumbs[-1].x, owner_at.z - crumbs[-1].z).length() > 0.7:
		crumbs.append(owner_at)
		if crumbs.size() > 60:
			crumbs.pop_front()
	var gap := Vector2(me.x - owner_at.x, me.z - owner_at.z).length()
	if _at == Vector3.INF or gap < 4.0 or Vector2(me.x - _at.x, me.z - _at.z).length() > 0.6:
		_at = me
		_stuck = 0.0
	else:
		_stuck += delta
	if gap > FAR or _stuck > STUCK:
		crumbs.clear()
		_at = Vector3.INF
		_aim = Vector3.INF
		jumps += 1
		return Vector3.INF
	_t -= delta
	if _t > 0.0 and _aim != Vector3.INF:
		return _aim
	_t = 0.25
	if town == null or not town.has_method("_clear_line"):
		return heel
	if gap < 6.0 and bool(town.call("_clear_line", me, heel)):
		_aim = heel
		return _aim
	# the newest crumb in plain sight; older ones are behind us
	for i in range(crumbs.size() - 1, -1, -1):
		if bool(town.call("_clear_line", me, crumbs[i])):
			_aim = crumbs[i]
			if i > 0:
				crumbs = crumbs.slice(i)
			return _aim
	_aim = crumbs[0]
	return _aim
