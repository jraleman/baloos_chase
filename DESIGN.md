# Baloo's Chase - Game Design Document

A physics-based game of fetch with a twist: throw a ball to a dog, then chase
the dog to retrieve it. The dog gets the ball; you do the fetching.

The idea combines deliberate aim-and-launch physics with a playful chase
runner. A good throw should set up an interesting chase, not just travel the
greatest distance.

The **backyard, park and woodland courses are implemented**: one throw, a
physics-driven fetch, a free-steering auto-run chase and retrieval, with results
and retry in the shared host. A backyard recovery unlocks the park's
throw-selected meadow/paving fork, dividing hedge and benches. A park recovery
opens the woodland trail, with real slopes, fallen logs, timber stacks and
mud. Each course has independent saved best times and medals, with personal-best
comparisons and clean-run goals on the results screen. All three support keyboard/mouse,
gamepad and multitouch, and use the supplied `baloo.jpeg` as the reference for
an original low-poly dog.

The broader design below remains a **draft**, not a claim that every proposed
surface, level or mode exists. See [README.md](README.md) for the implemented
scope, controls, host setup and validation commands. Cosmetics and endless mode
remain future work.

## Design direction

The chosen direction for this draft is:

- **3D chase camera**, rather than a side-view game.
- **Auto-running chases**, with the player jumping and dodging.
- **Short levels first**, followed by an endless mode.

The detailed physics, dog behaviors, environments, bindings, scoring and
milestones below are proposals to refine through prototyping.

## The game

The intended gameplay loop is **throw, chase, retrieve, repeat**:

| Phase | What happens | Player's job |
| --- | --- | --- |
| Aim | Start in a safe throwing area with Baloo nearby. | Choose a direction, arc and power. |
| Fetch | The ball flies, bounces or rolls; Baloo goes after it. | Watch where the throw leads and read the upcoming route. |
| Chase | Baloo picks up the ball and plays keep-away. Forward movement becomes automatic. | Jump obstacles, dodge and take opportunities to close the gap. |
| Retrieve | Getting close opens a clearly signaled catch window. | Use Retrieve to take the ball back and finish the level. |

For the first short levels, one attempt contains one throw and one chase.
The fetch-to-chase transition should be brief and readable, with a clear start
cue rather than a surprise obstacle while the camera is still moving.

**The throw shapes the chase.** Its landing area can influence Baloo's route
and initial lead. A controlled bounce toward a clear path might be better than
a powerful throw into a longer, trickier route. Throwing and chasing should
feel like two halves of the same challenge.

## Gameplay and physics

The ball should have actual flight, bounce and rolling behavior. Gravity,
launch velocity, collisions and surface friction determine where it goes;
it should not simply animate toward a predetermined landing point.

The proposed aiming system uses direction and elevation plus hold-to-charge
power. A trajectory preview shows the expected flight and first impact.
That preview should use the same physics rules as the real throw, rather than
promise a landing the simulation cannot reproduce.

Start with a small set of readable interactions:

| Surface or object | Ball interaction | Chase consequence |
| --- | --- | --- |
| Grass | Slows rolling. | Makes a nearby pickup easier to predict. |
| Paving | Preserves more bounce and roll. | Can send Baloo farther ahead. |
| Slopes | Redirect rolling and change the landing height. | Create rises, dips and different approaches. |
| Solid props | Deflect the ball on contact. | Offer bank shots, but also obstacles to dodge. |

Throw range and level boundaries must keep successful landings connected to
routes both Baloo and the player can use. An out-of-bounds or unreachable ball
should produce a clear retry, not leave the dog stuck or silently teleport
the ball into a scored success.

Keep the first prototype focused on one ball, a few surfaces and predictable
collisions. Wind, elaborate destruction and special ball powers are not
needed to prove the core loop.

## Baloo's personality and behavior

Baloo is playful and mischievous, not an enemy. He wants the player to chase
him. The tone is a game of keep-away, without combat or harm to the dog.

| Behavior | Readable cue | Gameplay purpose |
| --- | --- | --- |
| Waiting | Watches the ball and gets ready to run. | Gives the player time to aim. |
| Fetching | Follows the actual loose ball. | Connects the throw's outcome to the chase. |
| Keep-away | Carries the ball, looks back and follows the route. | Sets the pace and signals upcoming turns. |
| Distracted | Sniffs or investigates something in a safe area. | Creates a brief chance to gain ground. |
| Catchable | Slows enough for a clear Retrieve prompt. | Rewards reaching him, rather than requiring a pixel-perfect collision. |

