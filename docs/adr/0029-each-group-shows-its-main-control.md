# ADR-0029: Each group shows its main control, the rest opens in place

- Status: Accepted
- Date: 2026-12-01

## Context

ADR 0018 kept about fifteen controls in view and every other one in groups that start closed, one per
kind, each a collapsible section of its own under the section it belongs to (`DetailGroup`). A group
opened all or nothing, and an effect's main control often stood far from its details: the grain's size
in Film and its softness in the group "Grain"; the halation's amount with the lens and its size in the
film's "Halation and scatter".

On 2026-12-01 the user, comparing with Negs, chose the second of three changes: each group with a
switch to turn it on or off and only its main control in view, the others opened in place with "N more
controls…". They kept the halation with the lens.

## Decision

- No separate group sections: each group lives inside its section (Shot, Film, Print, Scan), as its
  main control, with its switch on that control's row where the effect can be turned off (as the grain
  and the halation had it), then a line "N more controls…" that opens the rest right there, above it,
  and folds them as "Fewer controls" (`MoreControls`, UI-020; `GroupMore` remembers each group).
- The groups and their main controls:
  - **Shot**: the exposure (the meter's method and compensation past it); highlights and shadows;
    white balance; under Lens: the correction (the lens blur past it), the **halation** with its
    switch (size, scatter, reflections past it), the **diffusion filter** with its switch and kind (the
    parts of its glow past it); RAW development with highlight recovery and noise reduction (color noise
    and moiré past them).
  - **Film**: format, development; **Grain** (its size) with its switch, softness and layers past it;
    **Color separation** with its switch, its reaches past it.
  - **Print**: as before, then **Pre-flash** (its filters past it), **Glare** with its switch
    (roughness and softness past it), **Paper contrast** with its switch, which rebuilds the paper's
    curves (each layer's and color's contrast and the tired developer past it).
  - **Scan**: sharpening (the scanner's radius, blur, white and black points past it); "Color
    (advanced)", whose four options are all past its title.
- Controls new in view, by the user's word: the color separation, the pre-flash, the glare, the paper
  contrast, the diffusion filter and its kind, highlight recovery and noise reduction.
- A group's other controls start folded; each group is remembered as the user left it
  (`inspector.more.<group>`). The line is in the accent color, as a link.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep ADR 0018's closed groups | The user found Negs's groups more intuitive |
| Negs's switch on the group's title row | Our main controls carry the switch on their own row already; a title above each would repeat the name |
| Every control in view | The endless list ADR 0018 turned down |

## Consequences

- ADR 0018's "everything else, in groups that start closed" is replaced; its controls in view, names,
  help, units, section resets and governed controls hold.
- The halation is whole in one place, with the lens on the Basics page (ADR 0027).
- The engine parameters sent are the same: only where the controls are drawn changed.
