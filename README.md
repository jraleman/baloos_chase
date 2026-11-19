# Baloo's Chase

A physics-based game of fetch with a twist: throw a ball to a dog, then chase
the dog to retrieve it. The dog gets the ball; you do the fetching.

**Three playable 3D courses:** the backyard, park and woodland trail, with
completion-based unlocks, free lateral steering, keyboard/mouse, gamepad and
independent multitouch controls, per-course medals and personal-best feedback.
Cosmetics and endless mode remain future work.

## The game

The loop is **throw, chase, retrieve, repeat**:

1. Aim and throw the ball.
2. Let Baloo grab it.
3. Chase him, jumping and dodging obstacles.
4. Retrieve the ball before the course gate, then throw again.

The ball flies, bounces and rolls. Its actual pickup position sets Baloo's
head start and route into the course. Grass slows the ball; paving carries it
farther. A dotted trajectory predicts the **first collision**, not the final
resting place. Off-lawn throws produce an explained retry.

The chase starts after a short countdown. Jump striped hurdles or logs, steer
around crates, benches or timber stacks and avoid muddy ground. Baloo follows
a fixed, obstacle-aware route and takes two visible sniff breaks; he never
teleports or scales his speed to the player. Get within the marked catch window
and retrieve the ball.

## Courses and progression

| Course | Unlock | Challenge |
| --- | --- | --- |
| The Backyard | Available immediately | An 88-metre introduction to throwing, hurdles, crates and sniff breaks. |
| The Park | Recover the ball in The Backyard | A 112-metre course with a meadow fork, a paved fork, benches, mud and a shared final stretch. |
| The Woodland Trail | Recover the ball in The Park | A 132-metre trail with real hills, jumpable logs, timber stacks, mud and pinecone sniff spots. |

In the park, the ball's **actual pickup side** chooses Baloo's fork: left for
the meadow, right for paving. The HUD announces his route before the chase.
Follow his side of the central hedge; it blocks running through the middle
and retrieving through it. A collision costs one stumble, but steering away
lets you continue. Ordinary props still tip out of the way after a stumble.

Woodland introduces three rolling hills and a stone fetching path. Slopes
change the bounce and rolling direction: a weak uphill roll on stone can
reverse and roll back, while soft ground grips. Jump the cream-striped logs,
weave past timber and use the two marked sniff breaks to close the gap.

The shared setup screen lists all three courses and explains their locks.
A backyard recovery offers **Next: The Park**; a park recovery offers
**Next: The Woodland Trail**. The final course has no Next action.
**Throw again** and the retry binding keep the current course; **Choose course**
returns to the shared picker. Completion, not a medal or a time threshold,
opens the next course.
On short screens, results scroll rather than shrink the action buttons;
keyboard/gamepad focus brings the selected action into view.

Recovery time excludes aiming, fetching, the countdown and pauses. The shared
host supplies settings, pause, results, achievements and unlimited retries.
Each course saves its fastest recovery and highest medal in `user://baloos_chase.cfg`,
registered with the host's save/backup manager. Completion achievements persist
course unlocks. Old backyard-only and two-course saves remain valid; loading
gameplay also restores their unlock credit if the matching achievement is
missing. Failing or abandoning an attempt never awards a completion.

## Medals and results

| Medal | Requirement |
| --- | --- |
| Bronze | Recover the ball, with any number of stumbles. |
| Silver | Recover with zero stumbles. |
| Gold | Recover with zero stumbles at or before the course's Gold target. |

The initial Gold targets are **5.50 seconds for Backyard, 6.50 for Park and
6.00 for Woodland**. The aiming HUD shows the current course's optional target
without replacing its throwing instructions. Gentle throws remain a valid
strategy; there is no minimum throw distance or full-course requirement.
Targets live in `chase\course.gd` and were chosen from 54 fixed-step simulations
covering different powers, arcs and pickup sides. They are provisional, not
physical-device playtested balance.

Results show this run's medal and stumble/jump counts, the best saved medal,
and whether the time is a first record, a new personal best, tied or slower.
They also suggest how to reach the next medal. The detailed report includes
the medal and record comparison.

Time and medals improve independently: a slower clean run can upgrade a medal,
and a faster stumble run cannot downgrade one. Saved Gold remains Gold if
targets are later retuned. Each course section stores `best_time` and a numeric
`best_medal` (1 = Bronze, 2 = Silver, 3 = Gold).
Legacy times imply Bronze only; they cannot prove a clean run. Invalid metadata
protects the existing save from overwrites. Failed writes are reported without
claiming the new medal or time was saved.

## Running it

This repository runs inside the shared **Godot 4.7 `godot-base` host**; it is
not a standalone Godot project. Keep it at `godot-base\games\baloos_chase`.
The host automatically discovers `game.gd`; no host code changes are needed.

