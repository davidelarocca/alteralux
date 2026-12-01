# ADR-0027: The inspector has a Basics page and a Lab page

- Status: Accepted; a third page, Recipes, and the film moved under the photo by [ADR 0030](0030-film-and-paper-under-the-photo-recipes-as-tiles.md)
- Date: 2026-12-01

## Context

On 2026-12-01 the user asked for more intuitive controls, pointing at Negs, another macOS app built on
spektrafilm, as "much more intuitive in its controls". Read through its accessibility tree (not its
window, which shows the user's photos), Negs splits its inspector into three tabs: Prep (white balance,
brightness, tone, color, detail, lens: what any photographer knows), Lab (camera, film, print, scan) and
Output (size, border, export).

alteralux showed one long form: the shot, the film, the print and the scan, one under the other (ADR
0016, ADR 0018). Asked which of Negs's differences to take, the user chose, in this order: Basics and
Lab apart; one main control per group with the rest opened in place; film and paper under the photo.
This record is the first.

## Decision

- The inspector has two pages, chosen with the system's segmented control at its top, which stays in
  view while the page scrolls: **Basics** (Italian "Base") and **Lab** ("Laboratorio").
- **Basics** holds the shot's section, as it was: exposure and the meter, highlights and shadows, white
  balance, the lens with the halation (the user wanted the halation with the lens, ADR 0018), and its
  closed groups (meter, lens blur and diffusion filter, RAW development).
- **Lab** holds the film, the print and the scan, in the order of the analog process (ADR 0016).
- Each part of the adjustments (`DevelopPart`) is on exactly one page (`InspectorPage.parts`); read
  across the pages, the sections keep the order of the process.
- The film's name stays the heading of both pages until it moves under the photo (the third change the
  user chose). Reset Adjustments ends both pages. The page on screen is kept between launches.
- No Output page: exporting has its own sheet and recipes, and the user did not choose it.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep one form | The user found it less intuitive than Negs's tabs |
| Negs's three tabs, Output included | Export is a sheet with its own options (ADR 0009, 0021); not chosen |
| Move the halation to the film, as Negs has it | The user placed it with the lens on 2026-11-23 |
| Tabs as buttons inside the form | They would scroll away with the page |

## Consequences

- What is on the other page is out of sight: a changed section there still shows its dot when that
  page is opened, and Reset Adjustments resets both.
- A new part of the adjustments must be given a page; `InspectorPageTests` fails until it is.
- ADR 0016's order and ADR 0018's controls in view and closed groups hold inside each page.
