# Feed the Beast — Design Spec

> Audience: the coding agent implementing this in a Rojo-managed Roblox project.
> Purpose: one source of truth for how the game **looks and feels**. Follow this file when building UI, beasts, world dressing, and effects. Where something is marked **[ASSUMPTION]**, the owner has not decided it yet. Implement it as a tweakable constant and flag it in the PR notes.

---

## 1. Game Summary

**Feed the Beast** is a Roblox game about raising a beast and sending it into battle.

Core loop:

1. **Feed** the beast (food items, resources) to earn growth/XP.
2. The beast **evolves** through tiers (it visibly grows and changes).
3. **Battle** other beasts / bosses with it to earn rewards.
4. Spend rewards in the **shop**, **upgrades**, and **skills** to grow stronger, then repeat.

**Beast ownership (decided):** beasts are **collectible**. The player owns many beasts but fields a **team of 3 active beasts** at a time. Battles are **3v3 team fights**. Each beast has its own growth/evolution progress. Launch scope is **PvE first** (level select, bosses); PvP Arena and leaderboards are **Phase 2**.

**Currencies (decided):** **Coins** (soft), **Gems** (premium), **Energy** (stamina/action resource).

**Platforms (decided):** mobile and PC have **equal priority**.

### Visual pillars

| Pillar | Meaning |
|---|---|
| **Cartoon medieval** | Chunky, friendly, storybook-fantasy. Think wooden signs, red banners, iron brackets, leafy trim. Not grimdark. |
| **Readable at a glance** | Big shapes, thick dark outlines, high contrast, bold numbers. Must read on a phone screen. |
| **Juicy** | Everything bounces, pops, glows, and counts up. Feeding and leveling must feel rewarding. |
| **Beasts are the stars** | The beast is always the visual focus. UI frames it and never covers it. |

---

## 2. Reference Material

Two reference sheets were provided by the owner. Use them as **style references only**.

### 2.1 UI reference: "Window & Elements" sheet (cartoon medieval UI kit)

Key traits to reproduce:

- **Wooden plank panels** with a warm tan/cream face, a darker wood border, and iron/steel corner brackets and rivets.
- **Red heart-shaped ribbon/banner** at the bottom (and sometimes top) of panels, with **green leaf sprigs** tucked at the corners.
- **Title plaques**: bold yellow text with a thick dark-brown outline, sitting on a small wood-and-metal tab at the top of each panel.
- **Round red close button** (white X) pinned to the top-right corner.
- **Shop awning**: red-and-white striped canopy across the top of the shop window.
- **Pill buttons**: white/cream rounded buttons with dark outline and a metal cap (Resume / Options / Exit).
- **Currency pills**: coin / gem / energy icon in a round badge on the left of a dark-wood pill showing the amount.
- **Bars**: wood-framed progress/stat bars with a glossy fill (pink = health, cyan = energy, grey = shield, yellow = loading).
- **Level tiles**: small wooden shields with a number and 1–3 stars beneath; locked tiles are grey-metal with a padlock.
- **Achievement toast**: wooden plaque with skull icon, a small header ribbon, and a points line.
- **Red ribbon strips**: reusable banner shapes (4 variants, left/right notches) for headers and labels.
- Everything has a **thick, dark outline**, **flat cel shading with one soft highlight**, and **rounded corners**.

> ⚠️ The reference image carries a stock-site watermark. **Do not import or trace it.** Recreate the look from scratch or with properly licensed/own assets.

### 2.2 Creature reference: painterly dark-fantasy beast sheet

The sheet shows seven creature archetypes:

1. Armored knight (tall helm, red cloak, tower shield, greatsword)
2. Knight riding a feathered, armored giant bird
3. Spiny-maned tusked boar (curved ivory tusks, glowing eyes, long bristle mane)
4. Hooded skull-faced sludge creature (slime body, spiked shield, arrow in head)
5. Armored coiled serpent / worm (segmented body, lightning-yellow eye glow, horned head, claw tail)
6. Fanged mushroom monster (toothy cap, chained stem, root tentacles, antenna lure)
7. Rose-headed humanoid (rose bloom for a head, thorn vines, round spiked shield, sickle)

**Important adaptation:** the sheet is *gritty and painterly*. The game is *cartoon medieval*. Keep each creature's **silhouette, signature features, and color identity**, but restyle:

