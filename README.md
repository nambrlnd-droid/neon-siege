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

## Controls
- Tap the speed control in the upper HUD to cycle 1x, 1.5x and 2x.
- Tap the music-note control to mute or unmute synthesized audio.
- Tap a tower card to select it.
- Tap an empty build socket to construct the selected tower.
- Tap a built tower to select it, then use the upgrade control.
- Tap Deploy Next Wave to begin the next wave.
- Tap the pause control to pause, restart, or return to the command menu.

## Technical notes
- Godot 4.3, Compatibility renderer, portrait 540x960 design canvas.
- Music and one-shot combat sounds are synthesized at runtime with AudioStreamGenerator; no external audio files or licensed tracks are bundled.
- Projectile and particle/effect dictionary instances are recycled through bounded pools to reduce allocation churn.
- Biome hazards use a 1.55-second telegraph before resolving; their effects vary by region.
- Enemy attack, stagger and death are state-driven runtime animations layered over the existing four-frame SVG atlas; towers expose charge/reload progress through animated rings.
- Thirteen original vector sprite sheets are bundled (eight enemy types and five bosses), each with four animation frames; sector-specific route layouts, layered skyline geometry, and biome color treatments are drawn in-engine.
- SVG sprite sheets are loaded once at startup and animated by frame selection; source assets remain editable vector files.
- Web export remains the delivery target. The published `main` branch is not changed by this feature branch.

## Remaining release work
1. Commission or create final authored character/tower art, true multi-pose animation sets, alternate boss phase forms, and cinematic boss sequences; current effects remain procedural and atlas-based.
2. Add authored audio/music assets and mix polish; the current soundtrack and combat cues are synthesized at runtime.
3. Profile mobile memory/performance, add enemy pooling if profiling warrants it, and implement device-tier quality presets and broader accessibility settings.
4. Validate gameplay balance, touch UX, audio playback, hazard fairness, and performance on real mobile browsers before merging to `main`.
