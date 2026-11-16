# Baloo Chase

A physics-based game of fetch with a twist: throw a ball to a dog, then chase
the dog to retrieve it. The dog gets the ball; you do the fetching.

**Concept stage:** this repository contains design documentation only, not a
playable game.

## The game

The intended loop is **throw, chase, retrieve, repeat**:

1. Aim and throw the ball.
2. Let Baloo grab it.
3. Chase him, jumping and dodging obstacles.
4. Retrieve the ball and start another round of fetch.

The chosen direction is a **3D chase camera** with **auto-running chases**.
Development starts with **short levels**, followed by an **endless mode**.
The throw should shape the chase, not simply reward maximum distance.

## Running it

Like the other games in this collection, Baloo Chase is intended to run inside
the shared `godot-base` host, not as a standalone Godot project.

There is no gameplay scene or host integration in this repository yet, so
Baloo Chase cannot currently be launched.

## Documentation and development

```text
baloos_chase\
    README.md    Overview and current status
    DESIGN.md    Detailed design and proposed milestones
```

See [DESIGN.md](DESIGN.md) for physics, dog behavior, worlds, proposed controls,
camera, scoring and progression. Its [proposed milestones](DESIGN.md#proposed-milestones)
cover the path from a physics playground to short levels and endless play.
Detailed mechanics remain draft proposals, not implemented features.