- Rounder, chunkier proportions (larger head and feet, shorter limbs).
- Thick dark outline, flat cel shading, one highlight blob.
- Softer, more saturated colors; fewer tiny details; no gore.
- Friendlier faces (big expressive eyes) on the player's beasts; enemy beasts get angrier brows, but are never scary-realistic.

---

## 3. Color Palette

Define all colors once in `Theme.lua` (see §11). **Never hardcode hex values in feature code.** Hex values are approximations sampled from the references; tune in Studio.

### 3.1 UI palette

| Token | Hex | Use |
|---|---|---|
| `BgDeep` | `#4A2F1B` | Dimmer behind modals, screen backgrounds |
| `WoodLight` | `#F2C98A` | Panel face (parchment-wood) |
| `WoodMid` | `#C98A4B` | Panel borders, plank grain |
| `WoodDark` | `#7A4A26` | Pill backgrounds, inset wells, borders |
| `Outline` | `#2A140A` | All outlines and text strokes |
| `Gold` | `#FFD21F` | Title text, coins, star fill |
| `GoldShadow` | `#F28B1B` | Bottom of gold gradient, text drop |
| `Ribbon` | `#D8232A` | Banners, close button, primary accent |
| `RibbonDark` | `#8E1218` | Ribbon shading / pressed state |
| `Leaf` | `#3E9B3F` | Leaf trim, positive/confirm |
| `LeafDark` | `#1F6B2A` | Leaf shading |
| `Metal` | `#C9CED6` | Brackets, rivets, pill caps |
| `MetalDark` | `#7C8594` | Locked tiles, metal shading |
| `Cream` | `#FFF1D0` | Body text on dark, button faces |
| `TextDark` | `#4B2A12` | Body text on light wood |
| `Health` | `#FF5C8A` | Health bar fill |
| `Energy` | `#38C8F5` | Energy / mana bar fill |
| `Shield` | `#AEB6C4` | Shield bar fill |
| `Danger` | `#E8412B` | Damage numbers, warnings |
| `Success` | `#5FCB4B` | Confirm, heal numbers |

### 3.2 Rarity palette

| Rarity | Hex |
|---|---|
| Common | `#B8C1CC` |
| Uncommon | `#5FCB4B` |
| Rare | `#3FA2F5` |
| Epic | `#A55BE8` |
| Legendary | `#FFB020` |
| Mythic | `#FF4B6E` |

Rarity is shown by **card border color + a soft glow + a small gem/ribbon**, never by color alone (accessibility: also vary the border thickness/icon).

### 3.3 Creature palette (from the beast sheet, saturated for cartoon)

| Name | Hex | Used on |
|---|---|---|
| Teal Scale | `#2F8F86` | Serpent, bird feathers, armor |
| Plum Hide | `#6B4468` | Boar body |
| Bone Ivory | `#EBD9A6` | Tusks, horns, skulls, claws |
| Bog Green | `#93AE6B` | Slime creature |
| Ember Brown | `#B05A2E` | Mushroom cap, leather, wood |
| Rose Red | `#C8452E` | Rose head |
| Spark Yellow | `#FFE14A` | Lightning/eye glow |
| Ghost Blue | `#8FD8FF` | Spectral eye glow |

---

## 4. Typography

Use Roblox built-in fonts so no uploads are required.

| Role | Font | Notes |
|---|---|---|
| Panel titles, big banners | `Enum.Font.LuckiestGuy` | Gold gradient + thick outline |
| Buttons, labels, numbers | `Enum.Font.FredokaOne` | Cream or gold, outlined |
| Body / descriptions | `Enum.Font.FredokaOne` (smaller) or `Gotham` | Dark brown on light wood; must remain legible |

**Text rules**

- Every text label on a colored/busy background gets a **`UIStroke`** (`Color = Outline`, `Thickness` 2–3 for titles, 1.5–2 for labels, `ApplyStrokeMode = Contextual`).
- Titles get a **`UIGradient`**: top `Gold` → bottom `GoldShadow` (Rotation = 90).
- Numbers (coins, damage, XP) use `FredokaOne` and always animate when they change (§9).
- Minimum on-screen text size: **16 px equivalent on mobile**. Use `TextScaled` with `UITextSizeConstraint` (MinTextSize 14, MaxTextSize set per element).

---

## 5. UI System

### 5.1 General rules

