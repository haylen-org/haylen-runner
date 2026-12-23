<p align="center">
    <a href="https://github.com/haylen-org/haylen-runner" target="_blank" rel="noopener noreferrer"><img width="120" src="extras/images/symbol.svg" alt=""></a>
</p>

<h1 align="center">Haylen Runner</h1>

<p align="center">
    <a href="https://github.com/haylen-org/haylen-runner/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="License: MIT"></a>
    <a href="https://github.com/haylen-org/haylen"><img src="https://img.shields.io/badge/made%20with-Haylen-07112F.svg" alt="Made with Haylen"></a>
    <a href="https://github.com/varn-org/varn"><img src="https://img.shields.io/badge/Lua-Varn-000080.svg" alt="Lua through Varn"></a>
</p>

<p align="center">
Open Haylen projects on your phone, tablet, TV or desktop from a URL, QR code, ZIP or folder.
</p>

<br>

## What it is

Haylen Runner opens [Haylen](https://github.com/haylen-org/haylen) projects. Paste a project ZIP URL, scan a QR code or open a Runner link. **Local files** opens a ZIP or a folder where the platform has a picker. **History** keeps the projects you opened, with the latest first. Choose a row to open it again. Confirm **Clear history** before Runner removes the entries and its own copies.

The runner is a Haylen app written in Lua. It runs the selected project with `haylen.launch` and native access disabled. The runner comes back when the app quits, or when you hold the way back of the device, which no app can take:

| Device | Hold for a moment |
| --- | --- |
| Keyboard, on desktops, the web and tablets | Escape |
| Apple TV and Android TV remote | Play and pause |
| Android TV remote without play and pause | Back |
| Game controller, on every device | Menu and Options together, also called Start and Select |
| Touch screen | Three fingers that stay still |

No single press leaves the open project. A short press of the back button of a remote, a controller or a phone reaches the project as its Escape key, since apps and games use it as a button of their own. On Android TV the runner also takes a hold of Back, since many of its remotes have no play and pause, while Android 13 reports only the release of that button, so there the way back is play and pause, the hold of a keyboard or a controller, or the way to quit that the project offers. A panel in the Runner theme fills its bar while you hold, and the app hears a short press as always. The open project controls how it fills the window and places its own content around system insets.

While you make an app, `tools/serve.py` serves it from your computer and prints a QR code. The runner then plays it with hot reload: every file you save reloads on the device, without building anything for that device.

Publishing the runner in a store is optional. Anyone builds it from this repository and installs it on their own devices, as [build and install](#build-and-install) explains.

## Features

- 🕘 A separate History screen for links, ZIPs and folders, with one-tap reopening and confirmation before clearing the list.
- ↩️ A way back to the runner from any app on every device, which the app cannot block.
- 🔁 Hot reload of the apps that `tools/serve.py` serves, with the keys of the run that reload, restart and reach the developer console of the app on the device.
- 🔗 The links `haylen-runner://open/url/<address>` and `haylen-runner://open/path/<path>`, which open the runner from the QR code that the camera of the device reads, from a browser, from another app, from a terminal or from the page address on the web, and open the next app while one plays, as [Links](#links) shows.
- 📷 A button that reads the address or the link from a QR code with the camera, where the device has one.
- ⌨️ A field to type or paste the address of a zip file, which opens it with the Open button or the Go key of the keyboard.
- 📥 Download progress for URL opens and native file pickers for local projects.
- ℹ️ The versions of the runner, of Haylen and of the system.
- 📱 Portrait and landscape on phones and tablets, with full-width bars and controls inset from system indicators. Whole pages transition with their own toolbars. History uses a back arrow and asks before removing one entry or clearing the list.
- 📺 A layout of its own on the Apple TV and Android TV, with the tabs Home and History at the top, large cards of the recent projects and a History whose rows the remote and the controller open and remove from the couch.

## Open a local project

Choose **Local files** and select **Open ZIP** or **Open folder**. A project folder contains `haylen.json` and `source/main.lua`. Create a portable ZIP with `haylen app zip <folder>`. Use that command when a project references plugins outside its folder so the ZIP includes their Lua modules.

| Platform | ZIP | Folder | Reopening from History |
| --- | --- | --- | --- |
| macOS, Windows and Linux | File picker | Folder picker | Reads the original path again so edits are available on the next open. |
| iPhone, iPad, Catalyst and visionOS | Document picker | Folder picker | Runs a private copy. Select the original again to take its latest files. |
| Android | Document picker | Storage Access Framework folder picker | Runs a private copy. The device needs a document provider. |
| Web | Browser file picker | Browser folder picker | Runs a private copy in browser storage. The browser needs directory selection support. |
| tvOS | URL | URL | Reopens the project by URL. Apple TV has no system document picker. |

**Remove** and **Clear history** leave your original local projects in place. To reload changes during a running session, serve the project and open its URL.

## Serve an app while you make it

The tool `tools/serve.py` of this repository needs Python 3 and the command `haylen` of a checkout of Haylen on `PATH`, or named with `--haylen`:

```sh
python3 tools/serve.py ~/apps/my-game
python3 tools/serve.py ~/apps/my-game --port 8100 --haylen ~/haylen/haylen
```

It runs `haylen app serve <app>`, which serves the zip of the app and its development server on one port of your computer, both behind a token of the run, and passes on every option it does not know, such as `--port` and `--host`. It prints the QR code of the link of the runner, the link, the address of the zip and the keys of the run:

```text
  App         My Game ("com.example.mygame")
  Address     http://192.168.1.20:8000/haylen/3f9a1c2b7d4e/app.zip
  Hot reload  Every file saved in the app reloads in the players that play it
```

Then open the app on the device in one of these ways:

- Point the camera of the system at the QR code on iPhones, iPads and Android devices, and tap the link it shows, which opens the runner.
- Tap **Scan QR code** in Runner.
- Type or paste the address into the runner, which suits TVs and desktops.

The device and the computer must share a network. In a browser, the project server also needs to allow requests from the Runner page origin. The first download from your computer asks for the access to the local network where the system asks for it, on iOS, iPadOS, tvOS, visionOS, macOS and Android 17. Save a file of the app, and it reloads on the device. The keys `r`, `R` and `d` of the terminal reload what changed, restart the app and run a line of the developer console of the app on the device. Quit the app, or hold the way back of the device, to go back to the runner. The key `q` stops the server.

A zip that you serve yourself opens too, such as one that `haylen app zip <app>` writes, served with `python3 -m http.server` in its folder at `http://192.168.1.20:8000/app.zip`. Such an app plays as it is, without hot reload.

The runner plays an app without native access, so the app has no `ffi`, `process` or `haylen.native` and reaches the system only through the Haylen API and the plugins of the runner. The runner carries the native parts of its own plugins only, so a plugin of the app whose native part the runner lacks answers its calls with `unsupported`. The runner plays the package of a Lua app, so C++ apps run with `haylen app run --target <target>` on each platform.

## Links

A link of the runner opens a project from anywhere that opens links: the camera of the device reading a QR code, a browser, another app, a terminal or a script. Its value is percent-encoded, so every `/`, `:`, `?` and `#` of the address or the path is written as `%2F`, `%3A`, `%3F` and `%23`. A link that arrives while a project plays ends it, and the runner opens the project of the new link.

| Link | Opens | Where |
| --- | --- | --- |
| `haylen-runner://open/url/<address>` | The project ZIP at an `http://` or `https://` address, with hot reload when `tools/serve.py` serves it | Every platform |
| `haylen-runner://open/path/<path>` | The project folder, which holds `haylen.json`, or the project ZIP at a path of this computer | macOS, Windows and Linux |

The runner checks whether a path names a folder or a file. A folder must hold `haylen.json`, and a file must be a `.zip` package. Like a project that **Local files** opens on a desktop, a project opened by its path reads its files again from that path every time it opens from History. Phones, tablets, TVs and browsers reach a file of another app only through the pickers of the system, so there a path link says to use **Local** or the address of the project instead.

Open the ZIP that `tools/serve.py` serves:

```text
haylen-runner://open/url/http%3A%2F%2F192.168.1.20%3A8000%2Fhaylen%2F3f9a1c2b7d4e%2Fapp.zip
```

Open a project ZIP from a web server:

```text
haylen-runner://open/url/https%3A%2F%2Fhaylenengine.com%2Fexamples%2Fphoto-social.zip
```

Open the folder of an app on a Mac or Linux, and a ZIP on Windows:

```text
haylen-runner://open/path/%2FUsers%2Fana%2Fapps%2Fmy-game
haylen-runner://open/path/C%3A%5CUsers%5Cana%5Cmy-game.zip
```

The command `open` of macOS, `xdg-open` of Linux, `start` of the Windows Command Prompt, `xcrun simctl openurl` of an Apple simulator and `adb shell am start` of Android open a link from a terminal:

```sh
open "haylen-runner://open/path/%2FUsers%2Fana%2Fapps%2Fmy-game"
xdg-open "haylen-runner://open/path/%2Fhome%2Fana%2Fapps%2Fmy-game"
start "" "haylen-runner://open/path/C%3A%5CUsers%5Cana%5Cmy-game.zip"
xcrun simctl openurl booted "haylen-runner://open/url/http%3A%2F%2F192.168.1.20%3A8000%2Fhaylen%2F3f9a1c2b7d4e%2Fapp.zip"
adb shell am start -a android.intent.action.VIEW -d "haylen-runner://open/url/http%3A%2F%2F192.168.1.20%3A8000%2Fhaylen%2F3f9a1c2b7d4e%2Fapp.zip"
```

Python writes the value of a link with `urllib.parse.quote(value, safe='')`, and JavaScript with `encodeURIComponent(value)`. A link that names no project, such as `haylen-runner://open/zip/...` or an address that does not start with `http://` or `https://`, opens nothing and shows on the home screen the forms that the runner takes.

## Platforms

| | Platform | QR scanner | Link of the runner |
| --- | --- | --- | --- |
| 📱 | iOS and iPadOS | Yes | Yes, also from the camera of the system |
| 💻 | Mac Catalyst | Yes | Yes |
| 📺 | tvOS | No | Yes, from another app or `xcrun simctl openurl` |
| 🥽 | visionOS | No | Yes |
| 🖥️ | macOS | No | Yes |
| 🤖 | Android phones, tablets and TVs from one APK | Phones and tablets | Yes, from the camera app of the device when it opens links |
| 🌐 | Web | No | The hash of the page address, such as `#open/url/http%3A%2F%2F...` |
| 🪟 | Windows | No | Yes, once the installer or `haylen app run --target windows` registered the scheme |
| 🐧 | Linux | No | Yes, once the package or `haylen app run --target linux` registered the scheme |

TVs, desktops and browsers have no QR scanner, so the button shows only where the device reads codes. The camera app of an Android device decides whether it opens links of other schemes, so where it only shows the text, read the code with the scanner of the runner.

The runner opens by its scheme alone. A universal link of Apple platforms or an App Link of Android needs a web domain that vouches for the signature of the build, and every person signs their own build, so whoever owns a domain can add one to their own build of the runner.

On Windows and Linux a link starts a new process of the runner, which hands the link to the runner that runs already and ends, so one runner takes every link. The installer of Windows and the package of Linux register the scheme, and so does `haylen app run --target windows` or `--target linux` for the runner of its build folder. The desktop player of `haylen app run` has no scheme of its own, so a link opens an installed runner: the app that the installer, the package or `haylen app run` with a target puts on the computer, and on macOS the app that `haylen app run --target macos` builds.

## Build and install

Put the root of a current [Haylen checkout](https://github.com/haylen-org/haylen) on `PATH`, then clone Runner:

```sh
git clone https://github.com/haylen-org/haylen-runner.git
cd haylen-runner
```

The CLI builds the SDK for the current Haylen revision when it needs it. It also fetches System Dialogs, System Permissions, Local Network and External Links from the branch `main` of the Haylen Plugins repository at the commit that `haylen.lock` records, which `haylen plugin update` moves to the latest commit of the branch. Use `haylen doctor --target <target>` to inspect the toolchain. The Release configuration ships the runner as its protected release, with keys that Haylen creates for the runner in your configuration folder the first time.

### iPhone and iPad

1. Connect the device, turn on its developer mode, and list it with `haylen devices`.
2. Name your Apple team, a free personal team works, with `export HAYLEN_APPLE_TEAM=<team id>`, or in `platforms.apple.team` of your copy of `haylen.json`.
3. Build, install and start the runner:

```sh
haylen app run --target ios --device <device id> --config Release
```

A free personal team signs builds that the device trusts for seven days, after which you run the command again. The first launch asks you to trust the developer in the settings of the device.

### Apple TV

Pair the Apple TV with Xcode, then build it the same way with its id:

```sh
haylen app run --target tvos --device <device id> --config Release
```

On the TV, type the address that `tools/serve.py` prints into the runner with the remote.

### Android phones, tablets and TVs

1. Turn on the developer options and USB or wireless debugging of the device, and list it with `haylen devices`.
2. Create the upload key that signs the release builds once, which stays in `platform/android/keystore/`, outside git:

```sh
haylen app sign --target android
```

3. Build, install and start the runner:

```sh
haylen app run --target android --device <serial> --config Release
```

One APK serves phones, tablets and Android TV.

### Desktops

```sh
haylen app run --target macos --config Release
haylen app run --target windows --config Release
haylen app run --target linux --config Release
```

The command builds the app into the build folder of the runner under `build/apps/` of the Haylen checkout, from where you copy it, and `haylen app package --target windows --format installer` or `--target linux` makes its installer.

### Web

```sh
haylen app run --target web --open
```

The page serves on your computer, so it reaches the server of `tools/serve.py` on the same network. Open an address with the field, or with the hash of the page address, which holds a link without its scheme, such as `http://127.0.0.1:8000/#open/url/http%3A%2F%2F192.168.1.20%3A8100%2Fhaylen%2F3f9a1c2b7d4e%2Fapp.zip`.

### Platform settings

The runner keeps no platform project. Every build generates the project of its target under `build/apps/` of the Haylen checkout. What the runner changes on purpose sits in the `platforms` section of `haylen.json`: Android allows cleartext traffic, since development servers serve plain HTTP, and iOS, Mac Catalyst and tvOS allow local networking and explain the access to the local network. Show every value of a target with its origin:

```sh
haylen project inspect --target ios
```

### Development builds

`haylen app run` plays the runner itself in the desktop player with hot reload, and `haylen app run --target ios-simulator`, `tvos-simulator`, `visionos-simulator`, `android` or `web` builds it in the Debug configuration and launches it. Build and check a release build of a target without launching it with `haylen app build --target <target> --config Release`.

The UI tests in `ui-tests/` drive the runner with the probe app of `ui-tests/probe` on an Apple simulator, on this Mac, on an Android device or emulator and on this Windows machine. They open the probe by the link of its address and check that it runs without native access, that a save reloads it and that the runner comes back. They check the message of each link that the runner refuses, and on a Mac and on Windows they open the probe by the links of the path of its folder and of its ZIP. The iPhone, iPad and Android phone and tablet tests check both orientations and both confirmations of History. The Apple TV and Android TV tests check the tabs at the top and move the focus with the remote through Home and History to open, remove and clear projects, and on Android TV a hold of Back or of play and pause leaves the probe. Haylen runs no UI tests on Linux and in browsers, so the links there are checked by hand. The tool `tools/ui-tests.py` zips and serves the probe and runs them with `haylen app test`. On Android it needs the serial of a running device or emulator, since it writes the address of the probe to a file of the device that the tests read:

```sh
python3 tools/ui-tests.py --target ios-simulator --device "iPhone 18 Pro"
python3 tools/ui-tests.py --target tvos-simulator --device "Apple TV 4K (3rd generation)"
python3 tools/ui-tests.py --target macos
python3 tools/ui-tests.py --target android --device emulator-5554
python3 tools/ui-tests.py --target windows
```

## Layout

| Path | What it holds |
| --- | --- |
| `haylen.json` | The identity `com.haylen.runner`, the window, the design size, the splash, the plugins of the runner and the settings of its generated projects. |
| `source/` | Runner scene, theme, home and history screens, link handling and project storage. |
| `tools/` | `serve.py`, which serves an app with hot reload and prints the QR code of its link, with the QR encoder of `qr_code.py` and their tests in `test_serve.py` and `test_qr_code.py`, and `ui-tests.py`, which runs the UI tests. |
| `ui-tests/` | The UI tests of the runner, in Swift in `apple/`, in Kotlin in `android/` and in Python in `windows/`, and the probe app they open. |
| `content/` | The logo of the splash and the logo and icons of the home screen. |
| `plugins/qr-scanner/` | The plugin that reads QR codes with the camera on iPhones, iPads, Macs and Android devices. |
| `plugins/url-scheme/` | The plugin that registers the scheme of the links of the runner on every platform and hands the runner its links. |

The file [`AGENTS.md`](AGENTS.md) describes how the runner works and the rules that every change follows.

## License

Haylen Runner is free for personal and commercial work, forever, under the [MIT License](LICENSE). Every contribution becomes part of it under the same license.
