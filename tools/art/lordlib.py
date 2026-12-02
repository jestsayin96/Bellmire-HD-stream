"""lordlib - primitive mesh library for Bellmire's procedural art (D75/D76).

Everything here is built from raw vertex maths on purpose: no bpy.ops, no
bmesh.ops, so nothing depends on operator context or on argument names that
drift between Blender versions. Runs inside headless Blender only.

Original geometry. No third-party asset is read by this module (CC0 constraint:
Quaternius Bestiary / QAL is forbidden on this project, so shapes are generated).
"""
import math
import bpy
from mathutils import Vector, Matrix

TAU = math.pi * 2.0

# the one name the vertex-colour attribute goes by, so make() and mat_vattr()
# cannot drift apart and silently render an unpainted mesh.
VCOL_NAME = "Col"


# ---------------------------------------------------------------- object make
def make(name, verts, faces, mat=None, coll=None, vcol=None):
    """vcol, when given, is ONE RGB PER VERTEX written as a POINT/FLOAT_COLOR
    attribute named VCOL_NAME. Left None nothing is created and the mesh is
    byte-identical to every mesh this module has ever made - that default is
    load-bearing, because 24 shipped bodies go through this function.

    WHY A POINT COLOUR AND NOT A SHADER NETWORK. Added 18 Nov for the Greener's
    copper (see tools/art/_metal_read.py and docs/art/METAL_READ.md): the thing
    that makes the CC0 KayKit reference metals read as metal is a near-white
    highlight BAND PAINTED INTO THE SURFACE, which is not something a BSDF can
    do under two half-degree suns in a near-black world. A baked band is the
    reference's own mechanism. It is a POINT attribute feeding Base Color
    DIRECTLY - no multiply node - because that is the one pattern the glTF
    exporter recognises and carries out as COLOR_0. THAT CLAIM IS PROVEN BY
    EXPORT-AND-REIMPORT, not asserted: see _metal_read.py --gltf-roundtrip.
    """
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate(verbose=False)
    me.update()
    if mat is not None:
        me.materials.append(mat)
    if vcol is not None:
        if len(vcol) != len(me.vertices):
            raise ValueError("%s: %d vertex colours for %d vertices - a vertex "
                             "colour list that does not match the mesh is a "
                             "silent mis-paint, so it is an error"
                             % (name, len(vcol), len(me.vertices)))
        at = me.color_attributes.new(name=VCOL_NAME, type='FLOAT_COLOR',
                                     domain='POINT')
        for i, c in enumerate(vcol):
            at.data[i].color = (c[0], c[1], c[2], 1.0)
    ob = bpy.data.objects.new(name, me)
    (coll or bpy.context.collection).objects.link(ob)
    return ob


