<div align="center">
  <img src="Icons/retro.png" width="104" alt="FL Presence">
  <h1>FL Presence</h1>
  <p><strong>Show what you’re working on in FL Studio, right on your Discord profile.</strong></p>
  <p>macOS 14+ &nbsp; · &nbsp; Apple silicon &nbsp; · &nbsp; Discord desktop</p>
  <a href="https://github.com/s63s/fl-presence/releases/latest/download/FLPresence-Apple-Silicon.zip"><img src="https://img.shields.io/badge/Download_for_Mac-FF943D?style=for-the-badge&logo=apple&logoColor=171717" alt="Download for Mac"></a>
  <p><a href="https://github.com/s63s/fl-presence/releases/latest">Release notes</a> &nbsp; · &nbsp; <a href="#quick-start">Setup</a> &nbsp; · &nbsp; <a href="#settings">Settings</a> &nbsp; · &nbsp; <a href="#troubleshooting">Troubleshooting</a></p>
</div>

Open the Piano Roll and your status can say **Writing melodies**. Hit play and it changes to **Listening back**. Switch to the Mixer after playback stops and friends see **Mixing a track**. You can rewrite every label or keep one message for the whole session.

<table>
<tr>
<td><img src="Icons/zoom.png" width="70" alt="Zoom"></td>
<td><strong>FL Studio</strong><br>Writing melodies<br><sub>24:36 elapsed</sub></td>
<td><img src="Icons/light.png" width="70" alt="Light"></td>
<td><strong>FL Studio 26</strong><br>Listening back<br><sub>Midnight · 128 BPM</sub></td>
<td><img src="Icons/retro.png" width="70" alt="Retro"></td>
<td><strong>FL Studio 2026</strong><br>Mixing a track<br><sub>42:18 elapsed</sub></td>
</tr>
</table>

*Example profiles. Project names and tempo are private by default.*

## Quick start

