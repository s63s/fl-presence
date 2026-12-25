# FL Presence

A small, unofficial macOS companion for FL Studio and Discord desktop. Choose what friends see, then close the settings window. The helper runs on demand.

<img src="Icons/zoom.png" alt="Zoom artwork" width="66"> <img src="Icons/retro.png" alt="Retro artwork" width="66">

## Install

Tested on Apple silicon with FL Studio 2026. Target macOS 14 or later. Use the default Image-Line user data folder.

1. [Download the latest release](https://github.com/s63s/fl-presence/releases/latest) and unzip **FLPresence-Apple-Silicon.zip**.
2. Double-click **manage.command**. FL Presence opens automatically. The shared Discord application and artwork are already configured. No developer account, bot, token or additional Discord authorization is needed.
3. Open Discord desktop and FL Studio. With activity sharing enabled, the basic status and timer work without a MIDI setup. If FL Studio was already open, save your work and reopen it if the controller is missing.

### Optional dynamic activities and BPM

In FL Studio, open **Options → MIDI settings**. Select **FL Presence** under Input, enable it and choose **FL Presence (user)** as the controller type. Give the FL Presence input and output the same unused port number. Leave master sync off. Refresh the device list if needed.

Choose your appearance, sharing preferences and labels in **FL Presence** in your user Applications folder. Click **Save changes**. The preview uses sample data. You can close the settings window.

### Building from source

With Apple’s Swift compiler and command line tools installed, run `zsh manage.command` in the source directory. The prebuilt release needs no compiler.

The installer sets up a per-user LaunchAgent, the controller under Documents/Image-Line/FL Studio/Settings/Hardware/FL Presence, and a helper in ~/Library/Application Support/FLPresence. No administrator privileges are needed. Prebuilt releases are ad-hoc signed, without Apple notarization. If macOS blocks a downloaded binary, review the source and build locally.

## Artwork

Choose Windows, Zoom, Retro, Mac, Official, Light or White. The shared application hosts six icons and Official uses Image-Line’s hosted PNG. No uploads are needed. Each person’s activity is sent to their own locally running Discord client.

Windows uses the standalone fruit from FL Studio’s installed BigFruit.png, without a tile. Mac uses the local application icon. The source build generates both from the local installation. The build downloads the Official preview from Image-Line, falling back to the Mac preview offline.

## Optional GitHub link

The large image links to https://github.com/s63s/fl-presence. To override this, put another owner/repo in ~/Library/Application Support/FLPresence/repository.txt and restart the helper. The large artwork opens the repository in Discord clients supporting large_url. Leave it blank to omit the link.

## Sharing and detection

- Choose the plain name, short version or full year. FL Presence reads the running FL Studio bundle version on startup, falling back to the installed app. Build 26.x offers FL Studio, FL Studio 26 and FL Studio 2026. Unknown builds use the plain name. Change the nine labels, set an away interval from 1 to 60 minutes, or disable dynamic text to use the default label.
- The controller checks focused editors, playback and recording using [Image-Line MIDI scripting](https://www.image-line.com/fl-studio-learning/fl-studio-online-manual/html/midi_scripting.htm). Recording includes MIDI. Export detection relies on English hints and can miss renders. Away uses Mac-wide inactivity. The helper reads elapsed input times, not key contents.
- BPM and project sharing start off. The virtual MIDI output carries mode and tempo locally. Only enabled details are included in Discord activity. Unsupported or stale tempo readings are omitted. Project and tempo are hidden while away.
- Use a public alias for a predictable project label. With project sharing on and no alias, the helper checks the main FL window for an .flp filename. This needs macOS Accessibility permission for the Presence executable in ~/Library/Application Support/FLPresence. Grant it only if comfortable. No filename appears if permission or title data is missing. Project names may be public. No project files or audio are read.
- Preferences and aliases are stored locally in settings.json. The last-ack file records the latest accepted activity without the project or BPM line.

## Startup and troubleshooting

Open **Startup** to turn on automatic launch, enable an optional check at login, or manually start, stop and restart the helper. Switches take effect immediately. Automatic launch defaults to on and the login check defaults to off. Both settings persist across upgrades. Turn both off for manual operation. Closing settings does not stop Discord activity.

macOS launchd watches the FL Studio Support/Logs/Startup directory for changes. It does not read log contents. The helper exits after the last FL instance quits. Other directory changes can wake it for a five-second launch check. If logging is disabled or the folder moves, automatic startup can fail. Update the paths in manage.command for custom installations.

With FL Studio open, restart a missed launch using `launchctl kickstart "gui/$(id -u)/local.flpresence.listener"`. If the activity stays generic, verify both virtual ports and reload the controller. Check Discord activity privacy and desktop connectivity.

## Build, test and remove

```sh
zsh build.command
swiftc Shared.swift Tests/OptionsTests.swift -o build/check
./build/check
python3 Tests/controller.py
```

Run `zsh manage.command remove` from the installer folder to unload the rule, remove the controller and helper, and move the settings app to Trash. It retains settings.json for reinstall. Delete that file manually to forget saved preferences.

## Artwork and rights

Independent project, unaffiliated with Image-Line or Discord. FL Studio, the fruit logo and Discord marks belong to their respective owners. The two supplied reference icons retain their original owners’ rights. No trademark or third-party artwork license is granted. Check redistribution rights before publishing artwork or binary releases.
