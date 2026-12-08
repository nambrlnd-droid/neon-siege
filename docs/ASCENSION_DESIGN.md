# NEON SIEGE: ASCENSION — Game Design & Production Plan

## Product direction

NEON SIEGE is a portrait-first, premium-styled sci-fi tower defense game for mobile browsers. The player protects the NEXUS energy core from the VOIDBORN invasion. The visual target is a readable 2.5D cyberpunk battlefield: deep navy architecture, cyan/purple energy systems, warm hostile silhouettes, layered lighting, particles, and responsive combat feedback.

The current ASCENSION branch is an expanded playable-mechanics vertical slice, not the finished premium-art release. It includes three packed editable SVG atlases: nine enemy rows, five boss rows and eight tower rows, each with four frames. Runtime feedback now includes enemy attack/stagger/death states, tower charge/reload rings, boss entrance/phase/telegraph/defeat effects, five biome hazards with warning and impact phases, a synthesized soundtrack and combat SFX, a mute toggle, simulation speed controls, a campaign Perfect Defense bonus objective, and persistent boss-defeat records. These effects are procedural and layered over the existing atlas sprites, not skeletal rigs or alternate boss meshes. Final authored art, true deformation/rig animation, recorded audio assets, profiling, and mobile runtime testing remain.

## Game modes

| Mode | Target rules | Current branch |
|---|---|---|
| Campaign | 30 waves, boss every 5 waves, five region chapters | 30-wave progression, five boss identities, five region hazard types, and a no-core-damage bonus objective are wired; authored story missions remain planned |
| Endless | No wave cap, escalating enemy composition and durability | Uncapped wave director and HP/speed scaling are implemented |
| Boss Rush | Five bosses in sequence | Five-boss sequence is implemented |
| Challenge | Scenario modifiers, restricted resources and special objectives | Hard-mode modifiers and a 15-wave completion target are implemented; bespoke scenario objectives remain planned |

## Tower roster

Eight towers are represented in the data catalog:

- Pulse: fast, balanced energy fire.
- Cryo: slows targets.
- Plasma: high-impact splash damage.
- Rail: long-range armor piercing.
- Tesla: chains damage between nearby enemies.
- Artillery: slow, wide-area bombardment.
- Singularity: gravity-themed area damage and slow.
- Drone: fast autonomous targeting and stealth detection.

Towers have three upgrade ranks. The current upgrade path improves damage, range and fire rate. A runtime charge/reload ring communicates readiness. Branch-specific upgrades (e.g. Overload vs Chain Plasma) remain a future progression feature. Career records, including boss defeats, are persisted locally using a ConfigFile in the browser/user data directory.

## Enemy roster

- Runner: fast light unit.
- Crawler: basic group unit.
- Brute: slow armored unit.
- Phantom: stealth unit, detectable by selected tower types.
- Wraith: flying unit with a raised movement silhouette.
- Leech: high core damage.
- Splitter: divides into fragments on defeat.
- Shieldbearer: shielded, damage-resistant unit.

The data model also supports boss records independently of ordinary enemy records.

## Boss roster and mechanics

1. Harvester — support/healing pulse.
2. Iron Devourer — disables nearby towers with a shockwave.
3. Null Empress — signal-jamming field.
4. Frost Colossus — global tower-freeze pulse.
5. Void Titan — core damage and broad tower disruption.

Boss health is divided into three phases. Crossing phase thresholds increases movement pressure, intensifies the boss aura, and triggers a phase burst. Each boss has a dedicated special-action hook and a 1.15-second visual telegraph before execution. Boss arrivals use a scale-in/ring/particle reveal; defeats trigger a larger multi-ring burst and brief screen flash. The five identities use distinct accent palettes for their signature cues.

## Combat feedback

The vertical slice includes:
- Homing projectile movement.
- Distinct projectile velocity, splash, slow, chain, and pierce parameters.
- Muzzle flash and rotating turret barrel.
- Impact and destruction particles.
- Enemy hit-point bars and boss health presentation.
- Flying, stealth, shield, slow, and boss visual cues.
- Boss entrance scale-in, phase-dependent aura layers, per-special warning telegraphs, and multi-stage defeat burst.
- Core pulse and damage flash.

Implemented runtime animation states now include movement, attack, stagger and death; tower cooldown rings expose charge/reload progress. Remaining production work:
- Authored enemy and boss silhouettes, rigged/sprite-sheet movement sets and real alternate phase forms.
- Dedicated authored attack/stagger/death clips and cinematic boss sequences.
- Final recorded audio assets, adaptive music composition and professional mix; current music and SFX are procedural synthesis.
- Dynamic lighting, weather, layered parallax city art, environmental destruction and additional interactive cover.

## Maps and campaign regions

Planned region set:
1. NEXUS CITY — neon urban streets and elevated routes.
2. IRON DISTRICT — industrial foundries and machinery.
3. VOID WASTELAND — corrupted terrain and portals.
4. FROST SECTOR — frozen research installations.
5. ORBITAL CORE — orbital structures and space-facing platforms.

Five route layouts and sector treatments are selected by campaign chapter (six-wave chapters), by Endless rotation, and by Boss Rush encounter. Sector-specific skyline, atmospheric geometry, and route lighting are active. Each region now has a telegraphed gameplay hazard: Nexus arc pulse, Iron bombardment, Void gravitic surge, Frost whiteout, and Orbital satellite strike. Full authored map scenes, air lanes, destructible cover and more complex interactive map events remain planned.

## Technical architecture

- Engine: Godot 4.3.
- Renderer: Compatibility.
- Delivery: HTML5/Web export through GitHub Pages.
- Design canvas: 540x960 portrait.
- Gameplay: data-driven tower/enemy catalog, wave director logic, combat simulation, boss state, campaign clean-defense objective and procedural VFX/hazards.
- Audio: runtime AudioStreamGenerator synthesizes a looping ambient bed and one-shot combat cues; an in-game mute control is available.
- Accessibility: in-game mute and 1x/1.5x/2x simulation speed controls are available; broader color/contrast and reduced-motion options remain future work.
- Performance: projectile and visual-effect dictionary pools plus a 360-effect active cap are implemented. Enemy pooling, device-tier quality presets, and mobile memory/frame-time profiling remain release tasks.

## Release gates

Do not merge to the published `main` branch until:
1. Godot headless import and Web export pass on CI.
2. The exported build is tested in mobile Safari/Chrome at multiple aspect ratios.
3. Touch placement, pause, upgrades, wave transitions, boss phases, game-over and restart are manually verified.
4. Endless mode is stress-tested for memory/performance.
5. The current procedural placeholders are assessed against the premium-art target.

## Scope honesty

A successful CI export confirms that Godot can import/export the project. It does not prove that every combat interaction is balanced, that mobile performance is acceptable, or that the finished art/animation scope is complete. Those require runtime playtesting and dedicated art production.
