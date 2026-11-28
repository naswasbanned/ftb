# Blender MCP, Hard-Surface Rules, Modular Kits, and Roblox MeshPart Import

Use this guide for Track B (building sculpted/curved props, weapons, vehicles, modular kits, or VFX meshes in Blender via Python/`bmesh` or Blender MCP, then importing cleanly into Roblox + Rojo).

## 1. Hard-Surface Game Asset Modeling Rules

Apply professional 3D game-asset course principles to every Blender script or model:

- **Even Bevel Segments (2, 4, or 6):** Always use an even number of bevel segments (which produces an odd number of edges). When reducing poly count for low-poly game meshes or LODs, you can dissolve every second interior edge loop without shifting the outer supporting edges or breaking flat 90-degree face shading.
- **Non-Destructive Modifiers Until Export:** Keep Boolean, Mirror, Bevel, and Solidify modifiers live while iterating. Only apply them on a duplicate export copy.
- **Apply Scale Before Booleans and Export:** Non-uniform scale (`scale != (1, 1, 1)`) distorts bevel widths, normals, and boolean cuts. Always apply transforms (`bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)`) before boolean operations and before exporting `.fbx`/`.obj`.
- **Clean Normals and Shading:** Recalculate normals outside, avoid N-gons on curved surfaces, and triangulate on export so Roblox does not auto-triangulate unpredictably.
- **Origin and Facing Contract:** Place the object origin at `(0, 0, 0)` on the floor contact center (or weapon grip center), orient Y-up on export (`-Z` forward for Roblox), and ground from feet/base rather than overhanging blades or cloth.

## 2. Blender Python (`bmesh`) Assembly Rules for AI Agents

Prevent floating, exploded, or misaligned AI-generated Blender assemblies:

1. **Plan Connections First:** Map every joint, contact face, and deliberate `0.01-0.03` unit overlap before emitting `bpy` code.
2. **Never Guess Euler Angles for Struts/Pipes/Legs:** Build angled beams, rails, pipes, and legs directly between two 3D points `p0` and `p1` using vector alignment or `bmesh`.
3. **Measure Verified World Bounds:** Never assume a mesh's size after modifiers or rotations. Compute real world-space bounds (`verify_bounds`) and derive the next part's position from those verified min/max coordinates.
4. **Finalize and Audit:** Deselect all objects before selecting each target, apply rotation/scale, verify zero unintended floating gaps, and check triangle count before export.

```python
import bpy
import bmesh
from mathutils import Vector, Matrix

def verify_bounds(obj):
    """Return world-space (min_vec, max_vec, size_vec, center_vec) for an object."""
    bpy.context.view_layer.update()
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    min_v = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    max_v = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    return min_v, max_v, max_v - min_v, (min_v + max_v) * 0.5

def add_strut_between(name, p0, p1, radius, segments=12):
    """Create a cylinder mesh spanning exact world points p0 -> p1 without Euler guesswork."""
    v0, v1 = Vector(p0), Vector(p1)
    diff = v1 - v0
    length = diff.length
    if length < 1e-5:
        return None
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius,
        radius2=radius,
        depth=length,
    )
    rot_quat = diff.normalized().to_track_quat("Z", "Y")
    mat = Matrix.Translation((v0 + v1) * 0.5) @ rot_quat.to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    return obj

def audit_all(max_tris=8000):
    """Check triangle budget, unapplied scale, and ground contact."""
    total_tris = 0
    issues = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        sx, sy, sz = obj.scale
        if abs(sx - 1) > 1e-3 or abs(sy - 1) > 1e-3 or abs(sz - 1) > 1e-3:
            issues.append(f"Unapplied scale on {obj.name}: {tuple(round(v, 3) for v in obj.scale)}")
        obj.data.calc_loop_triangles()
        total_tris += len(obj.data.loop_triangles)
    if total_tris > max_tris:
        issues.append(f"Triangle count {total_tris} exceeds budget {max_tris}")
    return total_tris, issues
```

## 3. Modular Environment Kit Architecture

When building environments (dungeons, cities, docks, sci-fi corridors, villages), never build one giant unique mesh:

- **Scale Kit Pieces to World Size:** The larger the playable map, the larger the base modular pieces (e.g., whole wall+window sections or full floor bays instead of tiny bricks).
- **Large / Medium / Small Hierarchy:**
  - **Large (Structural):** Floors, walls, corners, roofs, bridges, stairs snapped strictly to a stud grid (`8`, `12`, or `16` studs).
  - **Medium (Architectural Breaks):** Pillars, arches, buttresses, balconies, doorway frames placed over grid seams so modular joins look intentional.
  - **Small (Storytelling & Kitbash):** Crates, pipes, vents, lanterns, rubble, moss, cables placed asymmetrically to break repetition.
- **Hard-Surface vs. Organic Kits:** Snap hard-surface architectural pieces like Lego with clean seam covers; overlap organic kit pieces (rocks, cliffs, foliage, debris) at varied rotations and non-uniform scales to hide seams.
- **Variant Rule:** Whenever the same kit piece appears more than twice simultaneously in one camera frame, create 2 to 3 variants (damaged, weathered, alternate trim) or overlay kitbash props.
- **Trim Sheets and Shared Materials:** Map an entire modular kit onto 1 to 2 shared tileable PBR materials (`MaterialVariant`) plus 1 shared trim sheet (`SurfaceAppearance`, max `1024x1024`) to keep draw calls and mobile memory low.

## 4. Roblox MeshPart Import, Collision, and Mobile Budgets

Follow this checklist when exporting from Blender (`.fbx` or `.glb`) into Roblox Studio and wiring into Rojo:

| Asset Category | Target Triangles | Max Materials / Textures | Collision Setup |
| :--- | :--- | :--- | :--- |
| Small prop / clutter | 300 to 1,500 | 1 | `CanCollide = false` or `Box` |
| Medium prop / furniture | 1,500 to 4,000 | 1 to 2 | `Box` or `Hull` |
| Hero weapon / tool | 3,000 to 8,000 | 1 to 2 | `Box` (or custom hitbox part) |
| Modular building piece | 500 to 3,000 | 1 to 2 (shared trim) | Invisible simple `Part` collision proxy |
| Vehicle / ship hull | 6,000 to 15,000 | 2 to 3 | Separate visual mesh (`CanCollide=false`) + simple physics hull |
| Character / boss rig | 8,000 to 20,000 | 1 to 3 | Standard rig capsule / limb colliders |

### Import Hygiene Steps

1. Export from Blender as `.fbx` (with `Apply Transform` and `Triangulate Faces` enabled; keep unit scale consistent with Roblox studs).
2. Import via Roblox Studio Asset Manager or 3D Importer and verify bounding box size next to an R15 dummy.
3. Attach `SurfaceAppearance` PBR maps (`ColorMap`, `NormalMap`, `RoughnessMap`, `MetalnessMap`, optional `EmissiveMaskContent` with `EmissiveStrength` tuned carefully).
4. Set `RenderFidelity = Enum.RenderFidelity.Automatic` for distance LODs and `CollisionFidelity = Enum.CollisionFidelity.Box` or `Hull` (use `PreciseConvexDecomposition` only when players must walk inside concave geometry).
5. Save the verified asset as `.rbxm` under `ManagedContent/Art/<Category>/` and reference it from a Rojo Luau loader module that attaches VFX attachments, lights, and gameplay attributes.
