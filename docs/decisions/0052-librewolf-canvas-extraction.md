# 0052: LibreWolf lets pages read back their canvases

- **Status:** Accepted, 2026-11-29

## Context

LibreWolf's Fingerprinting Protection has every target switched on
except `CSSPrefersColorScheme` and `JSDateTimeUTC`
([0051](0051-librewolf-real-time-zone.md)). Three of those targets block
pages from reading back what they draw on a canvas:
`CanvasImageExtractionPrompt`, `CanvasExtractionBeforeUserInputIsBlocked`
and `CanvasExtractionFromThirdPartiesIsBlocked`. A blocked page gets a
placeholder image instead, and LibreWolf hides the prompt that would let
the site through. Sites that draw images through a canvas and then show
the result display that placeholder, so the images look as if something
is laid over them.

Turning these three off fixed the images. Turning off only the canvas
randomization targets didn't.

## Decision

`privacy.fingerprintingProtection.overrides` also turns off the three
canvas extraction targets, for every site. `CanvasRandomization` and
`EfficientCanvasRandomization` stay on.

## Consequences

- Images drawn through a canvas show correctly, as in Firefox.
- Pages, including third-party scripts, can read canvas pixels without
  a prompt. Canvas randomization still adds per-session noise to what
  they read, so a canvas fingerprint doesn't stay the same across
  sessions. This is the protection Firefox itself uses by default.

## Alternatives considered

- **Only for affected sites:**
  `privacy.fingerprintingProtection.granularOverrides` can turn the
  targets off for named domains. Every other site would stay blocked,
  but each broken site would have to be found and added. With
  randomization still on, blocking adds little, so turning it off
  everywhere was preferred.
- **Only one of the three targets:** narrowing down which one causes it
  would keep the other two. They block the same readback in different
  situations, so a site could still break in one of them.
