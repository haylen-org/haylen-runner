# 🧭 Haylen Runner — project guide

Haylen Runner opens [Haylen](https://github.com/haylen-org/haylen) projects from URLs, QR codes, ZIP files and project folders. It is a Lua app. Projects run in a separate Haylen runtime with native access disabled and return to Runner when they quit.

This guide applies to every change. Follow Haylen's documented Lua and plugin APIs, write English code and documentation, and use comments only where they explain a decision the code cannot show. Fix a missing general platform capability in its plugin and an engine defect in Haylen. Use the platform API and show real failures. The project is MIT licensed.

## Screens and ownership

- `source/main.lua` installs the theme, subscribes to the app's URL scheme and starts the Runner scene.
- `source/runner.lua` owns the full-window navigation stack on phones, tablets, desktops and the web, and on TVs a frame with the tabs Home and History at the top, whose navigation tabs keep a full screen for each, and one active operation. Each operation sends progress and errors only to its originating screen. Incoming project links go through Home. Call a file picker from the Local files dialog input handler so browsers retain user activation.
- `source/page.lua` gives each page its own toolbar, safe content padding, version footer and status, except on TVs, where a page is its content under the tabs. The whole page moves through the navigation stack. Safe insets are measured against the stationary viewport so moving pages retain their dimensions.
- `source/screens/home.lua` shows the wordmark, URL form, Open and Scan where available, and the illustrated return hint. The Home form centers within the scroll viewport when it fits. Home opens Local or History from the toolbar. Local uses a folder icon and History uses a clock icon. Returning from a project starts Runner again. On TVs Home shows the form beside the title and the return hint, and the recent projects as a row of large cards that open with the remote.
- `source/screens/local-files.lua` presents the ZIP and folder choices.
- `source/screens/history.lua` lists successful opens, most recent first. Tapping a row opens its recorded source. The toolbar has a platform-appropriate back arrow. Removing an entry or clearing the list requires confirmation. Cancel leaves the source records and their copies intact. On TVs each row is a large card with an Open button that fills it and a Remove button, which the remote and the controller reach by focus, and Clear history sits beside the title.
- `source/style.lua` holds the shared dark colors, type sizes, contrast and focus styles. The frame fills the window with edge-to-edge toolbar and footer surfaces. Their padding follows the safe area and the physical UI scale, so labels and controls stay clear of system bars and cutouts. Screens use responsive rows, content width bounds and native scroll without visible scrollbars. Televisions take a theme of their own with larger type, controls and spacing, read from the couch. Keep visible copy short and in English.
- `haylen.json` declares `orientation: "any"`. Keep the app usable on portrait and landscape iPhones, iPads, Android phones and tablets, compact desktop windows and TVs using directional focus. The TV opens with focus on Open. The remote moves up to the URL field and the tabs, and down to the recent projects. Back on a TV tab other than Open goes to Open, and back on Open leaves the Runner as the platform does.

## Opening and storing projects

- `source/address.lua` reads direct HTTP or HTTPS URLs and the links `haylen-runner://open/url/<address>` and `haylen-runner://open/path/<path>`, with percent-encoded values, and refuses any other link with a sentence that names both forms. `source/projects.lua` checks whether a linked path is a folder with `haylen.json` or a `.zip` file, and opens it only on macOS, Windows and Linux, where the runner reads the original path. The scanner, typed field and deep links share that path. The web URL-scheme plugin turns the hash, a link without its scheme, into a link.
- `source/download.lua` streams downloads into private storage with a 512 MiB bound and a controller that cancels with its Lua task. A valid `Haylen-Development-Server` header supplies hot reload. Android local network access uses the **Local Network** plugin. Apple platforms ask on connection, with a usage description declared by that plugin.
- `source/projects.lua` validates every package with `haylen.packageInfoAsync` and launches the resulting path through `haylen.launch`. The scene passes the active theme colors to the engine return panel, and on Android TV turns on the return hold of Back, since many of its remotes have no play and pause. A local folder must contain `haylen.json` and its source and content. A ZIP comes from `haylen app zip` or has the same layout. A raw folder needs its plugin packages inside it. The ZIP command collects referenced plugin packages when it stages the app.
- Desktop selections keep the original path and read the updated ZIP or folder on every open. Selection on iOS, iPadOS, Catalyst, visionOS, Android and the web uses a Runner-owned copy because access from a document provider or browser is temporary. Folder copies validate entry types, depth and byte count. Choose the source again to refresh a copied project. Apple TV uses URLs because tvOS provides no document picker.
- `source/history.lua` stores up to 30 records in preferences. Stable IDs identify remote addresses or original paths, and private copies have independent IDs. A failed open leaves no new row. The store under `haylen.storage.root()/projects` owns downloaded and copied packages. Remove, Clear and eviction clean only this store. Startup removes orphaned copies.

## Plugins and platform setup

- `plugins/qr-scanner` provides the scanner on iOS, iPadOS, Catalyst and Android, and owns the permission `camera` through the System Permissions plugin. Android uses Google Play services, which needs no permission. `plugins/url-scheme` registers the Runner scheme through the `urlScheme` contribution of the core and supplies web hash links from its web module.
- The Haylen Plugins repository supplies System Dialogs, System Permissions, Local Network and External Links. External Links opens the published privacy policy from the version footer on platforms with a web browser. Their Git references name the branch `main`, and `haylen.lock` pins its commit for reproducible builds, which `haylen plugin update` moves. System Dialogs uses the selected path on desktop, document pickers on Apple platforms, the Storage Access Framework on Android and file inputs in browsers.
- App settings live in `haylen.json`. The project uses the current Lua template editor conventions. Its native integrations live in plugins. Build tools generate platform projects. Do not edit generated output. Android permits HTTP for development servers. Apple settings allow local networking.

## Verification

```sh
haylen app run
haylen app build --target macos --config Release
haylen app build --target android --config Release
haylen app build --target web --config Release
haylen project inspect --target ios-simulator
python3 -m unittest discover -s tools -p "test_*.py"
python3 tools/ui-tests.py --target ios-simulator --device <simulator>
python3 tools/ui-tests.py --target tvos-simulator --device <simulator>
python3 tools/ui-tests.py --target macos
python3 tools/ui-tests.py --target android --device <serial>
python3 tools/ui-tests.py --target windows
```

Use the CLI from the current Haylen checkout. Rebuild when the installed SDK revision changes. `tools/serve.py` serves a project for development and prints a Runner QR code. `ui-tests/` holds the app probe and the UI tests of Apple platforms, Android and Windows for URL launch, path links on the Mac and Windows, refused links, hot reload, orientation, return, page-local errors, both history confirmations, the layout of each kind of device, and the Apple TV and Android TV remotes moving the focus through Home and History to open, remove and clear projects. The Runner has no UI tests for Linux and for browsers, which `haylen app test` runs from `ui-tests/linux` and `ui-tests/web`. Every Python file keeps one class with static methods and a `main` that its `__main__` guard calls. Desktop, mobile, TV and web checks must distinguish actual runs from build verification and features that need physical hardware.

## Delivery

- Keep the project version at `0.0.1` until the owner releases `1.0.0`. The Runner displays the engine version reported by the SDK that built it.
- Build outputs, local fixtures, signing keys, screenshots and other temporary evidence stay out of Git.
- Check the staged files and the platform results before each commit. Every change is a commit pushed to `main`, whose subject may be the same generic sentence each time, such as `feature: add haylen runner`, with no body or trailer. The repository has no tag or release.