Distractions should be authored or seeded and clearly telegraphed. They should
not randomly remove every opportunity to catch him. Animation, icons or
captions must communicate important cues without relying on sound alone.

Baloo must remain catchable through good play. Avoid invisible speed boosts,
teleporting through obstacles or permanently matching the player's speed
just to prolong the chase. Difficulty should come from route choices,
obstacle combinations and the timing of catch opportunities.

## World, levels and obstacles

Begin with compact, authored play areas. Each introduces one idea in a safe
space before combining it with earlier lessons. These three settings are now
playable; additional variants remain open:

| Setting | Main lesson | Current obstacles |
| --- | --- | --- |
| Backyard | Aim, throw, follow and retrieve. | Striped hurdles, garden crates and mud. |
| Park | Choose useful landing areas and chase routes. | Benches, hurdles, a dividing hedge and clearly marked forks. |
| Woodland trail | Read slopes, turns and mixed surfaces. | Fallen logs, timber stacks and muddy patches. |

Woodland's ground meshes and collision heights use the same terrain profile.
Balls bounce against slope normals and roll under projected gravity; stone
allows downhill acceleration, while soft ground can hold a resting ball.
Characters follow the ground, but jumps remain world-space arcs. Fetching,
mud and retrieval use height above terrain rather than height above zero.

Low obstacles invite jumping; blocked sections invite lateral dodges.
Muddy or rough ground can cost momentum, while a well-placed jump or a clean
route preserves it. Early layouts should teach these effects individually.

Keep obstacles visible with enough approach time for the current speed.
Landings need clear space, forks need readable destinations, and neither
Baloo nor scenery should hide a required dodge. A mistake should cause a
brief, understandable stumble rather than an unexplained physics launch.

Each short level ends when the player retrieves the ball. A clearly marked
play-area exit gives the chase a limit: if Baloo reaches it first, the attempt
ends with a retry. Prototype lengths, speeds and catch windows remain open
to playtesting.

## Controls

These mappings describe the implemented control direction, not a promise of
tested physical devices or exports. See README for the complete current
bindings. Forward running is automatic during the chase; aiming happens while
the player is safely stopped.

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Aim | Move the mouse | Right stick | Drag in the aim area |
| Charge / throw | Hold / release left mouse button | Hold / release right trigger | Hold / release Throw |
| Dodge left / right | A / D or arrow keys | Left stick | Left / right buttons |
| Jump | Space | South face button | Jump button |
| Retrieve | E | West face button | Retrieve button |
| Pause | Escape | Menu / Start | Pause button |

All courses use **free lateral steering**, selected for the first
implementation, while preserving the auto-run, jump-and-dodge premise.

Aim and chase inputs need distinct contexts. Pausing, restarting or changing
phase must not turn a held button into an accidental throw or retrieval.
Rebinding, hold/toggle alternatives and comfortable touch targets belong in
the input design rather than being added after level tuning.

## Camera and presentation

Use a stable, slightly elevated view behind the player during the chase.
It should show Baloo, the available route and the next obstacle early enough
to act. The player should not need to steer the camera while dodging.

For aiming, move to a steady over-the-shoulder view that makes the ball's arc
and possible landing areas readable. Briefly frame the fetch, then settle
behind the player before auto-running starts.

Favor readable movement over camera spectacle. Reduced-motion options should
remove shake, head bob and speed-related field-of-view effects. Important
information should use shapes, prompts and animation as well as color.

The HUD shows throw power and the optional course Gold target while aiming, then the dog gap,
relevant obstacle cues and the Retrieve prompt during the chase. Detailed
scores can wait for the result screen.

## Goals, scoring and progression

**The primary goal is getting the ball back.** Completion should matter more
than chasing a complicated points formula.

Short levels now award **Bronze for recovery**, **Silver for recovery with zero
stumbles**, and **Gold for a clean recovery within the course's time target**.
Chase time runs from the auto-run start to retrieval, excluding aiming,
fetching, the countdown and pauses so players can plan their throw.