- **Mobile and PC have equal priority.** Every screen must work with touch and with mouse/keyboard from the start: touch targets ≥ 44 px, hover effects are enhancements only (never the sole way to see information), tap/click parity everywhere. Test at phone portrait, phone landscape, tablet, and 1080p desktop.
- **Scale-based layout** (`UDim2` scale) with `UIAspectRatioConstraint` on panels. Use offset only for borders and strokes.
- Wrap each screen's root in a **`UIScale`** driven by viewport size (target design resolution **1920×1080**, clamp 0.55–1.25) so phones, tablets, and desktops all look right.
- Respect safe areas (`ScreenGui.ScreenInsets = DeviceSafeInsets`). Keep touch targets ≥ **44×44 px** equivalent.
- **Never use default Roblox grey/black UI.** Disable default CoreGui elements that are replaced by custom ones (backpack, player list, health) via `StarterGui:SetCoreGuiEnabled`.
- One `ScreenGui` per screen, named after the screen (e.g. `ShopGui`). `ResetOnSpawn = false`, `ZIndexBehavior = Sibling`.
- Modals open over a `BgDeep` dim layer at 0.45 transparency with a click-to-dismiss catcher (unless the modal is blocking, like Warning).

### 5.2 Asset strategy (art may not exist yet)

Build every component through **one factory function** so art can be swapped later:

- **Phase A (placeholder, no uploaded art): CONFIRMED starting approach.** build with `Frame` + `UICorner` + `UIStroke` + `UIGradient`, flat wood colors, a simple ribbon made from a rotated frame/rounded rect, and emoji-free vector-ish icons from `Frame`s. This must already look *on style*.
- **Phase B (art-ready):** the factory reads `Assets.UI.PanelFrame` etc. (`rbxassetid://…`) and uses `ImageLabel` with `SliceCenter` (9-slice) and `ScaleType = Slice`. If an asset ID is `nil`, fall back to Phase A.
- All asset IDs live in **one module** (`shared/Assets.lua`). No IDs inline.

### 5.3 Component catalogue

For each component, build a reusable function in `src/client/ui/components/`. Props are suggestions.

#### Panel (`Panel`)
- Face `WoodLight`, border `WoodMid`/`WoodDark`, outer `Outline` stroke (3 px), corner radius ~14 px.
- **Metal corner brackets + 4 rivets** (`Metal`, small circles with a `MetalDark` ring).
- **Bottom ribbon**: heart-shaped red notch at bottom center overlapping the border (`Ribbon`, with `RibbonDark` shadow).
- **Leaf sprigs** at the 4 corners (`Leaf`/`LeafDark`, 2–3 pointed leaves each).
- Optional **title plaque** centered on the top edge (see `TitlePlaque`).
- Optional **close button** top-right.

#### TitlePlaque (`TitlePlaque`)
- Small wood tab with a metal clasp, straddling the panel's top edge.
- Text: `LuckiestGuy`, gold gradient, `Outline` stroke thickness 3.

#### Close button (`CloseButton`)
- 36–44 px circle, `Ribbon` fill, `Cream` thick X, `Outline` stroke 2.5.
- Hover: scale 1.1 + brighter. Press: scale 0.9 + `RibbonDark`.

#### Primary / secondary buttons (`PillButton`)
- **Primary** (Resume, Okay, Buy): `Cream` face, `Outline` stroke, `Metal` end-caps, text `FredokaOne` `TextDark`.
- **Confirm (green)**: face `Leaf`. **Destructive (red)**: face `Ribbon`.
- States: Idle, Hover (scale 1.06), Pressed (scale 0.94 + 2 px down), Disabled (desaturated, 0.6 transparency, no tween), Loading (spinner leaf).

#### Currency pill (`CurrencyPill`)
- Round icon badge (coin = `Gold`, gem = `Energy`/purple, energy = `Energy`) overlapping the left of a `WoodDark` pill.
- Right side: small green **+** button for "buy more" where applicable.
- Number text `FredokaOne`, `Cream`, stroke 2. Count-up tween on change.

#### Stat bar (`StatBar`)
- Wood frame, `WoodDark` inset well, fill uses rounded ends and a glossy `UIGradient` (lighter top).
- Types: Health (`Health`), Energy (`Energy`), Shield (`Shield`), XP (`Gold`), Loading (`Gold`).
- Left icon badge (heart / bolt / shield / star). Optional number overlay.
- Fill changes tween 0.25 s (`Quad Out`); damage leaves a pale "ghost" chunk that drains 0.4 s later.

