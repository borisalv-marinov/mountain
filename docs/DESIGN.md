# Mountain design tokens (Phase 6, 2026-12-09)

Feel: Windows 11 (layout, behaviour, Fluent 2 spacing and radii). Look: macOS-like glossy glass, but **only on shell chrome**
(taskbar, Start, flyouts, notifications). Content (Settings pages, File Explorer, dialogs with text input) is solid.
Not an AI-gradient look: one accent, neutral surfaces, real shadows, no decorative blobs.

Scope note: Impeccable and frontend-design target web UI; Mountain's shell is QML, so they apply only to `try/mountain.html`.
For QML the checks are `tests/test-design-tokens.sh` (this file is valid and consistent) and `tests/perf/blur-cost.sh` (cost on real hardware).

## Tokens (machine-checked; keep the JSON valid)
```json
{
  "grid": 4,
  "spacing": [4, 8, 12, 16, 24, 32],
  "radius": {"control": 4, "tile": 6, "inner": 7, "card": 8, "flyout": 8, "window": 8, "pill": 999},
  "material": {
    "base":   {"blur": false, "color": "#202020", "opacity": 1.0,  "solid": "#202020"},
    "flyout": {"blur": true,  "color": "#2c2c2c", "opacity": 0.72, "solid": "#2c2c2c"},
    "float":  {"blur": true,  "color": "#323232", "opacity": 0.78, "solid": "#323232", "shadow": "0 8 24 0 #66000000"},
    "scrim":  {"blur": false, "color": "#000000", "opacity": 0.40, "solid": "#000000"}
  },
  "maxBlurredSurfaces": 3,
  "motion": {
    "durationMs": {"fast": 100, "normal": 167, "slow": 250},
    "easing": {"decelerate": [0.1, 0.9, 0.2, 1.0], "accelerate": [0.7, 0.0, 1.0, 0.5], "standard": [0.2, 0.0, 0.0, 1.0]},
    "animateBlur": false
  },
  "contrastMinOnGlass": 3.0,
  "reducedMotion": "all durations 0; opacity-only transitions allowed",
  "transparencyToggle": "off = every material uses its solid colour, no blur"
}
```

## Rules
1. **Grid:** every gap, padding and size is a multiple of 4 px (spacing list above). Touch/click targets are at least 32 px high (40 px on the taskbar).
2. **Radii:** control 4, tile 6 (quick-settings and wallpaper tiles, audit radii), card/flyout/window 8, inner 7 (a card's inner rim: 8 minus its 1 px border), pill 999 for toggles. Indicator dots/bars use half their size (5, 1.5) and are not tokens.
3. **Materials:** four, each with a solid fallback. Glass (`flyout`, `float`) is used on shell chrome only; `base` is content. `scrim` dims behind modal flyouts.
4. **Blur budget:** at most 3 blurred surfaces on screen at once (taskbar + Start + one notification, say). A 4th opens solid. Blur is never animated (animate opacity and position of a blurred surface, not its blur radius): blur re-renders every frame and is the expensive part on an iGPU.
5. **Motion:** open/close 167 ms decelerate, close 100 ms accelerate, snap/resize 167 ms standard. Respect reduced motion (Plasma's animation speed = instant) and the transparency toggle; both are settings, not hidden tweaks.
6. **Contrast:** text on any glass material keeps at least 3:1 (large text) and 4.5:1 (body) against the *worst* wallpaper the blur can show: test on a white and a black wallpaper. The solid fallback must also pass.
7. **Keyboard:** every control is reachable with Tab/arrow keys and shows a visible focus ring (2 px accent).
8. **Icons:** Fluent system icons (MIT) or the shipped Papirus/We10X themes; no mixing styles in one surface.

## References (look, do not copy)
daedalOS (MIT) for Windows 11 shell behaviour; microsoft/fluentui-system-icons (MIT); Fluent 2 spacing and radii. Puter is AGPL: look only. wmkit (snap layouts) is untested: test before depending on it.

## What is measured, and by whom
- On CI: this file parses and is self-consistent (`tests/test-design-tokens.sh`).
- On the owner's PC (iGPU): `tests/perf/blur-cost.sh` compares KWin's CPU and GPU load with blur on and off. It needs the owner to drag a window during the sample, so it cannot run in CI. Until it has run, the blur budget of 3 is a **guess**.
