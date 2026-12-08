# NEON SIEGE: ASCENSION

A mobile-first sci-fi tower defense game built with Godot 4.3 and exported to Web.

## Current development track

The `feature/ascension-vertical-slice` branch begins the ASCENSION upgrade while preserving the published prototype on `main`.

### Implemented in this vertical-slice pass
- Four modes: Campaign, Endless, Boss Rush, and Challenge (Challenge has reduced starting resources, a weaker core, earlier elite enemy introduction, and increased enemy durability).
- Eight selectable defense towers with distinct damage, rate, range, projectile speed, and special effects.
- Eight enemy archetypes with armor, stealth, flying, shield, and splitting traits, rendered from a packed nine-row, four-frame SVG atlas (including fragments).
- Five boss identities with dedicated rows in a packed five-row, four-frame SVG atlas; boss arrivals, phase escalation, and special attacks have distinct runtime visual cues.
- Five boss identities with three health phases and boss-specific battlefield abilities.
- Homing projectiles, impact particles, animated muzzle flashes, tower recoil, enemy hit-flash reactions, expanding destruction shock rings, boss phase transformations, per-boss attack telegraphs, cinematic entrance/defeat bursts, health bars, and a pulsing energy core.
- Campaign progression target of 30 waves; Endless scaling has no wave cap.
- Tower upgrades to MK II and MK III.
- Local career records (best wave, cumulative eliminations, and runs played) saved between sessions.
- Portrait touch controls and a pause overlay.

## Controls
- Tap a tower card to select it.
- Tap an empty build socket to construct the selected tower.
- Tap a built tower to select it, then use the upgrade control.
- Tap Deploy Next Wave to begin the next wave.
- Tap the pause control to pause, restart, or return to the command menu.

## Technical notes
- Godot 4.3, Compatibility renderer, portrait 540x960 design canvas.
- Thirteen original vector sprite sheets are bundled (eight enemy types and five bosses), each with four animation frames; sector-specific route layouts, layered skyline geometry, and biome color treatments are drawn in-engine.
- SVG sprite sheets are loaded once at startup and animated by frame selection; source assets remain editable vector files.
- Web export remains the delivery target. The published `main` branch is not changed by this feature branch.

## Next production passes
1. Replace procedural silhouettes with authored enemy, boss, and tower sprite/3D assets; current boss phase changes are layered runtime effects, not alternate character meshes or authored deformation rigs.
2. Add dedicated attack/stagger/death animation clips, tower charge/reload animations, and authored cinematic sequences.
3. Add map hazards, campaign mission objectives, broader persistent progression, sound, accessibility and device-tier quality settings.
4. Validate gameplay and performance on real mobile browsers before merging to `main`.
