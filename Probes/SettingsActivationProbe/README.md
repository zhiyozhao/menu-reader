# Settings activation probe

**Do not run this during the normal test/check workflow.** It opens a real window and a real status item on the user's desktop.

The probe does not read or write UserDefaults, books, global shortcuts, or MenuReader state. It uses a separate `MR Probe` status item.

## Manual verification (about 3 minutes)

1. Ask the user before opening any desktop UI. Build only:

   ```sh
   Probes/SettingsActivationProbe/build.sh
   ```

2. Run `.build/probes/SettingsActivationProbe --reproduce`. Close its settings window, activate another app (optionally another Space), then choose `MR Probe → Open Settings`. On macOS 14+ the cooperative activation may leave the window behind, matching the original bug conditions.
3. Quit the probe and run `.build/probes/SettingsActivationProbe --verify`. Repeat the same close/activate/reopen sequence. The window should come to the front each time.
4. Quit the probe and confirm no `MR Probe` status item or process remains. Do not click any unexpected system dialog.

The probe is intentionally independent of MenuReader and is not included in the app bundle.
