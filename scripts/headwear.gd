extends RefCounted
## Hats and helms for the realistic heads, built to the wearer. Mr E 16 Dec: the old pieces floated, perched and
## let hair through, because one size made for another head was hung on them. Here the head (with its hair) is
## measured and every piece is turned round it: crowns start at the brow line and close over the hair.
## All of it is our own geometry, so it is free to ship.

static var _fit_cache := {}

## {top, brow, chin, cx, cz, rx, rz} of this body's head, in the body's upright rest space
static func fit(body: Node3D, sk: Skeleton3D) -> Dictionary:
    var neck := sk.get_bone_global_rest(sk.find_bone("Head")).origin.y
    var meshes: Array = body.find_children("*", "MeshInstance3D", true, false)
    var key := ""
    var use: Array = []
    for mi: MeshInstance3D in meshes:
        var n := String(mi.name)
        var hair := n.contains("Hair") and not n.contains("Beard") and not n.contains("brow")
        if mi.mesh == null or not (n.to_lower().begins_with("superhero") or (hair and mi.visible)):
            continue
        use.append(mi)
        key += n
    if _fit_cache.has(key):
        return _fit_cache[key]
    var top := neck
    var pts := PackedVector3Array()
    var head := sk.find_bone("Head")
    for mi: MeshInstance3D in use:
        # where the skin really puts the head: the stored mesh sits off its skeleton (5 cm on the women, 26 Dec)
        var to_body := Transform3D.IDENTITY
        if mi.skin != null:
            for b in mi.skin.get_bind_count():
                var bn := mi.skin.get_bind_bone(b)
                if bn == head or (bn < 0 and sk.find_bone(mi.skin.get_bind_name(b)) == head):
                    to_body = sk.get_bone_global_rest(head) * mi.skin.get_bind_pose(b)
                    break
        for s in mi.mesh.get_surface_count():
            for raw: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
                var v: Vector3 = to_body * raw
                if v.y > neck + 0.02:
                    pts.append(v)
                    top = maxf(top, v.y)
    var brow := top - 0.074
    var x := 0.06
    var front := -1.0
    var back := 1.0
    for v in pts:
        if v.y > brow - 0.035:          # what the crown has to close over, a little below its rim
            x = maxf(x, absf(v.x))
            front = maxf(front, v.z)
            back = minf(back, v.z)
    # the back of the skull sits lower than the brow: a closed helm has to clear it too
    var nape := back
    var face := front
    for v in pts:
        nape = minf(nape, v.z)
        face = maxf(face, v.z)
    var wide := x
    for v in pts:
        wide = maxf(wide, absf(v.x))
    var out := {"wide": wide + 0.008, "nape": nape, "face": face, "top": top, "brow": brow, "chin": neck - 0.015, "cx": 0.0, "cz": (front + back) * 0.5,
            "rx": x + 0.010, "rz": (front - back) * 0.5 + 0.012}
    _fit_cache[key] = out
    return out

static func mat(col: Color, metal := 0.0, rough := 0.85) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.metallic = metal
    m.roughness = 0.38 if metal > 0.5 else rough
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m

## a shell turned about the head's upright axis. rows = [[radius as a share of the head's, height]], top row last.
## `open` radians either side of straight ahead are left out below `open_below` (the face).
static func _turn(f: Dictionary, rows: Array, m: Material, open := 0.0, open_below := -100.0, seg := 32) -> MeshInstance3D:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var at := func(r: Array, a: float) -> Vector3:
        return Vector3(float(f.cx) + sin(a) * float(f.rx) * float(r[0]), float(r[1]), float(f.cz) + cos(a) * float(f.rz) * float(r[0]))
    for i in rows.size() - 1:
        var lo: Array = rows[i]
        var hi: Array = rows[i + 1]
        for k in seg:
            var a0 := TAU * float(k) / seg - PI
            var a1 := TAU * float(k + 1) / seg - PI
            if open > 0.0 and absf((a0 + a1) * 0.5) < open and (float(lo[1]) + float(hi[1])) * 0.5 < open_below:
                continue
            var p: Array = [at.call(lo, a0), at.call(hi, a0), at.call(hi, a1), at.call(lo, a1)]
            for j in [0, 1, 2, 0, 2, 3]:
                st.add_vertex(p[j])
    st.generate_normals()
    var mi := MeshInstance3D.new()
    mi.mesh = st.commit()
    mi.material_override = m
    return mi

## a dome from `base` up, closing just over the top of the head
static func _dome(f: Dictionary, base: float, r: float, rise := 0.012) -> Array:
    var t: float = float(f.top) + rise
    var h := t - base
    return [[r, base], [r * 1.02, base + h * 0.42], [r * 0.99, base + h * 0.70], [r * 0.86, base + h * 0.90],
            [r * 0.58, base + h * 0.99], [0.0, t + 0.006]]

