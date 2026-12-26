# CODEFALL // 99
**1999 nostalgia. 2077 attitude.**  
FernoArcade · macOS · 1.0.0 Beta 1

## Install and find Codefall 99 on macOS Tahoe

**Already installed?** Select **Custom**, expand **Other → Show All**, then **scroll down again**. [Open the illustrated guide](Start-Here.html) in your browser.

1. Extract the ZIP into a writable folder. Keep the files together. Quit the standalone preview and System Settings. Double-click **Codefall 99.saver** and follow the installation prompts. Choose your account if asked.
2. Open **System Settings → Wallpaper → Screen Saver…** beside Clock Appearance. Under **Use Screen Saver**, choose **Custom**.
3. Scroll inside the screen saver panel past the aerials to **Other**. Click **Show All** on the right. The count varies. If it says **Show Less**, continue scrolling.
4. Scroll down through the expanded tiles and select **Codefall 99**. Look for the name under the tile, which may show a generic blue swirl. **Matrix Rain Metal** is the older alpha.
5. Scroll back to the top. Wait for the preview, click **Options…** beside Codefall 99, choose a **Theme**, click **Save**, then **Done**. Original 1999 is the default.

### Options is missing or clicking it does nothing

Click **Done**. With System Settings active, press **⌘Q** to quit completely. Reopen **System Settings → Wallpaper → Screen Saver…**, wait for the preview, confirm **Codefall 99** is selected and try **Options…** again. This restored the panel on our Tahoe test Mac without reinstalling.

If the tile itself is missing, reopen the same panel, select **Custom** and expand **Other** again. If needed, check in Finder for **Codefall 99.saver** in `~/Library/Screen Savers/` or `/Library/Screen Savers/` using **Go → Go to Folder…**.

Beta 1 is ad hoc signed and has no Apple notarization. Built for testing on Apple Silicon, it can coexist with Alpha 4 and keeps separate preferences.

## Start Codefall instantly with a Hot Corner (optional)

1. Select **Codefall 99** as your screen saver first. The shortcut starts whichever saver is selected.
2. In **System Settings → Desktop & Dock**, scroll to the bottom and click **Hot Corners…**.
3. Choose an unused corner marked **–**. The bottom left is a good choice if the bottom right already opens Quick Note.
4. Select **Start Screen Saver**, then click **Done**. Move the pointer all the way into that corner to start the rain. Your idle timer stays the same.

To avoid accidental starts, hold **Option (⌥)** while choosing **Start Screen Saver**. Then hold Option when moving the pointer into the corner. To remove the shortcut, choose **–** and click **Done**.

## Preview and diagnostics

**Preview.command** runs without installing. Use **Settings → Theme** to explore the presets. Save keeps your changes, Cancel reverts them and Restore Original 1999 resets sliders and frame pacing.

Gallery.command renders ten small PNGs with the same seed and opens Theme Gallery. Test.command compares the reference and cached renderers, measures GPU time at 30, 45 and 60 FPS, and checks all themes. Thermal.command adds a three-minute run at 60 FPS. Measurements are offscreen. Automatic targets 30 FPS on battery, under thermal stress, in Low Power Mode or in the small system preview, and 60 FPS otherwise.

## Themes

- Original 1999 — Classic green, white-mint highlights and three layers of rain.
- Neon District — Fast yellow rain against distant cyan signs.
- Market After Dark — Pink and turquoise katakana crowd the skyline.
- Badlands Dusk — Copper trails and distant blue light across wide open space.
- Synthwave — Magenta streams fade to electric blue.
- Black ICE — Rapid crimson hexadecimal bursts.
- Ghost Protocol — Long, pale binary trails.
- Night Drive — Orange to violet, a nod to Pacific Run.
- Phosphor — Amber ASCII with a warm terminal glow.
- Last Transmission — In memory of Kavinsky. Red taillights linger in midnight blue. A silent visual tribute.

## Credits

FernoArcade, developed with ChatGPT and Codex. Based on FrostedxFlames/MatrixRainWallpaper. Matrix-Code font by Rezmason. License notices are bundled. Other technical inspiration includes DigitalChewie/ModernMatrixScreensaver and Tripstack-Corp/rmatrix. Independent fan project. No game assets, recordings or music included.

Build from source on Apple Silicon with Apple Command Line Tools using zsh macOS/build.command. Run clang macOS/Check.c -o /tmp/cf99check && /tmp/cf99check to verify the theme definitions.