#### Item/skill card (`ItemCard`)
- Small wooden plaque, icon centered, price/level strip at the bottom (coin or gem icon + number).
- **Rarity** border color + corner gem (see §3.2).
- States: Normal, Hover (lift 4 px + glow), Selected (gold outline pulse), Locked (grey-metal + padlock), Owned (green check ribbon).

#### Tabs (`TabBar`)
- Wood pill group (e.g. `items | power ups | locked`). Active tab: `WoodLight` + `Outline` + slight raise; inactive: `WoodDark`.

#### Level tile (`LevelTile`)
- Wooden shield, number in `LuckiestGuy`, 1–3 stars below (`Gold` filled, `MetalDark` empty). Locked: grey metal + padlock.

#### Ribbon (`Ribbon`)
- Four variants: left-notch, right-notch, double-notch, wavy. `Ribbon` fill, `RibbonDark` fold shadow, `Outline` stroke. Used for headers, "NEW!", "LEVEL UP!", "VICTORY".

#### Achievement toast (`AchievementToast`)
- Wooden plaque with icon (skull, star, etc.), small header ribbon "achievement unlocked", title in gold, points line in cream.
- Slides in from the top, holds 3 s, slides out. Queue them; never stack more than 2 at once.

#### Tooltip (`Tooltip`)
- Dark wood bubble with cream text and a small tail. Appears on hover (desktop) or long-press (mobile).

#### Shop awning
- Red/white striped scalloped canopy across the top of the Shop panel (6–8 stripes). Hang the title plaque beneath it.

### 5.4 Screen catalogue

Build these screens using the components above.

| Screen | Contents |
|---|---|
| **HUD** | Top-left: the 3 active beast portraits (selected one enlarged) with name, level and XP bar. Top-right: Coins, Gems, Energy pills. Bottom-center: Feed button (large) + quick-slot food bar. Right side: Battle, Shop, Upgrades, Skills, Settings icon buttons (round wooden). Left: quest/achievement tracker (small). |
| **Feed** | Beast centered. Food items as `ItemCard`s in a bottom tray. Tapping/dragging food onto the beast triggers the feed animation. XP bar fills with count-up. |
| **Team & Collection** | Collection grid of owned beasts as `ItemCard`s (rarity borders, tier badge, level). Top strip: **3 active team slots** (drag or tap to assign). Filters by species/rarity; locked silhouettes for undiscovered beasts. |
| **Beast Info** | Panel: beast render, stats (Health, Attack, Speed, Appetite), evolution tier track, skills row, "Evolve" ribbon button (disabled until ready). |
| **Battle HUD** | Top: three compact stat bars per side (player team of 3 on the left, enemy team on the right) with portraits, names and levels; the currently targeted/selected beast gets a gold outline. Center-top: round/timer plaque. Bottom: 3–4 skill buttons with cooldown sweep. Floating damage numbers. |
| **Victory / Defeat** | "Level Completed" style panel: big ribbon "VICTORY!", 1–3 stars popping in, reward rows (gems, time, score, XP), buttons: Next, Replay, Home. Defeat = grey-tinted ribbon "DEFEATED". |
| **Shop** | Awning panel; tabs `items / power ups / locked`; 3-wide card grid with arrows; currency strip at the bottom. |
| **Upgrades** | List of rows: icon, name, segmented level bar, cost button with currency icon. |
| **Skills** | 4×N grid of skill icons; locked ones padlocked; tap shows tooltip + unlock button. |
| **Level Select / World Map** | Tile grid of battles/areas with stars; optional parchment map with pins. |
| **Highscore / Leaderboard** *(Phase 2, ships with PvP)* | Rows with rank medal, avatar circle, name, score pill; refresh button at bottom. |
| **Options** | Sliders (sound, music) in wood bars; toggle chips (anti-alias style "2x/4x/8x" chips become graphics quality). |
| **Pause / Warning** | Stacked pill buttons (Resume, Options, Exit); Warning modal with a body-text parchment and Nope/Okay pills. |
| **Loading** | Full-screen wood/forest backdrop, beast silhouette, "loading" plaque with yellow progress bar, tips line. |

---

## 6. Beasts

### 6.1 Player beast evolution

The player's beast grows when fed. Each tier changes the **model scale, silhouette, accessories, and aura**.

| Tier | Name | Scale | Visual changes |
|---|---|---|---|
| 1 | Hatchling | 1.0× | Round, soft, tiny horns/spikes, big eyes, no armor |
| 2 | Juvenile | 1.6× | Longer limbs, small horns, a leather strap/collar |
| 3 | Adult | 2.4× | Armored shoulder plates, bigger horns/tusks, light aura |
| 4 | Elder | 3.4× | Full armor pieces, glowing eye accents, particle aura |
| 5 | Titan | 5.0× | Crown/horns flair, glowing runes, strong aura, ground shockwave on steps |

