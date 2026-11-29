extends "res://tools/_townwalk.gd"
## S185: TOWNWALK with the market's t4 district standing (market_tier_on forced true, town raised to
## level 12 at frame 2, AFTER the nav is baked, so the live rebake path is the one measured).
## Same audit and the same TOWNWALK PASS/FAIL line as _townwalk.gd, plus S185_MARKETWALK OK only if
## the t4 mesh stood, its footprint was carved and the nav was rebaked once at boot (t1) and once more for the raise (t4). Self-quits.
func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    _t.set("market_tier_on", true)
    root.add_child(_t)

var _rb0 := -1
func _process(d: float) -> bool:
    if _f == 1:
        _rb0 = int(_t.get("market_rebakes"))      # S186: 0 - the founding stage is carved before the one boot bake
        _t.call("show_level", 12, true)
    var done := super._process(d)
    if done:
        var path: String = String(_t.get("_market_path"))
        var rect: Array = _t.get("_market_rect")
        var rb: int = int(_t.get("market_rebakes"))
        var ok := path.ends_with("town_market_t4.glb") and not rect.is_empty() and _rb0 == 0 and rb == _rb0 + 1
        print("S185_MARKETWALK %s path=%s carve=%s rebakes=%d (boot %d)" % ["OK" if ok else "FAIL", path,
              str(rect.slice(3, 4)) if not rect.is_empty() else "-", rb, _rb0])
    return done