From this repository:

```powershell
godot --path ..\.. -- --game=baloos_chase
```

For direct gameplay, without the opening and menus:

```powershell
godot --path ..\.. res://games/baloos_chase/gameplay.tscn -- --game=baloos_chase
```

Alternatively, open the host's `project.godot` and choose **Baloo's Chase**
from the collection.

## Controls

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Aim | Mouse movement; A/D and W/S or arrows | Right stick | Drag the lawn |
| Charge / throw | Hold/release left click or F | Hold/release RT | Hold/release Throw |
| Steer freely | A/D or left/right arrows | Left stick or D-pad | Hold left/right |
| Jump | Space | South / A | Jump |
| Retrieve | E, while the prompt is shown | West / X | Retrieve |
| Retry | R | North / Y | Throw again on the result screen |
| Pause | Escape or HUD button | Menu / configured pause button | HUD pause button |

Primary keyboard bindings are editable in **Settings > Controls**. Arrow-key
alternatives remain available. **Settings > Game** offers aim sensitivity,
two-press throwing (instead of holding) and Auto/Always/Hidden on-screen
controls. The help button expands the controls guide. Shared UI scaling,
audio captions and reduced motion are respected; there is no camera shake,
head bob or speed-based field-of-view effect.

Pause and retry cancel charges and pending actions. Held action buttons must
be released before they can act in the next input context. Touch fingers keep
separate ownership, so steering, jumping and retrieving can be combined.

## Art and implementation

Baloo and all three courses are original procedural low-poly models, with no
asset downloads or Blender dependency. Baloo's dark head, white blaze and muzzle,
speckled white legs, upright ears and red harness are based on the supplied
`baloo.jpeg`. The photo is a modeling reference, not a runtime texture.
Gameplay sounds are synthesized locally.

