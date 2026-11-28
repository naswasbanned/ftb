---
name: roblox-asset-vfx-craft
description: Build detailed 3D models, modular game assets, Blender-to-Roblox MeshParts, environments, and layered VFX for Roblox games using Luau, Rojo, and MCP. Use whenever creating, upgrading, reviewing, or vibecoding Roblox 3D props, weapons, buildings, modular kits, procedural models, Blender bmesh scripts, CSG geometry, PBR materials, ParticleEmitters, Beams, Trails, Mesh VFX, flipbooks, Highlights, or lighting in a Rojo codebase.
---

# Roblox Asset and VFX Craft (v2)

Build production-ready 3D models, modular environment kits, Blender-to-Roblox MeshParts, and multi-layered visual effects for Rojo-managed Roblox projects. Replace boxy programmer art, disconnected AI assemblies, and flat single-emitter particles with planned joints, 3-pass silhouettes, verified bounds, PBR material contrast, and curve-driven VFX.

## When to Use

- Creating or upgrading 3D props, weapons, vehicles, buildings, or modular environment kits in Luau or Blender
- Refactoring basic block-out models ("programmer art") into detailed, multi-pass Roblox assets
- Writing Blender Python (`bmesh`) scripts or Blender MCP workflows targeting Roblox `MeshPart` import
- Designing combat or environmental VFX (slashes, impacts, explosions, spells, trails, beams, flipbooks, mesh VFX, lighting)
- Auditing Roblox models for disconnected parts, Z-fighting, bad pivots, heavy collision, or mobile performance budgets

## Core Workflow

### 1. Pick the Right Asset Track for Rojo

Choose the build pipeline before writing code so assets stay clean in Git and Rojo:

- **Track A - Procedural Luau Factory (Default for Rojo & rapid iteration):** Store parameterized builder modules in `src/ReplicatedStorage/Assets/<Category>/<AssetName>.luau` that return an assembled `Model`. Works directly with Rojo, Git diffs, and Roblox `ProceduralModel` (`OnGenerate`). Ideal for architectural kits, props, furniture, hard-surface gadgets, and parameterized variations.
- **Track B - Blender MCP / Python (`bmesh`) to Roblox `MeshPart`:** Use for organic forms, curved weapon blades, sculpted armor, vehicles, or custom curved VFX slash ribbons that primitives cannot express cleanly. Keep `.blend`/`.fbx` sources under `ManagedContent/Art/` and wrap imported `MeshPart`s in a Rojo Luau loader module that attaches VFX, lighting, sockets, and gameplay attributes.
- **Track C - Rojo `.model.json`:** Use only for lightweight data folders, `Attribute` presets, or `MaterialVariant` registries without geometry math.

### 2. Plan Connections and Budgets Before Modeling

The main reason AI-generated 3D models look floating or "exploded" is guessing raw coordinates. Before writing geometry code:

1. **Write a Connection Manifest:** List every major sub-assembly, its parent part, its contact face (e.g., `Top`, `Front`, `Flush`), and its joint overlap (`0.02` to `0.05` studs) or recess. Always derive child positions from parent half-extents (`parentSize * 0.5`) rather than hardcoded magic numbers.
2. **Lock R15 Scale and Pivot:** Proportion every asset against an R15 character (`5.0` studs tall, `2.0` studs wide; doorways `4.5-5.0 x 7.5-8.0` studs). Place the `PrimaryPart` / origin at the exact ground contact center `(0, 0, 0)` for props/buildings, or grip center for weapons/tools.
3. **Set a Mobile Performance Budget:** Keep standard props under 2K-4K triangles (or 15-40 parts), hero weapons under 5K-8K triangles, and limit each asset to 1-3 distinct materials/textures. Strong silhouette first, clean collision second, micro-details third.

### 3. Build 3D Geometry in Three Detail Passes

Never stop at a block-out. Progress every asset through three explicit passes:

1. **Pass 1 - Primary Massing (Silhouette):** Build the big, readable volumes that identify the object from 40+ studs away. Verify proportions against R15 scale.
2. **Pass 2 - Secondary Forms (Silhouette Breaks):** Break flat boxes with bevels, chamfers, overhangs, recessed frames, tapered limbs, arches, and struts.
   - In Luau: combine `WedgePart`, `CornerWedgePart`, `Cylinder`, `Ball`, `GeometryService:SubtractAsync` / `UnionAsync` (wrapped in `pcall`), and vector-aligned segmented curves (`CFrame.lookAt`, never guessed Euler angles).
   - In Blender (`bmesh`): use even bevel segments (2, 4, or 6) so flat supporting edges stay locked during low-poly decimation/baking; keep booleans live until export prep; apply scale before booleans and export; build struts/pipes/legs directly between start and end vectors.
3. **Pass 3 - Tertiary Micro-Details (Greebles and Seam Covers):** Add visual anchors where surfaces meet: trim strips, corner brackets, rivets, hinges, vents, handles, and emissive indicators. Offset overlapping trim by `0.02` to `0.05` studs so coplanar faces never Z-fight.

Read `references/luau-modeling-patterns.md` for R15 scale tables, Luau `AssetBuilder` helpers, CSG, and programmatic bounds/overlap auditing.
Read `references/blender-meshpart-pipeline.md` for Blender MCP/`bmesh` rules, modular kit design (Large/Medium/Small hierarchy), trim sheets, and Roblox `MeshPart` import standards.

### 4. Apply Color Discipline, Material Contrast, and Lighting