The **1.0× to 5.0× growth range is confirmed**. Tier XP thresholds and exact per-tier scales between the ends are still **[ASSUMPTION]** placeholders (playtest values). Keep them in `shared/config/BeastConfig.lua`.

Because Titans reach 5× and battles are 3v3 (six beasts on screen), handle size like this **[ASSUMPTION, recommended]**:
- **Hub/Feed screens** use the true tier scale.
- **Battle** uses a compressed display scale, e.g. `battleScale = 1 + (tierScale - 1) * 0.5`, so a Titan still looks biggest but does not crowd out the other beasts. Keep the formula in config.
- `CameraController` frames the combined bounding box of all active beasts.

Visual feedback during feeding:
- **Eat**: mouth open → chomp → squash-and-stretch (scale Y 0.9 / X 1.1 then back).
- **Burp/happy** puffs, hearts or sparkles on each feed.
- **Growth pulse**: a quick whole-body scale overshoot (1.0 → 1.15 → 1.0) when XP is gained; big flash + ribbon "LEVEL UP!" on a tier change.

### 6.2 Species roster (derived from the creature reference)

Each species is **a recolorable/re-skinnable base** with the signature features kept. **Decided:** the names below are kept as placeholders. Store all species and tier names in `BeastConfig.lua` and never hardcode them in UI or logic, so they are easy to rename later.

| Species | Based on | Signature features to keep | Palette |
|---|---|---|---|
| **Tusk Boar** | Spiny boar | Curved ivory tusks, long bristle mane/back spikes, glowing eyes | Plum Hide, Bone Ivory |
| **Thunder Wyrm** | Armored serpent | Segmented body, horned head, claw tail, yellow lightning eye glow | Teal Scale, Spark Yellow |
| **Maw Cap** | Mushroom | Fanged cap, chained stem, root tentacles, antenna lure | Ember Brown, Bone Ivory |
| **Bog Wraith** | Skull slime | Skull face with ghost-blue eye, slime body, spiked shield | Bog Green, Ghost Blue |
| **Thornling** | Rose-head | Rose bloom head, thorn vines, round spiked shield, sickle | Rose Red, Leaf, Plum |
| **Iron Warden** | Knight | Tall pointed helm, red cloak, tower shield, greatsword | Metal, Ribbon red |
| **Cockatrice Mount** | Bird rider | Giant feathered bird, plated head, rider silhouette | Teal Scale, Metal |

### 6.3 Beast modeling rules (Roblox implementation)

- Build beasts as **rigged `Model`s** (Motor6D or R15-like custom rig) with a `PrimaryPart`. Name parts consistently: `Head`, `Body`, `Jaw`, `Tail`, `LegFL/FR/BL/BR`, `Horns`, `Eyes`.
- Prefer **SmoothPlastic + MeshParts** with vertex-colored or `Color3`-tinted materials. Chunky proportions. Keep part count per beast **under ~150**.
- Add a **`Highlight`** (OutlineColor = `Outline`, OutlineTransparency 0, FillTransparency 1, DepthMode `Occluded`) to every beast and key prop to get the cartoon outline.
- Eyes: two big white parts with dark pupils and a tiny highlight; swap to angry/happy/sleepy via `Decal`/texture or part rotation.
- Every beast needs these animations: **Idle, Walk, Eat, Happy, Attack1, Attack2, Hurt, Faint, Evolve**.
- All scale changes go through one helper (`BeastScaler`) that scales the model around its PrimaryPart and keeps feet on the ground.

### 6.4 Rarity & variants

- Variants are color/material swaps and extra accessory pieces, not new meshes.
- Rarity visuals: Common none; Uncommon faint sparkle; Rare colored eye glow; Epic aura particles; Legendary aura + trail + unique idle flourish; Mythic all of the above + ground ring.

### 6.5 Team of 3 (3v3)

- The player's **3 active beasts** stand in a staggered line (front, middle, back) on the left; enemies mirror on the right. Keep spacing wide enough that outlines never overlap.
- Each active beast has a floating **mini stat bar** (health + energy) and a small **tier/level badge** above its head.
- A **selected beast** (the one the player is commanding or targeting) gets a gold `Highlight` outline pulse and a ground ring; others use the normal dark outline.
- Team-wide feedback (victory cheer, defeat faint) plays staggered by 0.15 s per beast.
- Collection and rarity visuals (§6.4) must stay readable when three beasts are shown at once, so cap aura particle counts per beast in battle.

