# NEON SIEGE — 3D presentation overhaul

## Objective
Replace the flat 2D battlefield presentation with a real-time 3D scene while retaining the existing tower-defense simulation, progression, economy, enemy logic and portrait touch workflow.

## Runtime architecture
- `scripts/game.gd` remains the simulation and HUD controller.
- `scripts/visuals/arena_3d.gd` owns the 3D battlefield inside a dedicated `SubViewport`.
- The SubViewport renders a perspective 3D scene; the main Control draws the tactical HUD over its texture.
- The battlefield is authored from Godot 3D meshes and StandardMaterial3D materials, with emissive surfaces and a Compatibility-renderer-friendly lighting setup.
- Simulation coordinates remain in the existing 540×960 logical plane. The renderer maps them to X/Z world coordinates at 45 logical pixels per world unit.
- Touch selection uses Camera3D ray projection against the ground plane, then maps the world hit back into simulation coordinates. HUD controls continue using their fixed logical screen regions.

## 3D scene elements
- Metallic tactical floor with emissive grid.
- Raised route segments with sector-colored illuminated rails.
- Modular perimeter architecture and luminous windows.
- Eight tower build pads.
- Modular 3D tower assemblies with rotating turrets, barrels, muzzle flashes and range rings.
- Enemy and boss meshes with health bars, hover/bob animation, hit/death scaling and distinct boss proportions.
- 3D projectile meshes and a multi-ring energy core.
- Animated environmental hazard telegraph ring.

## HUD corrections
- Button captions are positioned within their own button rectangles instead of being centered against the entire screen.
- Tower names and prices are centered within their own cards, fixing the previous horizontal text collision.
- The battle header separates sector, wave, credits, core integrity and speed/audio/pause controls.
- Bottom build tray and deploy action have distinct panel boundaries and spacing.

## Performance constraints
- Uses Godot's Compatibility renderer for broad WebGL/mobile compatibility.
- Disables dynamic shadows on decorative structures and uses a small number of reusable mesh/material patterns.
- Scene objects are keyed by stable visual IDs so the renderer updates existing nodes rather than rebuilding every frame.
- Real-device frame-time, memory and thermal profiling is still required; CI can validate parsing, headless startup and Web export but cannot certify performance on a physical phone.

## Known scope boundary
This pass introduces actual 3D geometry and perspective presentation, but it does not claim bespoke AAA character art, skeletal animation, physically simulated destruction, or a full 3D navigation/collision simulation. The tower-defense rules remain on the existing logical 2D plane, projected into the 3D world.
