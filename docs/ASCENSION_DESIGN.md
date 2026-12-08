# NEON SIEGE: ASCENSION — Game Design & Production Plan

## Product direction

NEON SIEGE is a portrait-first, premium-styled sci-fi tower defense game for mobile browsers. The player protects the NEXUS energy core from the VOIDBORN invasion. The visual target is a readable 2.5D cyberpunk battlefield: deep navy architecture, cyan/purple energy systems, warm hostile silhouettes, layered lighting, particles, and responsive combat feedback.

The current ASCENSION branch is a playable-mechanics vertical slice, not the finished premium-art release. It includes three packed editable SVG atlases: nine enemy rows, five boss rows and eight tower rows, each with four frames. Runtime feedback includes enemy hit flashes, tower recoil, expanding death shock rings, boss-specific entrance/defeat bursts, three-phase visual escalation, and readable pre-attack telegraphs for boss specials. These are procedural in-engine effects layered over the existing four-frame atlas sprites, not skeletal rigs or alternate boss meshes. Dedicated attack/stagger/death clips, audio and mobile runtime testing remain in production.

## Game modes

| Mode | Target rules | Current branch |
|---|---|---|
| Campaign | 30 waves, boss every 5 waves, five region chapters | 30-wave progression and five boss identities are wired; region-specific maps/story missions remain planned |
| Endless | No wave cap, escalating enemy composition and durability | Uncapped wave director and HP/speed scaling are implemented |
| Boss Rush | Five bosses in sequence | Five-boss sequence is implemented |
| Challenge | Scenario modifiers, restricted resources and special objectives | Hard-mode modifiers and a 15-wave completion target are implemented; bespoke mission objectives remain planned |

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

Towers have three upgrade ranks. The current upgrade path improves damage, range and fire rate. Branch-specific upgrades (e.g. Overload vs Chain Plasma) remain a future progression feature. Career records are persisted locally using a ConfigFile in the browser/user data directory.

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

Future production work:
- Authored enemy and boss silhouettes, rigged/sprite-sheet movement sets.
- Dedicated attack, stagger, and death clips; authored boss cinematic sequences and actual mesh/sprite deformation between phases.
- Per-tower recoil, charge-up, reload, projectile trails, impact decals and audio.
- Dynamic lighting, weather, layered parallax city art, environmental destruction.
- Audio/music mix and accessibility options.

## Maps and campaign regions

Planned region set:
1. NEXUS CITY — neon urban streets and elevated routes.
2. IRON DISTRICT — industrial foundries and machinery.
3. VOID WASTELAND — corrupted terrain and portals.
4. FROST SECTOR — frozen research installations.
5. ORBITAL CORE — orbital structures and space-facing platforms.

Five route layouts and sector treatments are selected by campaign chapter (six-wave chapters), by Endless rotation, and by Boss Rush encounter. Sector-specific skyline, atmospheric geometry, and route lighting are active. Full authored map scenes, terrain hazards, air lanes, destructible cover and interactive map events remain planned.

## Technical architecture

- Engine: Godot 4.3.
- Renderer: Compatibility.
- Delivery: HTML5/Web export through GitHub Pages.
- Design canvas: 540x960 portrait.
- Gameplay: data-driven tower/enemy catalog, wave director logic, combat simulation, boss state and procedural VFX.
- Performance: use object pooling for high-volume entities and particles before increasing enemy counts; cap active particles and tune quality tiers for mobile devices.

## Release gates

Do not merge to the published `main` branch until:
1. Godot headless import and Web export pass on CI.
2. The exported build is tested in mobile Safari/Chrome at multiple aspect ratios.
3. Touch placement, pause, upgrades, wave transitions, boss phases, game-over and restart are manually verified.
4. Endless mode is stress-tested for memory/performance.
5. The current procedural placeholders are assessed against the premium-art target.

## Scope honesty

A successful CI export confirms that Godot can import/export the project. It does not prove that every combat interaction is balanced, that mobile performance is acceptable, or that the finished art/animation scope is complete. Those require runtime playtesting and dedicated art production.
