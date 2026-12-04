---
name: tripo-studio
description: Drive Tripo Studio (studio.tripo3d.ai) in a dedicated signed-in Chromium to generate, retopologise, unwrap, rig, animate and export low-poly 3D models with the owner's membership credits. Use when a task needs a new rigged low-poly model from concept images.
---

# Tripo Studio through a dedicated browser

The membership's credits work only in the web app; the API has a separate paid balance. So the web app
is driven in its own Chromium profile (`~/.local/share/claude-tripo-browser`, mode 0700). The owner signs
in there; never type a password, never sign out, never change account settings.

## Start and drive

```bash
cd ~/.claude/skills/tripo-studio && DISPLAY=:0 node launch.mjs     # run in the background; prints "ready"
node drive.mjs '<async JS body using `page`>'                      # connects over CDP on port 9333
```

- `launch.mjs` opens a visible window (WebGL is needed; a headless or GPU-less browser shows "Something went wrong").
- `drive.mjs` runs a Playwright snippet against the open Tripo tab and prints its return value.
- If Cloudflare's "Performing security verification" page appears, stop and ask the owner to pass it in the
  window. Never try to pass it yourself.
- Never call `page.goto` or reload: a scripted navigation triggers Cloudflare's check every time (seen twice). Move
  around by clicking the app's own links and tabs. Do not click the top bar's `Assets` link (it leaves the workspace;
  the workspace's own Assets panel is on the right).
- The window size can change (the owner may maximise it). Never click by fixed coordinates: click by text
  (`page.getByText('Export',{exact:true})`) or by DOM (`img[src*="tripo-data"]` are the asset thumbnails).
- Read state as text, not screenshots: `document.body.innerText` between `App\n` and `Assets\nProperty`
  is the left panel. Popovers (Geometry & Texture, AI Model) are outside that range: screenshot a clip.
- Spending credits (any yellow button with a number) and every download need the owner's yes for that
  model. Report the credit balance (top bar) before and after.

## Workspace map (`/workspace/generate`), costs as read on 2026-11-19

Left rail tabs: Image, Model, Segment (Fill Parts), Retopo, Smart UV, Texture (Edit, Upscale, PBR), Rig (Animate).

| Step | Tab | Options | Credits |
|---|---|---|---|
| Generate, detailed | Model → HD Model | input: single image, multi-view, batch, text. Geometry & Texture: Ultra Mesh Quality, AI Complete, Texture on/off, quality 2K/4K/8K, Remove Lighting, PBR, Topology Quad/Triangle. AI Model H3.1 (best), H3.0 (fast), H2.5 (legacy). Generate in Parts. | 55 with the defaults |
| Concept image | Image | prompt, templates (T Pose, Character Extraction), Nano Banana, 1–4 images; each result has `Multiview Image` (front/left/right/back) and `Multi-View to 3D` | free, 100 a month |
| Generate, low-poly | Model → Smart Mesh (P2.0) | Topology Quad/Triangle; with `Use Same Polygon Count` off each of the 4 results takes its own count (500–50,000); geometry only, no texture | 100 for 4 results (2 free trials) |
| Retopology | Retopo | Quad/Triangle, Smart Mesh P1.0, polygon count 500–50,000 | 10 |
| UV unwrap | Smart UV | shows utilisation %; removes the current texture (retexture after); limit 80k tris / 40k quads | 20 |
| Texture | Texture | style reference, Remove Lighting, 2K/4K/8K | 20 |
| Texture touch-up | Edit (Magic Brush) | Gen / Paint mode | 5 per preview |
| Upscale / PBR | Upscale, PBR | 4K, 8K / PBR maps | 10 / 5 |
| Rig | Rig | Humanoid or Other; skeleton preset Mixamo; wants T- or A-pose | 20 |
| Animate | Rig → Animate | text prompt, multi-stage, ~100 humanoid presets (idle, walk, run, sit, chop, dig, shovel, …) | 20 |
| Export | Export (top right of the viewer) | GLB, FBX, OBJ, STL, USD, 3MF; texture resolution; Export Skeleton; number of animations | not shown |

A model must be selected (click its thumbnail under Assets) before the post-process tabs show their options.

## Pipeline for this project (figures and animals at about 1,000 triangles)

1. Image tab: front view in T-pose (people) or neutral stand (animals), flat grey background, 4 results (free).
   The owner picks one; `Multiview Image` on it (free), then `Multi-View to 3D`.
2. Model -> Smart Mesh, Triangle, counts 800/1500/2500/4000; take the lowest that reads (about 1,000).
3. Smart UV -> `Unwrap UV` (20) -> `Save`. Do this BEFORE the texture: it deletes the texture.
4. Texture -> 2K -> `Generate Texture` (10).
5. Rig -> Humanoid, Mixamo -> `Auto Rig` (20). Smart UV and Texture done afterwards also keep the rig.
6. Export -> FBX (Blender), texture 512, Export Skeleton on, no animations. About 190 KB.
   Animations are exported ONCE as a library from any model with this rig (apply the presets, Select All,
   Animation stay in Place on); later models carry the skeleton only. Library of 2026-11-19: the steppe woman's first export.
7. Into the game: the repository's `.agents/skills/tripo-figure-pipeline/SKILL.md`.

About 50 credits a model.

### Why Smart UV (measured on the steppe woman, 994 triangles)

| UV | GPU vertices | Islands |
|---|---|---|
| Tripo texture's own UV | 950 | hundreds of scraps |
| Blender smart project + rebake | 1,217 | 150 |
| Tripo Smart UV | 804 | about 25 large, body-shaped, paintable |

Every UV seam splits vertices, and a VAT texture is as wide as the vertex count, so fewer islands is cheaper on the GPU too.
A flat-colour palette atlas was tried and dropped: at this triangle count the sash, trim and face were lost.

## Verified run (steppe woman, 2026-11-19; 30 credits in total)

- Image tab: prompt for a front view in T-pose, 4 results free; `Multiview Image` on the chosen one (free), then `Multi-View to 3D`.
- Smart Mesh, Triangle, four counts 800/1500/2500/4000 gave 995, 1758, 2732 (twice) triangles; 995 is enough for a 0.48 m figure.
- Texture at 2K from the same views: 10 credits, clean on the low-poly mesh. Auto Rig, Humanoid, Mixamo: 20 credits, 65 `mixamorig:` bones.
- Animate presets are free: clicking a preset applies it; every applied preset is listed under Export → Number of Animations (Select All).
- Export: FBX (Blender preset), texture 512, Export Skeleton on, Animation stay in Place on. The file takes a few minutes and lands in
  `~/Downloads/tripo_convert_<id>.zip` (the script's download event does not fire); it holds the FBX and a `.fbm` folder with the base colour JPG.
  17 animations made an 8.7 MB FBX. Owner's rule: export the animation set once, later models with the skeleton only.
- The first run skipped Smart UV; the texture's own UV was hundreds of scraps (see the table above).
- The owner may be using the same window; check the Faces/Vertices line and the export dialog's file name before exporting.
- Buttons sometimes ignore `locator.click`; click the centre of the button's bounding box with `page.mouse.click`.

## Not yet verified

- Rig type "Other" on a quadruped, and whether any animation preset fits a horse or sheep.
- Whether a later model's Mixamo rig takes this animation set unchanged in Unity (bone lengths can differ per model).
