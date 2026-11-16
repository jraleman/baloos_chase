# Baloo's Chase

A physics-based game of fetch with a twist: throw a ball to a dog, then chase
the dog to retrieve it. The dog gets the ball; you do the fetching.

**Playable backyard slice:** one complete 3D level with free lateral steering,
keyboard/mouse, gamepad and independent multitouch controls. Park, woodland,
progression and endless mode remain future work.

## The game

The loop is **throw, chase, retrieve, repeat**:

1. Aim and throw the ball.
2. Let Baloo grab it.
3. Chase him, jumping and dodging obstacles.
4. Retrieve the ball before the garden gate, then throw again.

The ball flies, bounces and rolls. Its actual pickup position sets Baloo's
head start and route into the course. Grass slows the ball; paving carries it
farther. A dotted trajectory predicts the **first collision**, not the final
resting place. Off-lawn throws produce an explained retry.

The chase starts after a short countdown. Jump striped hurdles, steer around
crates and avoid muddy ground. Baloo follows a fixed, obstacle-aware route
and takes two visible sniff breaks; he never teleports or scales his speed to
the player. Get within the marked catch window and retrieve the ball.

Recovery time excludes aiming, fetching, the countdown and pauses. The shared
host supplies settings, pause, results, achievements and unlimited retries.
Successful best times are stored in `user://baloos_chase.cfg`, registered with
the host's save/backup manager.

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

Baloo and the backyard are original procedural low-poly models, with no asset
downloads or Blender dependency. Baloo's dark head, white blaze and muzzle,
speckled white legs, upright ears and red harness are based on the supplied
`baloo.jpeg`. The photo is a modeling reference, not a runtime texture.
Gameplay sounds are synthesized locally.

| Path | Responsibility |
| --- | --- |
| `game.gd`, `options.gd` | Host manifest, theme, control bindings and settings |
| `gameplay.gd`, `gameplay.tscn` | Shared-shell integration and round lifecycle |
| `chase\chase_state.gd` | Node-free, fixed 120 Hz throw/fetch/chase/retrieval rules |
| `chase\ball_physics.gd` | Gravity, bounce, rolling friction and sphere/box collisions |
| `chase\course.gd` | Shared collision geometry, surfaces, route and course limits |
| `chase\input_router.gd` | Keyboard, mouse, gamepad and multitouch input contexts |
| `chase\backyard_view.gd`, `chase\baloo_model.gd` | Presentation only; no gameplay authority |
| `ui\chase_hud.gd` | Responsive prompts, trajectory power and touch targets |
| `tests\` | Rule, adapter and live-scene regressions |

The ball uses the game's own fixed-step simulation rather than a `RigidBody3D`.
The preview runs that same integrator, and visible obstacles use the same
course definitions as collision checks. Camera and animation changes cannot
change a throw or catch.

## Validation

Run from this repository, with the shared host present:

```powershell
godot --headless --path ..\.. --editor --import
godot --headless --path ..\.. --script res://games/baloos_chase/tests/model_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://games/baloos_chase/tests/input_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://games/baloos_chase/tests/scene_test.gd -- --game=baloos_chase
godot --headless --path ..\.. --script res://tests/game_shell_test.gd -- --game=baloos_chase
gdformat --check game.gd gameplay.gd options.gd chase ui tests tools
gdlint game.gd gameplay.gd options.gd chase ui tests tools
```

**Use a disposable Godot user profile for scene tests and captures:** they
exercise real saves, achievements and settings. On Windows, point `APPDATA`,
`HOME` and `XDG_DATA_HOME` at a temporary directory in the validation process.
When using the Windows GUI executable directly from PowerShell, launch it with
`Start-Process -NoNewWindow -Wait -PassThru` and check `.ExitCode`; also check
the output for script errors, which Godot may report with exit code zero.

`tools\capture.gd` captures actual gameplay, results, portrait/landscape touch
layouts and a Baloo close-up. It requires a graphics window:

```powershell
godot --path ..\.. --script res://games/baloos_chase/tools/capture.gd -- --game=baloos_chase --capture-dir=C:\Temp\baloo-captures
```

Automated coverage includes complete runs through all three input adapters,
preview/flight agreement, surface behavior, out-of-bounds throws, reachability,
30/60/144 Hz parity, held inputs, live pause/resume, result/retry, best-time
persistence and non-overlapping touch targets. Desktop Compatibility-renderer
captures cover 1280x720, 390x844 and 844x390. Physical gamepad/touch hardware and
browser/mobile exports still require device testing.

See [DESIGN.md](DESIGN.md) for the broader design and future milestones.