1. [Download the Apple silicon ZIP](https://github.com/s63s/fl-presence/releases/latest/download/FLPresence-Apple-Silicon.zip) and unzip it. Use the release ZIP if you want the prebuilt app.
2. Double-click **manage.command** in the extracted folder. The installer opens **FL Presence**. Discord and the artwork are already configured.
3. Open **Discord desktop** and **FL Studio**. Enable activity sharing in Discord if it’s off. You’ll get a basic status and session timer immediately.

The release was tested with FL Studio 2026 on Apple silicon using the default Image-Line data folder. It’s ad-hoc signed and hasn’t been notarized by Apple. If macOS blocks it, you can [build from source](#build-from-source).

### Optional dynamic activities and BPM

For automatic editor labels and tempo, connect the included virtual controller once. You don’t need a physical MIDI device.

1. In FL Studio, open **Options → MIDI settings** with **F10**.
2. Under **Input**, select **FL Presence** and turn on **Enable**.
3. Set **Controller type** to **FL Presence (user)**. Some builds show **FL Presence**.
4. Assign the **same unused port number** to the FL Presence input and output. Leave **Send master sync** off.
5. Close settings, stop playback and open the Mixer. Within a few seconds, Discord should show **Mixing a track**.

## Settings

Find **FL Presence** in Spotlight or your user Applications folder. Use the preview menu to try different activities with sample data. Click **Save changes** or press **⌘S** to apply edits. **Revert** discards unsaved edits. You can close the window while Discord keeps updating.

### Appearance

Choose **FL Studio**, **FL Studio 26** or **FL Studio 2026** for a 26.x build. The short and full versions follow the detected FL Studio version after an upgrade. If the version is unavailable, the app uses **FL Studio**.

Choose from **Windows**, **Zoom**, **Retro**, **Mac**, **Official**, **Light** and **White**. Windows shows the standalone fruit. White is a monochrome silhouette for dark backgrounds. On supported Discord clients, clicking the large artwork opens this repository.

### Sharing

| Setting | Default | What friends see |
| --- | --- | --- |
| Show elapsed time | On | Time since FL Studio opened. Changing editors keeps the timer running. |
| Show tempo in BPM | Off | The current tempo when the controller reports a valid reading. |
| Show project name | Off | Your public alias or the detected project name. |
| Public alias | Blank | A fixed name such as **Midnight** replaces the filename across projects. |
| Change activity with FL Studio | On | The current activity label. Switch it off to always show your Default label. |
| Show away status when idle | On | The Away label after 5 minutes of Mac inactivity. Choose 1–60 minutes. |

> [!TIP]
> To show a nickname without sharing filenames, enable **Show project name**, enter a **Public alias**, then save both changes together. An alias works without Accessibility permission.

With project sharing enabled and no alias, the helper looks for an `.flp` filename in FL Studio’s main window title. This requires macOS Accessibility permission for the **Presence** helper. If the title or permission is missing, the name stays hidden. FL Presence never opens project files or records audio.

### Activity labels

Edit any of the nine messages. Select a field to preview its activity. Clear a field to restore its default when you save, or use **Reset labels** to restore all nine.

| Trigger | Default message |
| --- | --- |
| No recognized editor or no controller signal | Working on a track |
| Piano Roll | Writing melodies |
| Channel Rack | Making beats |
| Playlist | Arranging a track |
| Mixer | Mixing a track |
| Playback | Listening back |
| Recording during playback, including MIDI | Recording |
| Detected render or export | Exporting a track |
| Mac idle while stopped | Taking a break |

Playback and recording take priority over the focused editor. Export detection uses English render messages and can miss some exports. Away mode uses time since keyboard or mouse activity across your Mac, hides the project and BPM, and leaves playback, recording and detected exports alone.

### Startup

Startup switches apply immediately. You can see whether FL Studio is open and whether the helper is running.

| Control | Behavior |
| --- | --- |
| Start when FL Studio opens | **On by default.** macOS watches for changes in FL Studio’s startup log folder. The helper exits when the last FL Studio instance quits. |
| Check for FL Studio at login | **Off by default.** Checks once at sign-in in case FL Studio is already running. |
| Start / Restart helper | Connects or reconnects Discord while FL Studio stays open. |
| Stop helper | Ends the current presence session without closing your project. |

For manual control, turn both switches off and use **Start helper** after opening FL Studio. Automatic mode needs no permanent FL Presence listener. A change in the startup folder can briefly wake the helper to check whether FL Studio is running.

## Troubleshooting

<details>
<summary><strong>Discord shows no activity</strong></summary>

Open Discord desktop and check activity sharing. In **FL Presence → Startup**, confirm FL Studio is open, then start or restart the helper. Automatic startup depends on FL Studio creating logs in its default startup folder.

</details>

<details>
<summary><strong>The status stays on “Working on a track” or BPM is missing</strong></summary>

Check **Sharing** and the [MIDI setup](#optional-dynamic-activities-and-bpm). If the controller is missing, refresh the device list or save your project and reopen FL Studio. After an upgrade, use **View → Script output → FL Presence → Reload script**.

</details>

<details>
<summary><strong>How do I uninstall?</strong></summary>

Quit the settings app. Open Terminal in the extracted installer folder and run `zsh manage.command remove`. This unloads automatic startup, removes the helper and controller, and moves the settings app to Trash. Preferences remain in `~/Library/Application Support/FLPresence/settings.json` for a future reinstall.

</details>

## Build from source

<details>
<summary><strong>Build, install and test locally</strong></summary>

With Apple’s command line tools installed, run `zsh manage.command` from the repository root to build and install. To build without installing and run the tests, use the following commands. The controller tests require Python 3.

```sh
zsh build.command
swiftc Shared.swift Tests/OptionsTests.swift -o build/check
./build/check
python3 Tests/controller.py
```

The build uses artwork from the installed FL Studio app and downloads the Official preview from Image-Line. The prebuilt release requires no compiler or separate Python installation.

</details>

## Contributors

- [**@s63s**](https://github.com/s63s) — Creator and maintainer. Product direction, design and testing.
- [**OpenAI Codex**](https://openai.com/codex/) — AI coding assistant. Swift implementation, FL Studio integration, tests and documentation.

---

<sub>Independent project. FL Studio and its artwork belong to Image-Line and their respective owners. FL Presence is unaffiliated with Image-Line and Discord.</sub>
