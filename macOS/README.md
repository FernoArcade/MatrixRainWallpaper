# Matrix Rain Metal • Alpha 4

Unzip and keep the files together. On Apple Silicon open Preview.command to try the saver without installing it. Settings opens the live controls. Save persists your choices. Cancel reverts them. Restore Original 1999 and Save resets everything, including Automatic frame pacing. Alpha 4 shares Alpha 3 appearance preferences. Use Cancel to keep your saved choices.

Original 1999 uses three layers of Matrix Code, mint-white leaders, green trails, 25 px glyphs, 85% speed, 84% density, 80% glow, 24–57 row trails and a three-row head fade. The halo is computed from the rendered scene at quarter width and height. Zero glow bypasses those extra passes.

Choose Matrix Code, Katakana, ASCII, binary or hexadecimal. Enter a nonblack #RRGGBB color and press Return. Repeat pattern uses seed 1999 for repeatable launches at the same size and settings.

Automatic targets 60 FPS on external power and 30 FPS on battery, in Low Power Mode, under thermal stress or in the small system preview. Manual modes target 30, 45 or 60. A 60 Hz panel can show uneven pacing at 45 FPS. Preview counts submitted frames.

Start with Test.command. It uses your saved appearance and forces seed 1999 in memory. It compares the original and cached shaders at two times at 2560×1600 and 480×270. Failure means more than 0.1% of RGB channels differ by over 3 levels or the mean difference exceeds 0.05 on a 0–255 scale. The timing test compares 40 matched pairs after warmup, then runs for ten seconds per cap offscreen. See Alpha4-Test.log. GPU command time excludes the desktop compositor.

Thermal.command optionally runs three minutes at a 60 FPS cap and stops early if thermal pressure reaches serious. See Alpha4-Thermal.log. The first two thermal state values, 0 and 1, indicate nominal and fair. Stop with Control-C.

The new GPU compute pass stores per-cell color and glyph indices. Atlas sampling, compositing and bloom retain the Alpha 3 formulas. Oversized grids or allocation failure fall back to the original shader. The benchmark requires the optimized path.

After previewing, quit the preview and System Settings. Double-click Matrix Rain Metal.saver to install. It uses the same bundle identifier as previous versions and may replace them. Keep an earlier ZIP for rollback. Ad hoc signed development build, not notarized.

Build on Apple Silicon with Apple Command Line Tools by running zsh macOS/build.command from the source root. Run clang macOS/Check.c -o /tmp/rain-check && /tmp/rain-check to verify settings.

FernoArcade with ChatGPT and Codex. Based on FrostedxFlames/MatrixRainWallpaper and the Matrix-Code font by Rezmason. License notices are included. Independent Metal implementation with inspiration from Tripstack-Corp/rmatrix and DigitalChewie/ModernMatrixScreensaver.