---

## 7. World & Environment

**Setting:** a cartoon medieval kingdom: wooden palisades, thatched roofs, banners, torches, stone arches, lush forest, and a rocky battle arena.

### 7.1 Zones (decided: 5 zones)

| Zone | Purpose | Look |
|---|---|---|
| **Beast Den (hub)** | Feeding, evolving, shop | Warm wooden hall/yard, hay, lanterns, striped market stalls |
| **Training Meadow** | Early battles | Bright grass, flowers, wooden fences |
| **Dark Woods** | Mid battles | Teal-purple foliage, mushrooms, mist |
| **Ruined Keep** | Late battles | Grey stone, red banners, ember light |
| **Arena** | Boss fights at launch; PvP in Phase 2 | Circular wooden-and-stone ring, spectator banners |

### 7.2 Style rules

- **Chunky, low-detail geometry**; rounded forms; exaggerated scale (big doors, huge mushrooms, oversized props).
- Materials: `SmoothPlastic`, `Wood`, `WoodPlanks`, `Grass`, `Slate`/`Cobblestone` (sparingly). Use saturated, slightly warm colors. Avoid realistic PBR textures.
- **Red banners with the leaf-trim motif** are the unifying decoration (matches the UI).
- Props repeat the UI language: wooden signs with iron brackets, striped awnings, leafy corners.

### 7.3 Lighting (set in a server script on start)

```lua
-- ServerScriptService/Server/Lighting.server.lua  (values are starting points)
local Lighting = game:GetService("Lighting")
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.6
Lighting.Ambient = Color3.fromRGB(120, 105, 95)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 140, 130)
Lighting.ColorShift_Top = Color3.fromRGB(255, 235, 200)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.2
Lighting.ShadowSoftness = 0.35
-- Add (create if missing):
--   ColorCorrectionEffect  Saturation 0.25, Contrast 0.1, TintColor warm (255,245,230)
--   BloomEffect            Intensity 0.25, Size 24, Threshold 1.0
--   Atmosphere             Density 0.25, Offset 0.1, Color warm sky tint, Haze 1.0
--   SunRaysEffect          Intensity 0.05
```

Set `Lighting.Technology` to **ShadowMap** or **Future** in Studio (not scriptable). Keep the mood **bright and warm**, with only the Dark Woods/Ruined Keep shifting cooler/moodier.

---

## 8. Combat Presentation

- **Camera**: slightly high third-person/three-quarter view during battle, with a smooth framing tween so all six beasts (3v3) stay in frame.
- **Hit feedback**: hit-stop 60–90 ms, screen shake (small, 0.15 s), brief white flash on the target, knockback squash.
- **Damage numbers**: `FredokaOne`, thick `Outline` stroke, float up 2 studs and fade over 0.8 s. Colors: normal `Cream`, crit `Gold` + larger + starburst, heal `Success`, weakness/strong `Danger`.
- **Skill VFX**: shaped, stylized particles (stars, swooshes, lightning zigzags). Avoid realistic smoke/fire textures. Telegraph big attacks with a red ground ring.
- **Status icons** above the stat bar: small round wood badges.
- **Victory**: confetti of leaves + stars, beast celebrates, ribbon "VICTORY!" drops in with a bounce, stars pop one by one.
- **Defeat**: soft desaturation, beast faints (not violent), ribbon "DEFEATED", offer Retry/Home.

Content rating: **all-ages**. No blood or gore. Skull imagery only as stylized icons (achievements, Bog Wraith).

---

## 9. Motion & "Juice"

Use `TweenService`. Define a single `Motion` module with named presets.

