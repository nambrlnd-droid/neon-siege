# NEON SIEGE: ASCENSION

A mobile-first sci-fi tower defense game built with Godot 4.3, featuring a real-time 3D battlefield and a portrait tactical HUD, exported to Web.

## Current development track

The ASCENSION track now includes a procedural 3D battlefield. Gameplay rules remain deterministic in 2D logical coordinates while the presentation is rendered with real Godot 3D meshes, perspective projection, materials, lighting and animated scene nodes.

### Implemented in this vertical-slice pass
- Four modes: Campaign, Endless, Boss Rush, and Challenge (Challenge has reduced starting resources, a weaker core, earlier elite enemy introduction, and increased enemy durability).
- Eight selectable defense towers with distinct damage, rate, range, projectile speed, and special effects.
- Eight enemy archetypes with armor, stealth, flying, shield, and splitting traits, rendered from a packed nine-row, four-frame SVG atlas (including fragments).
- Five boss identities with dedicated rows in a packed five-row, four-frame SVG atlas; boss arrivals, phase escalation, and special attacks have distinct runtime visual cues.
- Five boss identities with three health phases and boss-specific battlefield abilities.
- Homing projectiles, impact particles, animated muzzle flashes, tower recoil, enemy attack/stagger/death states, tower charge/reload rings, expanding destruction shock rings, boss phase transformations, per-boss attack telegraphs, cinematic entrance/defeat bursts, health bars, and a pulsing energy core.
- Five region-specific environmental hazards with visible warning zones and gameplay effects.
- Procedural synth soundtrack and generated combat SFX, with an in-game mute toggle.
- Reusable pools for projectile and visual-effect dictionaries, plus a hard cap on active effects.
- Campaign Perfect Defense objective: complete a wave without core damage to earn a 55-credit bonus.
- Runtime speed selector (1x, 1.5x, 2x) and expanded local career records including boss defeats.
- Campaign progression target of 30 waves; Endless scaling has no wave cap.
- Tower upgrades to MK II and MK III.
- Local career records (best wave, cumulative eliminations, runs played, and boss defeats) saved between sessions.
- Portrait touch controls, pause overlay, sound toggle, and simulation-speed control.
- Real-time 3D arena rendered in a dedicated SubViewport: perspective camera, metallic floor, emissive tactical grid, raised route geometry, sector architecture, 3D energy core, modular tower models, animated hostiles, boss silhouettes, health bars and projectile meshes.
- World-space touch picking: screen taps are ray-projected onto the 3D battlefield, so tower placement and selection align with the perspective camera.
- Rebuilt tactical HUD with non-overlapping button labels, correctly centered tower-card typography, stronger panel hierarchy and clearer wave/core telemetry.
- Three commander abilities add tactical decisions: EMP disruption (area stun), orbital strike (area damage), and an eight-second Overdrive that accelerates tower fire.

## Controls
- Tap the speed control in the upper HUD to cycle 1x, 1.5x and 2x.
- Tap the music-note control to mute or unmute synthesized audio.
- Tap a tower card to select it.
- Tap an empty build socket to construct the selected tower.
- Tap a built tower to select it, then use the upgrade control.
- Tap EMP to interrupt enemy advances, Orbital to damage a clustered enemy group, or Overdrive to boost tower firing for eight seconds; each ability has its own cooldown.
- Tap Deploy Next Wave to begin the next wave.
- Tap the pause control to pause, restart, or return to the command menu.

## Technical notes
- Godot 4.3, Compatibility renderer, portrait 540x960 design canvas.
- Music and one-shot combat sounds are synthesized at runtime with AudioStreamGenerator; no external audio files or licensed tracks are bundled.
- Projectile and particle/effect dictionary instances are recycled through bounded pools to reduce allocation churn.
- Biome hazards use a 1.55-second telegraph before resolving; their effects vary by region.
- Enemy attack, stagger and death are state-driven runtime animations layered over the existing four-frame SVG atlas; towers expose charge/reload progress through animated rings.
- The 3D battlefield is generated from editable Godot mesh primitives and StandardMaterial3D surfaces; sector routes, build pads, skyline structures, tower assemblies, hostile units and the energy core are actual 3D scene objects.
- Legacy SVG atlases remain in the repository as source assets, but the active battlefield presentation now uses the 3D scene renderer.
- SVG sprite sheets are loaded once at startup and animated by frame selection; source assets remain editable vector files.
- Web export remains the delivery target. The web export remains the delivery target; this feature branch is intended to replace the current published visual presentation after CI validation.

## Remaining release work
1. Commission or create final authored character/tower art, true multi-pose animation sets, alternate boss phase forms, and cinematic boss sequences; current effects remain procedural and atlas-based.
2. Add authored audio/music assets and mix polish; the current soundtrack and combat cues are synthesized at runtime.
3. Profile mobile memory/performance, add enemy pooling if profiling warrants it, and implement device-tier quality presets and broader accessibility settings.
4. Validate gameplay balance, touch UX, audio playback, hazard fairness, and performance on real mobile browsers before merging to `main`.