- **60-30-10 Palette Rule:** Assign 60% of surface area to a muted primary base, 30% to a contrasting structural secondary tone, and 10% to high-contrast accents or `Neon` emissive details. Avoid pure saturated RGB (`255, 0, 0`) or pure black (`0, 0, 0`).
- **3-Material Minimum:** Pair at least three surface responses per hero asset, such as matte base (`Concrete`, `SmoothPlastic`, `WoodPlanks`), metallic hardware (`Metal`, `DiamondPlate`), and translucent or glowing accents (`Glass`, `ForceField`, `Neon`).
- **PBR and Trim Reuse:** Use `SurfaceAppearance` (color, normal, roughness, metalness, emissive mask) on `MeshPart`s and `MaterialVariant` under `MaterialService` for tiled architectural parts. Share one trim sheet or material palette across a modular kit instead of unique textures per prop.
- **Asset Lighting:** Pair every `Neon` emitter (lamps, runes, screens) with a matching `PointLight`, `SpotLight`, or `SurfaceLight`. Enable `Shadows = true` only on key lights.

### 5. Build Multi-Layered VFX (Combat, World, and Mesh VFX)

Never ship a single default `ParticleEmitter`. Build every effect from 3 to 5 synchronized layers on the client (triggered via `RemoteEvent` with position/direction/ID):

1. **Core Flash and Light:** Ultra-short `LightEmission = 1` burst (`0.05-0.15s`) paired with a `PointLight` tweening `Brightness` to `0`.
2. **Primary Shape (Mesh VFX, Curved Beam, or Shockwave):** Expanding `Neon` shockwave or Blender-exported curved ribbon `MeshPart` (with animated texture frames or flipbook), OR layered semicircular `Beam`s parented to one rotating pivot `Attachment`.
3. **Directional Energy and Sparks:** `VelocityParallel` particles with `Squash`, high initial `Speed` (`60-100`) + high `Drag` (`5-7`), and hot-to-cool `ColorSequence`.
4. **Volume, Smoke, and Debris:** Slower `LightInfluence = 0.8` smoke/dust plus gravity-affected debris (`Acceleration.Y = -30`) using delayed transparency fade-out (`0 -> 0` at `t=0.5` -> `1` at `t=1.0`).
5. **Impact Feedback:** Reversing `Highlight` pulse (`EasingStyle.Circular`, `reverses = true`), sound effect, and optional camera impulse.

Read `references/vfx-and-lighting-recipes.md` for exact Roblox VFX math (`Speed = 0.01` for `VelocityPerpendicular`, `CurveSize = D * 2/3` semicircular beam formula, `175` degree pivot sweep, `ZOffset` micro-layering, flipbooks, and leak-free cleanup).

### 6. Run Blocking Structural and Visual QA Gates

An asset or effect is not done when the code compiles. Always verify both gates:

1. **Structural Gate (Automated):** Run the bounds/overlap audit (`auditModel` in Luau or `audit_all` in Blender) to confirm:
   - `PrimaryPart` / origin sits at ground contact or grip center and `model:PivotTo()` works cleanly.
   - Zero unintended floating gaps between connected parts and zero coplanar Z-fighting faces.
   - All purely decorative parts and VFX carriers have `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, and `CastShadow = false` (for tiny parts).
   - Static props are `Anchored = true`; movable props/weapons are `Anchored = false`, `Massless = true` on details, and welded via `WeldConstraint` to `PrimaryPart`.
   - Complex unions/meshes use `Box` or `Hull` `CollisionFidelity` (or an invisible simple collision proxy).
   - One-shot VFX sets `Enabled = false`, emits via `Emit(count)`, and cleans up after `maxLifetime + 0.15s`.
2. **Visual Gate (In-Engine Inspection):** Spawn the asset or trigger the VFX in Roblox Studio (via Rojo or Studio MCP) under realistic `Lighting` (`Atmosphere`, subtle `BloomEffect`, `ColorCorrectionEffect`) in both **daytime and nighttime** views from player-camera distance. Fix scale, alignment, glow blowout, or particle clumping before finishing.

## Gotchas

- **`VelocityPerpendicular` Disappearing Particles:** Setting `Speed = NumberRange.new(0)` on a `VelocityPerpendicular` `ParticleEmitter` causes particles to vanish. Always use `NumberRange.new(0.01)` for stationary flat slashes or shockwaves.
- **`180` Degree CFrame Rotation Flips:** Tweening a slash pivot attachment by exact `180` degrees can interpolate backwards. Sweep by `170` to `175` degrees (or chain two shorter tweens).
- **Faulty Cylinder / Strut Rotations:** Guessing Euler angles for angled cylinders, pipes, or legs causes misaligned joints. Compute transforms from start and end vectors (`CFrame.lookAt` in Luau with `90` degree Y correction for Roblox X-axis cylinders, or `bmesh` in Blender).
- **Z-Fighting Shimmer:** Coplanar faces flicker in Roblox rendering. Always recess or protrude trim, panels, and decals by `0.02` to `0.05` studs, and layer overlapping particles with tiny `ZOffset` steps (`0.001` to `0.05`).
- **Runtime CSG Lag:** `GeometryService:UnionAsync` and `SubtractAsync` are asynchronous and expensive. Run CSG once at asset build/cache time, never per frame or on rapid combat hits.
- **Premature VFX Cleanup:** Destroying a VFX carrier before `maxLifetime` cuts live particles mid-air. Always compute the maximum `EmitDelay + Lifetime.Max` across all descendants before calling `task.delay`.
- **Highlight Instance Cap:** Roblox limits concurrent active `Highlight` instances in a scene. Destroy hit-flash highlights immediately after their short tween completes.
- **Rojo Sync Collisions:** Never mix hand-edited Studio-only instances inside a Rojo-managed folder without `.meta.json` (`ignoreUnknownInstances: true`). Keep procedural Luau in `src/` and exported `.rbxm` meshes in a dedicated art folder.