| Interaction | Animation |
|---|---|
| Panel open | Scale 0.8 → 1.0, transparency 1 → 0, 0.28 s, `Back` / `Out` |
| Panel close | Scale 1.0 → 0.9, fade out, 0.18 s, `Quad` / `In` |
| Button hover | Scale 1.06, 0.12 s, `Quad` / `Out` |
| Button press | Scale 0.94, 0.06 s; release overshoot 1.04 → 1.0, `Back` / `Out` |
| Ribbon drop-in | Slide from -40 px + scale 0.9 → 1.0, `Bounce` / `Out`, 0.45 s |
| Stars pop | Each star 0 → 1.3 → 1.0, 0.3 s `Back`, staggered 0.18 s |
| Currency change | Count-up over 0.5 s (`Quad` / `Out`) + icon bounce + small "+N" floater |
| Coin collect | Coin icons arc from source to the HUD pill, 0.6 s, pill pulses on arrival |
| Locked item tap | Horizontal shake ±6 px, 0.25 s + soft "nope" sound |
| Toast | Slide in 0.35 s, hold 3 s, slide out 0.25 s |
| Idle attention (Feed/Evolve buttons) | Gentle 1.0 ↔ 1.05 scale pulse, 1.2 s loop |

Rules: animate **transform/transparency**, not layout every frame; cancel tweens on destroy; respect a `ReducedMotion` setting that disables shakes and shortens tweens.

---

## 10. Audio direction (decided: orchestral fantasy)

- Music: **orchestral fantasy**: strings, woodwinds, brass, harp, and timpani. Hub/Feed music is warm and gentle (pizzicato strings, flute, harp). Battle music is heroic and driving (brass, low strings, timpani). Boss and Titan evolution moments use full-orchestra swells. Keep it heroic but not grim so it still suits the cartoon visuals.
- UI: soft wooden "clunk" on click, coin "ting", satisfying "pop" for star reveals, a horn fanfare for victory and evolution.
- Beast: cute chomp/munch on feeding, species-specific roars/squeaks.
- All sound IDs in `shared/Assets.lua`; volume groups: `Music`, `SFX`, `UI`, controlled by the Options sliders.

---

## 11. Rojo Project Structure

```
feed-the-beast/
├─ default.project.json
├─ aftman.toml / rokit.toml
├─ DESIGN.md              <- this file
└─ src/
   ├─ shared/             -> ReplicatedStorage.Shared
   │  ├─ Theme.lua
   │  ├─ Assets.lua
   │  ├─ Motion.lua
   │  └─ config/
   │     ├─ BeastConfig.lua
   │     ├─ FoodConfig.lua
   │     └─ RarityConfig.lua
   ├─ server/             -> ServerScriptService.Server
   │  ├─ Lighting.server.lua
   │  ├─ BeastService.lua
   │  ├─ FeedService.lua
   │  ├─ BattleService.lua
   │  └─ DataService.lua
   └─ client/             -> StarterPlayer.StarterPlayerScripts.Client
      ├─ init.client.lua
      ├─ ui/
      │  ├─ components/   (Panel, PillButton, StatBar, ItemCard, Ribbon, ...)
      │  └─ screens/      (Hud, Shop, BeastInfo, BattleHud, Victory, ...)
      └─ controllers/     (BeastController, CameraController, FxController)
```

`default.project.json`:

```json
{
  "name": "feed-the-beast",
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "Shared": { "$path": "src/shared" }
    },
    "ServerScriptService": {
      "Server": { "$path": "src/server" }
    },
    "StarterPlayer": {
      "StarterPlayerScripts": {
        "Client": { "$path": "src/client" }
      }
    }
  }
}
```

### 11.1 `Theme.lua` (single source of style truth)

```lua
--!strict
local Theme = {}

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

Theme.Color = {
	BgDeep = hex("#4A2F1B"),
	WoodLight = hex("#F2C98A"),
	WoodMid = hex("#C98A4B"),
	WoodDark = hex("#7A4A26"),
	Outline = hex("#2A140A"),
	Gold = hex("#FFD21F"),
	GoldShadow = hex("#F28B1B"),
	Ribbon = hex("#D8232A"),
	RibbonDark = hex("#8E1218"),
	Leaf = hex("#3E9B3F"),
	LeafDark = hex("#1F6B2A"),
	Metal = hex("#C9CED6"),
	MetalDark = hex("#7C8594"),
	Cream = hex("#FFF1D0"),
	TextDark = hex("#4B2A12"),
	Health = hex("#FF5C8A"),
	Energy = hex("#38C8F5"),
	Shield = hex("#AEB6C4"),
	Danger = hex("#E8412B"),
	Success = hex("#5FCB4B"),
}

Theme.Rarity = {
	Common = hex("#B8C1CC"),
	Uncommon = hex("#5FCB4B"),
	Rare = hex("#3FA2F5"),
	Epic = hex("#A55BE8"),
	Legendary = hex("#FFB020"),
	Mythic = hex("#FF4B6E"),
}

Theme.Font = {
	Title = Enum.Font.LuckiestGuy,
	Body = Enum.Font.FredokaOne,
}

Theme.Radius = { Small = 8, Medium = 14, Large = 22 }
Theme.Stroke = { Label = 2, Title = 3, Panel = 3 }
Theme.DesignResolution = Vector2.new(1920, 1080)

return Theme
```

