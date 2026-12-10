# UI plan (gate E): what exists, what is checked, what changes next (2026-12-09)

Principle: the image already has the Windows-11 shell. Rewriting working QML to match a document is churn with regression risk and no screenshot proof from here, so each change below needs a before/after VM screenshot and a test.

## Already in the image (seen in VM screenshots, docs/showcase/)
Centred taskbar with glass, Start menu (menu.11.enhanced), Quick Settings, Win+X menu, Show Desktop, snap layouts (kwin script org.mountain.snaplayouts), Run dialog, Settings app with glass cards, global transparency switch (`mountain-personalize glass toggle` turns KWin blur and contrast off), animation switch (Accessibility page), Restart into Windows.

## Checked against docs/DESIGN.md
| Rule | State | How it is checked |
|------|-------|-------------------|
| Radii on tokens (4/6/7/8/999; dots half size) | 3 literals left, all dots/bars | tests/test-design-tokens.sh (INFO count) |
| Solid fallback when transparency is off | Mechanism exists (blur and contrast effects off); the *colours* in that state were not reviewed | NOT-TESTED: needs a screenshot with transparency off (planned VM step, below) |
| Reduced motion | An animation switch exists; QML animations (6 Behavior/NumberAnimation) do not read it themselves, KWin/Plasma speed does | NOT-TESTED |
| At most 3 blurred surfaces, blur never animated | Cannot be counted statically: KWin blurs whatever the Plasma theme and windows request. Blur is not animated in our QML (grep: no animated blur property) | tests/perf/blur-cost.sh measures the cost on the owner's iGPU |
| Contrast on glass >= 4.5:1 body | Not measured | a11y-check on the Settings QML, then contrast spot checks on a white and a black wallpaper in the VM |

## Next changes, in order (each = one commit + before/after VM screenshots + a test)
1. **Screenshot with transparency off** (VM step: `mountain-personalize glass off`, shot of taskbar, Start menu and Settings). Proves the solid fallback is legible; fix colours only if a screenshot shows a problem.
2. **Reduced motion:** one `Tokens.qml` singleton (durations 100/167/250, 0 when the animation switch is off) used by the 6 QML animations. Test: a static check that no QML animation has a hard-coded duration.
3. **Contrast pass:** run the a11y-check/contrast skills over the Settings and Start-menu QML, fix text/background pairs under 4.5:1 on the solid and the glass material.
4. **Security page:** show Guardian state (running, items in quarantine) with the same card style; no new colours.
5. **Snap layouts and Start menu behaviour parity:** list the gaps against Windows 11 (hover on maximize button, Win+Z, pinned/recommended sections) from a screenshot review; implement only the ones the owner names, since each is a KWin-script change that needs its own VM test.

## Not planned (YAGNI)
New icon theme, new wallpaper, a second blur implementation, animating blur, per-app glass settings.