Initial Gold targets are 5.50 seconds in Backyard, 6.50 in Park and 6.00 in
Woodland. These are provisional values informed by fixed-step throw/chase
simulations; physical-device playtesting should guide later tuning.
Deadlines are inclusive, with only a tiny floating-point tolerance, not an
extra simulation tick.

Each course stores its fastest time and highest earned medal independently.
A slower clean run can improve a medal; neither later mistakes nor retuning
may remove a saved medal. Legacy times prove Bronze, not historical clean
runs. Results distinguish this run's medal from saved progress, compare the
time with the previous record, and explain the next goal. Write failures
must never appear as successfully saved personal bests or medal upgrades.

Do not award so much for throw distance that maximum power becomes the only
sensible choice. Better throws should pay off through useful landings and
better chases, not an unrelated bonus.

Clearing the backyard unlocks the park, and clearing the park unlocks woodland.
The shared course picker explains each lock; results offer the next available
course. Retrying preserves the selected course. Existing backyard-only and
two-course saves keep their records and completion credit. Medals are optional
replay goals, not progression gates.
Cosmetic collars or ball looks are possible later rewards, with no speed or
physics advantage.

The proposed retry model is immediate and unrestricted: no consumable lives
or waiting period. Results should explain whether the ball was recovered,
Baloo reached the exit, or the throw left the playable area.

### Endless mode

Build this after the short-level loop is enjoyable. Endless play should link
successive throw-and-chase rounds, not discard throwing and become a generic
runner. Safe throwing areas between sections let the player aim without
simultaneously dodging obstacles.

Balls retrieved can be the main run result, with total chase distance and
clean sections as secondary statistics. Failing a chase ends the run.
Difficulty can grow through new combinations and less forgiving routes,
with a tuned speed ceiling rather than unlimited acceleration.

Seeded sections would make runs reproducible for development and replay.
Online leaderboards are not required for the initial design.

## Development plan

A first playable version needs player movement, physics-driven ball motion,
dog behavior and a repeatable ball-retrieval interaction.

### Proposed milestones

| Milestone | Scope | Exit check |
| --- | --- | --- |
| 1. Physics playground | Connect a graybox scene to the host; add aiming, one ball, surfaces and reset. | Preview and actual throws agree; invalid landings recover cleanly. |
| 2. Complete chase loop | Add fetching, auto-run, dodging, jumping, chase camera and retrieval on one short course. | A normal player-driven throw can lead to a chase, catch, result and retry. |
| 3. Dog and course fairness | Add readable keep-away behavior, distractions and landing-dependent routes. | Useful throws produce catchable routes; obstacles and catch windows stay readable. |
| 4. Short-level game | Add teaching levels, progression, results, input options and accessibility. | The full set works from a fresh start without hidden controls or progression blockers. |
| 5. Endless mode | Link seeded sections and throwing areas, add run results and bounded difficulty. | Long runs retain the full loop without stuck balls, unreachable dogs or unbounded scene growth. |

Use the shared host's menus, settings, pause and results rather than build
duplicate systems. Keep physics and gameplay state separate from camera and
visual effects so presentation changes cannot alter a throw or catch.

The shared instructions screen now includes a captioned, real-input
three-course walkthrough and an idle poster. It demonstrates ordinary throws,
jumps, sniff-assisted recoveries, earned course unlocks and medal results.
Recording reserves caption space without changing the model or normal
gameplay layout, and uses a fresh disposable save profile. This is onboarding
coverage, not a substitute for human playtesting or physical-device checks.

Future checks should cover the actual throw-to-retrieval loop, out-of-bounds
balls, dog reachability, pause/restart, held inputs across phase changes,
different frame rates and reproducible seeded sections. Visual checks must
also confirm that the camera gives enough warning before required actions.

Run instructions and validation commands are in [README.md](README.md).
The throw limits, free steering, 88-metre backyard, 112-metre park, 132-metre
woodland trail and initial bindings are implemented prototype choices, not
final tuning. The park's meadow and paved routes split around the hedge and
rejoin before the final hurdle. Woodland adds three hills, jumpable logs and
timber dodges. All retain two authored sniff opportunities without
rubber-banding. Further teaching, medal thresholds, cosmetics and endless
sections remain open design decisions.