| Path | Responsibility |
| --- | --- |
| `game.gd`, `options.gd` | Host manifest, theme, control bindings and settings |
| `gameplay.gd`, `gameplay.tscn` | Shared-shell integration and round lifecycle |
| `chase\chase_state.gd` | Node-free, fixed 120 Hz throw/fetch/chase/retrieval rules |
| `chase\ball_physics.gd` | Slope-aware gravity, bounce, rolling friction and sphere/box collisions |
| `chase\course.gd` | Per-course terrain, collision geometry, surfaces, routes, limits and Gold targets |
| `chase\terrain_mesh.gd` | Ground and surface meshes built from the same terrain profile |
| `chase\medals.gd` | Medal evaluation, stable saved tiers and next-goal feedback |
| `chase\records.gd` | Independent course times/medals, legacy compatibility and write rollback |
| `chase\input_router.gd` | Keyboard, mouse, gamepad and multitouch input contexts |
| `chase\*_view.gd`, `chase\baloo_model.gd` | Shared presentation, course-specific scenery and Baloo; no gameplay authority |
| `ui\chase_hud.gd`, `ui\medal_badge.gd` | Responsive prompts, Gold targets, touch controls and procedural medal badges |
| `tools\cover_art.gd`, `assets\cover.png` | Original square cover, staged from the actual Baloo and fetch-ball meshes |
| `tools\tutorial_driver.gd`, `assets\video\` | Real-input walkthrough and matching instructions-screen poster |
| `tests\` | Rule, adapter and live-scene regressions |

The ball uses the game's own fixed-step simulation rather than a `RigidBody3D`.
The preview runs that same integrator, and visible obstacles use the same
course definitions as collision checks. Camera and animation changes cannot
change a throw or catch. Terrain meshes, ball contacts, obstacle placement and
character footing share the course's height profile and surface normals.
Jumps use world-space gravity; the camera follows ground elevation, not jump
height, so hills do not introduce head bob.

## How-to-play walkthrough

The shared instructions screen includes a **67-second, captioned walkthrough**
and matching poster. It teaches aiming, charging and releasing a real throw,
automatic running, steering, jumping, sniff opportunities and the Retrieve
prompt, then follows the earned unlocks into the park's meadow fork and
woodland trail. The final cards explain optional medals, retries and the
other input options. The written Guide retains the complete rules and
current bindings; the host supplies pause/replay and reduced-motion behavior.

`tools\tutorial_driver.gd` sends actual keyboard events through the gameplay
input adapter and presses the real Next course buttons. All three balls are
recovered without stumbles, using ordinary model time, collision checks and
saves. The first Retrieve prompt stays visible briefly before the catch.
The recorder rejects incomplete takes and refuses profiles containing Baloo
progress. It never assigns poses, awards fake medals or bypasses course locks.
A recording-only inset keeps captions clear of the viewport, HUD and result
actions; normal gameplay retains its full layout.

Regenerate both assets from this repository with PowerShell 7, Godot and
ffmpeg on PATH:

```powershell
..\..\tools\record_tutorials.ps1 -Godot godot -Games baloos_chase -Variants solo
godot --headless --path ..\.. --import
```

The shared wrapper creates and removes its own disposable save profile. Its
Linux/macOS counterpart, `tools\record_tutorials.sh` in the host, accepts
`--games baloos_chase --variants solo`. Both record at 1280x720 and encode a
silent 960x540, 30 FPS Theora video at quality 7. The art-only WebP poster uses
the 5.5-second frame, a uniform 0.38 crop at left 0.32/top 0.14, and quality 90.
Refresh only the poster without launching Godot:

```powershell
..\..\tools\record_tutorials.ps1 -Games baloos_chase -PostersOnly
```

## Cover and web demo

The 1024-square cover uses the shared offline cover compositor, Baloo's actual
model and striped fetch ball, and the game's existing tagline. It supplies the
title-screen and collection cartridge art without replacing the icon or share
branding. Regenerate it in a graphics window, from this repository:

```powershell
godot --path ..\.. --script res://tools/render_covers.gd -- --game=all --games=baloos_chase
godot --headless --path ..\.. --import
```

Use the disposable-profile precautions below. The host's `baloos_chase` export
feature supplies standalone branding and a separate save directory. The website
derives `/play/baloos-chase/` from that registration and lists the three-course
solo prototype. Its 640-square, quality-90 WebP is resized from the full cover,
without cropping. Web builds are generated by the website's export pipeline,
not checked into this game repository.

## Validation

Run from this repository, with the shared host present:

```powershell
godot --headless --path ..\.. --editor --import
godot --headless --path ..\.. --script res://games/baloos_chase/tests/model_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://games/baloos_chase/tests/input_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://games/baloos_chase/tests/records_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://games/baloos_chase/tests/scene_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://games/baloos_chase/tests/tutorial_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://tests/game_shell_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://tests/instructions_video_test.gd -- --game=all
gdformat --check game.gd gameplay.gd options.gd chase ui tests tools
gdlint game.gd gameplay.gd options.gd chase ui tests tools
```

**Use a separate fresh disposable Godot user profile for each scene test,
tutorial test or capture:** they exercise real saves, achievements and settings.
Do not reuse the scene suite's completed profile for the tutorial suite.
On Windows, point `APPDATA`,
`HOME` and `XDG_DATA_HOME` at a temporary directory in the validation process.
When using the Windows GUI executable directly from PowerShell, launch it with
`Start-Process -NoNewWindow -Wait -PassThru` and check `.ExitCode`; also check
the output for script errors, which Godot may report with exit code zero.
The scene suite, tutorial driver and capture tool refuse existing Baloo progress.
The scene suite checks sequential fresh-start locks, migration from both
backyard-only and two-course saves, medal tiers, record comparisons and save
failure feedback. The tutorial suite checks caption clearance and unchanged
normal layouts, completes the actual three-course recording inputs and reloads
their saved recoveries. Its final refusal of a now-used profile intentionally
logs one `Baloo tutorial recording requires a fresh disposable user profile`
error; this is not a script parse error or an exit-time resource leak.

`tools\capture.gd` captures all three courses, both park forks, woodland hills
and obstacles, course-unlock results, portrait/landscape results and touch
layouts, enlarged-UI course actions and Gold goals, every medal tier, personal
bests/ties, a missed recovery, detailed results and a Baloo close-up. It earns both unlocks
through real recoveries and requires a graphics window:

```powershell
godot --path ..\.. --script res://games/baloos_chase/tools/capture.gd -- --game=baloos_chase --capture-dir=C:\Temp\baloo-captures
```

Automated coverage includes all courses and both park forks through all three
input adapters, preview/flight agreement, surface behavior, out-of-bounds throws,
uphill reversal and downhill rolling, elevated fetch/jump/retrieval, mesh/contact
agreement, ground-following cameras, dog-route clearance, hedge blocking,
30/60/144 Hz parity, held inputs across course changes, live pause/resume,
result/retry, the shared course picker, completion persistence, legacy and invalid
saves, independent best times and medals, inclusive Gold deadlines, medal-only
upgrades, failed-write rollback, device-aware jump prompts and non-overlapping
touch targets. Desktop Compatibility-renderer captures cover
1280x720, 390x844 and 844x390. The website's single-threaded web export has also
been exercised through setup, instructions and a backyard throw/fetch in headless
Edge. Physical gamepad/touch hardware, real-device browser performance and mobile
exports still require device testing.

See [DESIGN.md](DESIGN.md) for the broader design and future milestones.