def xform(verts, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    """Apply scale, then XYZ-euler rotation, then translation, to a vert list."""
    m = (Matrix.Translation(Vector(loc))
         @ Matrix.Rotation(rot[2], 4, 'Z')
         @ Matrix.Rotation(rot[1], 4, 'Y')
         @ Matrix.Rotation(rot[0], 4, 'X')
         @ Matrix.Diagonal(Vector(scale).to_4d()))
    return [m @ Vector(v) for v in verts]


# ------------------------------------------------------------------ primitives
def sphere(rx, ry, rz, seg=18, rings=12):
    """Ellipsoid as a UV sphere. rings counts the latitude bands."""
    verts = [Vector((0, 0, rz))]
    for i in range(1, rings):
        phi = math.pi * i / rings
        sp, cp = math.sin(phi), math.cos(phi)
        for j in range(seg):
            th = TAU * j / seg
            verts.append(Vector((rx * sp * math.cos(th), ry * sp * math.sin(th), rz * cp)))
    verts.append(Vector((0, 0, -rz)))
    last = len(verts) - 1
    faces = []
    for j in range(seg):
        faces.append((0, 1 + j, 1 + (j + 1) % seg))
    for i in range(rings - 2):
        a = 1 + i * seg
        b = a + seg
        for j in range(seg):
            j2 = (j + 1) % seg
            faces.append((a + j, b + j, b + j2, a + j2))
    a = 1 + (rings - 2) * seg
    for j in range(seg):
        faces.append((last, a + (j + 1) % seg, a + j))
    return verts, faces


def box(sx, sy, sz):
    hx, hy, hz = sx / 2.0, sy / 2.0, sz / 2.0
    verts = [Vector(v) for v in (
        (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
        (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz))]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
             (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return verts, faces


def cone(r1, r2, h, seg=14, cap=True):
    """Tapered cylinder along +Z, base at z=0. r2==0 gives a spike."""
    verts, faces = [], []
    for j in range(seg):
        th = TAU * j / seg
        verts.append(Vector((r1 * math.cos(th), r1 * math.sin(th), 0.0)))
    top0 = len(verts)
    if r2 <= 1e-6:
        verts.append(Vector((0, 0, h)))
        tip = len(verts) - 1
        for j in range(seg):
            faces.append((j, (j + 1) % seg, tip))
    else:
        for j in range(seg):
            th = TAU * j / seg
            verts.append(Vector((r2 * math.cos(th), r2 * math.sin(th), h)))
        for j in range(seg):
            j2 = (j + 1) % seg
            faces.append((j, j2, top0 + j2, top0 + j))
        if cap:
            faces.append(tuple(range(top0, top0 + seg))[::-1])
    if cap:
        faces.append(tuple(range(seg)))
    return verts, faces


def scone(r1, r2, h, seg=14, s1=0.0, s2=0.0, cap=True):
    """A cone whose rings are OFF-CIRCLE: radius r(th) = r * (1 + s*cos th).

    cos has mean zero over a full turn, so THE MEAN RADIUS IS EXACTLY r AND
    THE SKEW ADDS NO GIRTH ON AVERAGE - it only moves girth from the -X side
    of the ring to the +X side. That is the whole point: D94's "dinner plates"
    failure came from a bigger mouth, and this is a bigger mouth on ONE SIDE
    only, paid for on the other.
    """
    verts, faces = [], []
    for j in range(seg):
        th = TAU * j / seg
        rr = r1 * (1.0 + s1 * math.cos(th))
        verts.append(Vector((rr * math.cos(th), rr * math.sin(th), 0.0)))
    top0 = len(verts)
    for j in range(seg):
        th = TAU * j / seg
        rr = r2 * (1.0 + s2 * math.cos(th))
        verts.append(Vector((rr * math.cos(th), rr * math.sin(th), h)))
    for j in range(seg):
        j2 = (j + 1) % seg
        faces.append((j, j2, top0 + j2, top0 + j))
    if cap:
        faces.append(tuple(range(top0, top0 + seg))[::-1])
        faces.append(tuple(range(seg)))
    return verts, faces


# ----------------------------------------------------------------- swept tube
def _frames(pts):
    n = len(pts)
    tans = []
    for i in range(n):
        if i == 0:
            t = pts[1] - pts[0]
        elif i == n - 1:
            t = pts[-1] - pts[-2]
        else:
            t = pts[i + 1] - pts[i - 1]
        if t.length < 1e-9:
            t = Vector((0, 0, 1))
        tans.append(t.normalized())
    ref = tans[0].cross(Vector((0, 0, 1)))
    if ref.length < 1e-5:
        ref = tans[0].cross(Vector((0, 1, 0)))
    ref.normalize()
    out = []
    for t in tans:
        r = ref - t * ref.dot(t)
        if r.length < 1e-6:
            r = t.cross(Vector((0, 0, 1)))
            if r.length < 1e-6:
                r = t.cross(Vector((0, 1, 0)))
        r.normalize()
        s = t.cross(r).normalized()
        out.append((r, s))
        ref = r
    return out


def tube(pts, radii, ring=10, caps=True):
    """Sweep a circular cross-section along a polyline. radii is a float or a
    per-point list. Used for limbs, ribs, serpent bodies, horns, flames."""
    pts = [Vector(p) for p in pts]
    if not hasattr(radii, '__len__'):
        radii = [float(radii)] * len(pts)
    fr = _frames(pts)
    verts, faces = [], []
    for i, p in enumerate(pts):
        r, s = fr[i]
        R = radii[i]
        for j in range(ring):
            th = TAU * j / ring
            verts.append(p + r * (R * math.cos(th)) + s * (R * math.sin(th)))
    for i in range(len(pts) - 1):
        a, b = i * ring, (i + 1) * ring
        for j in range(ring):
            j2 = (j + 1) % ring
            faces.append((a + j, b + j, b + j2, a + j2))
    if caps:
        faces.append(tuple(range(ring))[::-1])
        a = (len(pts) - 1) * ring
        faces.append(tuple(range(a, a + ring)))
    return verts, faces


def membrane(pts, thickness=0.04):
    """A flat panel from an ordered loop of 3D points, thickened along the
    loop's own normal. Wings, cloaks, collar fans, frost sheets."""
    pts = [Vector(p) for p in pts]
    c = sum(pts, Vector()) / len(pts)
    n = Vector()
    for i in range(len(pts)):
        a, b = pts[i] - c, pts[(i + 1) % len(pts)] - c
        n += a.cross(b)
    if n.length < 1e-9:
        n = Vector((0, 1, 0))
    n = n.normalized() * (thickness / 2.0)
    verts = [p + n for p in pts] + [p - n for p in pts]
    k = len(pts)
    faces = [tuple(range(k)), tuple(range(k, 2 * k))[::-1]]
    for i in range(k):
        i2 = (i + 1) % k
        faces.append((i, i2, k + i2, k + i))
    return verts, faces


def helix(turns, z0, z1, r0, r1, steps=None, phase=0.0, wobble=0.0):
    """Points up a tapering helix. The lords' serpent bodies ride this."""
    steps = steps or max(24, int(turns * 24))
    pts = []
    for i in range(steps + 1):
        t = i / steps
        a = phase + TAU * turns * t
        r = r0 + (r1 - r0) * t
        z = z0 + (z1 - z0) * t
        if wobble:
            r += math.sin(a * 3.0) * wobble
        pts.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    return pts


def lerp_list(a, b, n):
    return [a + (b - a) * (i / max(1, n - 1)) for i in range(n)]


# ------------------------------------------------------------------ materials
def srgb(r, g, b):
    """An sRGB-PICKED swatch -> the LINEAR triple Base Color actually wants.

    *** THIS EXISTS BECAUSE THE HAZARD IS A CLASS, NOT A NUMBER. ***
    `mat_solid` writes straight into the Principled **Base Color** socket and
    `mat_glow` into **Emission Color**; BOTH ARE LINEAR. A value chosen as
    though it were an sRGB swatch therefore reaches the screen about two stops
    LIGHT, and the error is silent because the render still looks like a
    render. It has now bitten this lane three times and each time it was found
    by LOOKING, never by the numbers:
      - `gable_board` (0.44, 0.36, 0.26) reached the screen as sRGB 177,162,139
        and the game build read it on stream as a flat untextured WHITE gable;
      - `BANNER` at (0.42, 0.10, 0.09) was a dusty pink, not a deep red;
      - `BRONZE` in `inngen` at 0.45 "rendered pale cream, not bronze".
    Patching the three did not remove the trap. Declaring a swatch through this
    function does: the call site now SAYS which space its numbers are in, so a
    reader can no longer guess wrong and neither can the next author.

    A value that was tuned BY EYE against a render is already a linear value -
    it is whatever made the picture right - and must NOT be passed through
    here. Those stay bare tuples and say so at their definition.
    """
    def c(u):
        u = float(u)
        return u / 12.92 if u <= 0.04045 else ((u + 0.055) / 1.055) ** 2.4
    return (c(r), c(g), c(b))


def linear_to_srgb8(rgb):
    """The inverse, in 0-255, so a sweep can PRINT what a value reaches the
    screen as instead of asserting it. Used by the colour-space audit in
    `hallgen`; kept here beside its own forward direction."""
    def c(u):
        u = max(0.0, min(1.0, float(u)))
        return u * 12.92 if u <= 0.0031308 else 1.055 * u ** (1 / 2.4) - 0.055
    return tuple(int(round(c(u) * 255)) for u in rgb[:3])


def _set_input(node, names, value):
    for nm in names:
        if nm in node.inputs:
            try:
                node.inputs[nm].default_value = value
                return True
            except Exception:
                pass
    return False


def mat_solid(name, rgb, rough=0.55, metal=0.08, spec=None):
    """spec, when given, sets the Principled SPECULAR IOR LEVEL - the strength of
    the DIELECTRIC lobe, which is white by construction because a dielectric's
    specular reflection carries the LIGHT's colour and not the surface's. Left
    None it is not touched at all, so every existing caller and every other body
    renders byte-identically. Added 17 Nov for the Greener's copper: see
    tools/art/_metal_read.py for why a tinted METALLIC lobe cannot produce a
    white highlight and so cannot read as polished metal under bare suns."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
        out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), nt.nodes.new('ShaderNodeOutputMaterial'))
        nt.links.new(bsdf.outputs[0], out.inputs[0])
    _set_input(bsdf, ['Base Color'], (rgb[0], rgb[1], rgb[2], 1.0))
    _set_input(bsdf, ['Roughness'], rough)
    _set_input(bsdf, ['Metallic'], metal)
    if spec is not None:
        _set_input(bsdf, ['Specular IOR Level', 'Specular'], spec)
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    return m


def mat_vattr(name, rough=0.55, metal=0.08, spec=None):
    """A Principled whose BASE COLOUR IS THE MESH'S OWN VERTEX COLOUR - the
    Attribute node goes straight into Base Color with nothing in between.

    There is deliberately no tint argument. A tint would mean a multiply node,
    a multiply node is not the pattern the glTF exporter carries out, and a
    material that renders here and exports flat is the worst of the three
    outcomes because only the renders would show the fix. The colour lives in
    the mesh; this material only agrees to show it.
    """
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
        out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'),
                   nt.nodes.new('ShaderNodeOutputMaterial'))
        nt.links.new(bsdf.outputs[0], out.inputs[0])
    at = nt.nodes.new('ShaderNodeAttribute')
    at.attribute_type = 'GEOMETRY'
    at.attribute_name = VCOL_NAME
    nt.links.new(at.outputs['Color'], bsdf.inputs['Base Color'])
    _set_input(bsdf, ['Roughness'], rough)
    _set_input(bsdf, ['Metallic'], metal)
    if spec is not None:
        _set_input(bsdf, ['Specular IOR Level', 'Specular'], spec)
    m.diffuse_color = (1.0, 1.0, 1.0, 1.0)
    return m


def mat_glow(name, rgb, strength=4.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type != 'OUTPUT_MATERIAL':
            nt.nodes.remove(n)
    out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None) or nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    em.inputs['Strength'].default_value = strength
    nt.links.new(em.outputs[0], out.inputs[0])
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    return m
