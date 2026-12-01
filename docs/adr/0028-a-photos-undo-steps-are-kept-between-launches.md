# ADR-0028: A photo's undo steps are kept between launches

- Status: Accepted
- Date: 2026-12-01

## Context

ADR 0008 kept each photo's adjustments in the photo and left undo to the window's `UndoManager`,
"not kept between launches". On 2026-12-01 the user approved a plan to keep them: closed and opened
again, the app should let Undo go back through the changes made to a photo before, photo by photo.

The window's undo manager holds closures, and its stack mixes every photo's steps with the library's
actions (discard, move, a recipe given to a selection): it cannot be written as it is. ADR 0008 also
turned down a history of the app's own instead of the undo manager: the Edit menu, its shortcuts and
the undo of text fields are the system's.

## Decision

- Each photo's steps are kept as the adjustments before each step and the adjustments they lead to
  (`EditSteps`): the last 50, in a folder of the app's (`Undo` in Application Support), one file per
  photo named after its path (`EditStepsStore`), written after the adjustments themselves when a
  change settles, an undo or a redo included. Never in the photo: they are the app's memory, not the
  photo's look.
- The first time a photo is shown in a launch, its kept steps go back into the window's undo manager,
  one step each, the oldest first, as long as the photo is as they left it: its kept adjustments are
  the ones the steps lead to. Changed another way (a recipe from the library, another Mac), the photo
  keeps no steps from before.
- A photo only looked at takes its earlier steps out of the undo manager when another photo is shown,
  and gets them back when shown again: Undo never reaches into a photo that is not on screen and was
  not changed in this launch. Once changed, undone or redone, its steps stay, as in a launch today.
- Redo and what was done to the library are kept for the launch only.
- The folder is pruned at launch to 64 MB, the steps written longest ago first.

## Alternatives considered

| Option | Why not |
|---|---|
| A history of the app's own, per photo, instead of the undo manager | Turned down by ADR 0008: the Edit menu, its shortcuts and text fields' undo are the system's |
| Keeping the steps in the photo, beside its adjustments | Up to 50 sets of adjustments in an extended attribute, copied with every photo; the steps are the app's memory |
| Putting back every photo's steps when the strip is filled | Undo would walk into photos never touched in this launch |
| Keeping the library's actions too | They are closures over files and folders that may have changed since |

## Consequences

- The earlier steps of the photo on screen sit above the steps made in this launch on other photos:
  Undo takes them first, then goes on to the others, as it walks between photos today.
- A photo moved or renamed outside the app loses its steps, as the adjustments of a locked photo kept
  in the app's folder do.
- `UndoAcrossLaunchesTests` checks the steps across launches, their dropping when the photo changed
  another way, and a photo only looked at.