### 11.2 Component helper pattern (example)

```lua
--!strict
-- ui/components/Stroke.lua
local Theme = require(game.ReplicatedStorage.Shared.Theme)

local function outlined(label: TextLabel, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Color.Outline
	stroke.Thickness = thickness or Theme.Stroke.Label
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = label
	return label
end

local function goldTitle(label: TextLabel)
	label.Font = Theme.Font.Title
	label.TextColor3 = Color3.new(1, 1, 1) -- gradient tints this
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Theme.Color.Gold, Theme.Color.GoldShadow)
	grad.Rotation = 90
	grad.Parent = label
	return outlined(label, Theme.Stroke.Title)
end

return { outlined = outlined, goldTitle = goldTitle }
```

Pattern for every component: a function `create(props) -> { Instance, Destroy, ...methods }`. Components must **not** hold game logic; screens call services/remotes.

---

## 12. Implementation Plan (suggested order)

1. **Foundation**: `Theme`, `Assets`, `Motion`, UI scaling helper, disable default CoreGui.
2. **Components**: Panel, TitlePlaque, CloseButton, PillButton, CurrencyPill, StatBar, Ribbon, ItemCard, TabBar. Build a **`UIGallery` dev screen** (visible only in Studio) that shows every component in every state, so style can be reviewed in one place.
3. **HUD + Feed loop** with a placeholder beast (a styled blob model with `Highlight` outline).
4. **Beast evolution** visuals (scale + accessories + aura) driven by `BeastConfig`.
5. **Shop / Upgrades / Skills / Beast Info** screens.
6. **Battle (PvE, 3v3)**: team slots, camera, HUD, damage numbers, hit feedback, victory/defeat screens.
7. **World dressing** and lighting for the hub, then each zone.
8. **Polish**: audio, achievement toasts, loading screen, reduced-motion, touch + mouse parity pass.
9. **Phase 2**: PvP Arena, Highscore/Leaderboard.

---

## 13. Acceptance Criteria

The UI/art is "done" for a screen when:

- [ ] Uses only `Theme` colors/fonts (no stray hex or default Roblox fonts/greys).
- [ ] Every text has an outline stroke and is readable on phone (≥ 16 px equivalent).
- [ ] Panels have the wood face, metal brackets, ribbon, and leaf trim (or the Phase A fallback of it).
- [ ] Layout is correct at 16:9, 4:3, and a narrow phone portrait/landscape; nothing overlaps the notch/safe area.
- [ ] Works with both touch and mouse; no information is hover-only.
- [ ] Battle screens stay readable with 3 beasts per side.
- [ ] Buttons implement all states (idle/hover/press/disabled).
- [ ] Opening, closing, and value changes are animated per §9.
- [ ] The beast is never occluded by UI in Feed or Battle screens.
- [ ] No gore; skull imagery is stylized only.
- [ ] No imported watermarked reference art.

---

## 14. Decisions Log

Answered by the owner; the agent should treat these as fixed.

| Topic | Decision |
|---|---|
| Beast ownership | Collectible beasts; **3 main active beasts** |
| Battle format | **3v3 team fight** |
| Currencies | **Coins + Gems + Energy** |
| Battle modes | **PvE first**, PvP Arena + leaderboard in **Phase 2** |
| Platform | **Mobile and PC at equal priority** |
| Art approach | **Procedural first** (Phase A); real art swapped in later via `Assets.lua` |
| Species and tier names | **Keep placeholders**, stored in config only |
| Zones | **5 zones** (Beast Den, Training Meadow, Dark Woods, Ruined Keep, Arena) |
| Audio | **Orchestral fantasy** |
| Growth range | **1.0× to 5.0×** (Hatchling to Titan) |

## 15. Remaining Open Items

Marked **[ASSUMPTION]** in the spec; implement as config values and flag in PR notes.

1. Per-tier XP thresholds and intermediate tier scales (playtest values).
2. Battle-time compressed display scale formula (§6.1) for 3v3 readability.
3. Exact team-slot unlock progression (does the player start with 1 slot and unlock up to 3?).
4. Food item list and what each food does (FoodConfig).
5. Collection size and rarity drop rates.