static func _bit(mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = m
    mi.position = pos
    mi.rotation = rot
    return mi

static func _cone(r: float, h: float) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.top_radius = 0.0
    c.bottom_radius = r
    c.height = h
    c.radial_segments = 10
    return c

static func _box(x: float, y: float, z: float) -> BoxMesh:
    var b := BoxMesh.new()
    b.size = Vector3(x, y, z)
    return b

## hang `shape` in `col` on the body's head under a node called `node_name`
static func wear(body: Node3D, sk: Skeleton3D, shape: String, col: Color, node_name: String, glow := 0.0) -> Node3D:
    var f := fit(body, sk)
    var att := BoneAttachment3D.new()
    att.name = node_name
    att.bone_name = "Head"
    sk.add_child(att)
    var root := Node3D.new()
    root.transform = sk.get_bone_global_rest(sk.find_bone("Head")).affine_inverse()      # children in body space
    att.add_child(root)
    if shape in ["guard_helm", "plumed_helm", "open_helm", "horned_helm", "bell_coif", "mask"]:
        # these close round the back: sized to the whole skull, or the nape comes through (fit audit)
        f = f.duplicate()
        f.cz = (float(f.face) + float(f.nape)) * 0.5
        f.rz = (float(f.face) - float(f.nape)) * 0.5 + 0.008
    var top: float = f.top
    var brow: float = f.brow
    var cx: float = f.cx
    var cz: float = f.cz
    var rx: float = f.rx
    var rz: float = f.rz
    var cloth := mat(col)
    if glow > 0.0:
        cloth.emission_enabled = true
        cloth.emission = col
        cloth.emission_energy_multiplier = glow
    var dark := mat(col.darkened(0.25))
    var steel := mat(col, 0.8)
    var gold := mat(Color(0.82, 0.66, 0.30), 0.8)
    var front := Vector3(cx, brow, cz + rz * 1.08)
    if shape in ["guild_hood", "mire_hood", "bell_coif"]:
        for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
            var n := String(mi.name)
            if n.contains("Hair") and not n.contains("Beard") and not n.contains("brow"):
                mi.visible = false                  # it stood out through the back of the hood
    match shape:
        "wide_hat":
            root.add_child(_turn(f, [[1.08, brow], [1.02, brow + 0.05], [0.95, top + 0.02], [0.0, top + 0.035]], cloth))
            root.add_child(_turn(f, [[1.75, brow - 0.012], [1.08, brow + 0.008]], dark))
            root.add_child(_turn(f, [[1.1, brow + 0.004], [1.09, brow + 0.03]], mat(col.darkened(0.45))))
        "wizard_hat":
            root.add_child(_turn(f, [[1.08, brow], [0.9, top + 0.03], [0.55, top + 0.12], [0.24, top + 0.21], [0.0, top + 0.27]], cloth))
            root.add_child(_turn(f, [[1.9, brow - 0.02], [1.08, brow + 0.008]], cloth))
            root.add_child(_turn(f, [[1.1, brow + 0.004], [1.06, brow + 0.035]], gold))
        "straw_hat":
            var straw := mat(col)
            root.add_child(_turn(f, [[1.04, brow - 0.012], [1.03, brow + 0.04]], straw))      # the band that sits on the head
            root.add_child(_turn(f, [[2.05, brow - 0.02], [1.15, brow + 0.035], [0.55, top + 0.045], [0.0, top + 0.07]], straw))
        "feather_cap":
            root.add_child(_turn(f, _dome(f, brow - 0.004, 1.09, 0.03), cloth))
            root.add_child(_turn(f, [[1.13, brow - 0.006], [1.12, brow + 0.028]], dark))
            var quill := mat(Color(0.95, 0.92, 0.85))
            root.add_child(_bit(_box(0.014, 0.2, 0.045), quill, Vector3(cx + rx * 1.05, brow + 0.10, cz - 0.02), Vector3(-0.55, 0, -0.25)))
        "miller_cap":
            root.add_child(_turn(f, [[1.08, brow], [1.16, brow + 0.045], [0.8, top + 0.02], [0.0, top + 0.022]], cloth))
            root.add_child(_bit(_box(rx * 1.5, 0.012, 0.07), dark, front + Vector3(0, 0.0, 0.015), Vector3(0.12, 0, 0)))
        "watch_helm":
            root.add_child(_turn(f, _dome(f, brow, 1.09, 0.025), steel))
            root.add_child(_turn(f, [[1.55, brow - 0.022], [1.09, brow + 0.004]], steel))
        "guard_helm", "plumed_helm", "open_helm":
            # skull and nape in steel, the face left open
            var low := brow - 0.11
            root.add_child(_turn(f, [[1.02, low], [1.09, brow - 0.05]] + _dome(f, brow, 1.11, 0.036), steel, 1.15, brow - 0.004))
            root.add_child(_turn(f, [[1.13, brow - 0.006], [1.13, brow + 0.022]], gold))
            root.add_child(_bit(_box(0.016, 0.075, 0.012), steel, front + Vector3(0, -0.033, 0.004)))
            if shape == "plumed_helm":
                var red := mat(Color(0.72, 0.10, 0.10))
                for i in 7:
                    var a := -0.7 + float(i) * 0.32
                    root.add_child(_bit(_box(0.022, 0.085, 0.045), red,
                            Vector3(cx, top + 0.02 + 0.045 * cos(a), cz - sin(a) * rz * 0.8), Vector3(-a, 0, 0)))
        "horned_helm":
            root.add_child(_turn(f, [[1.02, brow - 0.085], [1.09, brow - 0.04]] + _dome(f, brow, 1.11, 0.036), steel, 1.15, brow - 0.004))
            root.add_child(_turn(f, [[1.13, brow - 0.006], [1.13, brow + 0.022]], gold))
            root.add_child(_bit(_box(0.018, 0.07, 0.012), steel, front + Vector3(0, -0.03, 0.004)))
            var bone := mat(Color(0.93, 0.89, 0.80))
            for s in [-1.0, 1.0]:
                root.add_child(_bit(_cone(0.024, 0.075), bone, Vector3(cx + s * (rx + 0.028), brow + 0.035, cz), Vector3(0, 0, -s * 1.35)))
                root.add_child(_bit(_cone(0.017, 0.08), bone, Vector3(cx + s * (rx + 0.066), brow + 0.072, cz), Vector3(0, 0, -s * 0.45)))
        "great_helm":
            # closed, brow to chin, with a sight and breathing holes
            var chin: float = f.chin
            f = f.duplicate()
            f.cz = (float(f.face) + float(f.nape)) * 0.5
            # the head sits forward of its measure as it tilts: room behind, or the back of the skull shows
            f.rz = (float(f.face) - float(f.nape)) * 0.5 + 0.014
            f.wide = float(f.wide) * 0.94
            f.rx = f.wide
            rx = f.rx
            cz = f.cz
            rz = f.rz
            # a rounded sallet-style dome with a ridge, not a flat-topped bucket
            root.add_child(_turn(f, [[0.88, chin], [1.02, chin + 0.045], [1.07, brow - 0.02], [1.05, brow + 0.03], [0.95, top + 0.008],
					[0.70, top + 0.032], [0.4, top + 0.046], [0.0, top + 0.052]], steel))
            root.add_child(_bit(_box(0.016, 0.018, rz * 0.9), gold, Vector3(cx, top + 0.048, cz)))
            # the back of the skull and the neck sit partly on the neck bone and swing out as the head tilts: a rear
            # plate stands clear of them (fit audit: the back of a head showed through)
            root.add_child(_turn(f, [[1.10, chin - 0.03], [1.17, chin + 0.04], [1.14, brow - 0.03], [1.04, top + 0.006]], steel, 2.1, top + 1.0))
            var slit := mat(Color(0.04, 0.04, 0.05))
            root.add_child(_turn(f, [[1.13, brow - 0.028], [1.132, brow - 0.012]], slit, 0.0))
            var zf := cz + rz * 1.125
            root.add_child(_bit(_box(0.014, top - chin, 0.01), gold, Vector3(cx, (top + chin) * 0.5, zf)))
            root.add_child(_turn(f, [[1.14, brow - 0.006], [1.14, brow + 0.01]], gold))
            root.add_child(_turn(f, [[1.00, chin + 0.006], [1.08, chin + 0.028]], gold))
            for i in 3:
                for s in [-1.0, 1.0]:
                    root.add_child(_bit(_box(0.008, 0.008, 0.01), slit, Vector3(cx + s * (0.022 + 0.014 * i), brow - 0.07, zf - 0.004 - 0.004 * i)))
        "guild_hood", "mire_hood":
            var chin2: float = f.chin
            root.add_child(_turn(f, [[1.65, chin2 - 0.035], [1.12, chin2 + 0.03], [1.14, brow - 0.03]] + _dome(f, brow + 0.012, 1.13, 0.03),
                    cloth, 0.95, brow + 0.01))
        "bell_coif":
            root.add_child(_turn(f, [[1.0, brow - 0.095], [1.07, brow - 0.04]] + _dome(f, brow + 0.004, 1.08, 0.014), cloth, 1.05, brow))
            root.add_child(_turn(f, [[1.095, brow], [1.095, brow + 0.016]], mat(col.lightened(0.15))))
        "crown_of_ash":
            root.add_child(_turn(f, [[1.07, brow - 0.002], [1.1, brow + 0.035]], cloth))
            for i in 9:
                var a := TAU * float(i) / 9.0
                root.add_child(_bit(_cone(0.013, 0.05 if i % 3 == 0 else 0.032), cloth,
                        Vector3(cx + sin(a) * rx * 1.09, brow + 0.055, cz + cos(a) * rz * 1.09)))
        "ford_circlet":
            var metal := mat(col, 0.8)
            root.add_child(_turn(f, [[1.035, brow - 0.006], [1.05, brow + 0.012]], metal))
            var gem := SphereMesh.new()
            gem.radius = 0.011
            gem.height = 0.022
            root.add_child(_bit(gem, mat(Color(0.3, 0.7, 0.95), 0.4, 0.2), Vector3(cx, brow + 0.005, cz + rz * 1.055)))
        "mask":
            root.add_child(_turn(f, [[1.04, brow - 0.055], [1.04, brow - 0.012]], cloth))
        _:
            root.add_child(_turn(f, _dome(f, brow - 0.004, 1.08, 0.02), cloth))
    return att
