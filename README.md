<p align="center"><img src="docs/icon.png" width="112" alt=""></p>
<h1 align="center">Tuckbar</h1>
<p align="center"><b>It's for macOS 27. But it doesn't ask for permissions.</b></p>

<p align="center"><img src="docs/demo.gif" width="680" alt="Animation: menu bar icons slide away behind an arrow, and a group of three opens and closes with a click"></p>

Tuckbar hides the menu bar icons you don't need to see all the time. Pick the apps, click the arrow, and they are gone. Click again and they are back. Or put a few behind one icon of their own.

macOS 27 broke the trick that older menu bar tidiers relied on. Tuckbar uses the system's own way of hiding icons, and you pick apps from a list, so it needs no Accessibility or Screen Recording access.

## Install

```sh
brew tap iiy9/tuckbar https://github.com/iiy9/tuckbar
brew install iiy9/tuckbar/tuckbar
tuckbar
```

The last command copies Tuckbar to `/Applications` and opens it. Run it again after an update.

Homebrew builds Tuckbar on your Mac, which needs Xcode 27 or its Command Line Tools. There is no ready-made download, because the app is not notarized by Apple.

To build it without Homebrew, install Xcode or its Command Line Tools (26 or later), then:

```sh
git clone https://github.com/iiy9/tuckbar
cd tuckbar
./build.sh install
```

Requires macOS 27.

## Use

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/panel-dark.png">
    <img src="docs/panel-light.png" width="352" alt="The Tuckbar panel: groups on top, then a list of apps with a menu for each, and settings below">
  </picture>
</p>

- **Click the arrow** to hide or show the apps you picked.
- **Right-click the arrow** to pick apps, make groups and change settings.
- **Groups** put several apps behind one icon. Click it to show only their icons, and again to hide them.
- **Lost the arrow?** Open Tuckbar again from Applications. Every icon comes back.

Shown icons hide again after 10 seconds, unless you are using one of them. You can change that or turn it off. Quitting Tuckbar brings every icon back.

## Limits

- Tuckbar uses a private macOS framework, `MenuBarClientCore`. A macOS update may break it. If the framework is missing, icons stay visible and the panel says so.
- The clock, Wi-Fi, Control Center and other system items always stay visible.
- A group shows its icons where they normally sit, not in a menu under the group icon.
- The menu bar is packed to the right, so an icon that comes or goes shifts everything on its left. Hold Command and drag the icons you hide to the left end once, and the rest stays still.
- Hiding works per app. An app with several icons hides all of them.
- macOS does not say which apps have an icon, so hiding some apps in the list may do nothing.
- Apps running from outside `/Applications` may disappear while icons are hidden, even if you did not pick them. macOS does not always recognize them.
- Tuckbar itself only works from `/Applications`, for the same reason.

## Uninstall

Turn off **Start at login**, then:

```sh
tuckbar uninstall
brew uninstall tuckbar
```

## How it works

macOS 27 can limit the menu bar to a list of allowed apps. Tuckbar asks for that list to contain every running app except the ones you picked. When Tuckbar quits, macOS lifts the limit.

| File | What it does |
|---|---|
| `Sources/Store.swift` | Settings, the app list, hiding and showing |
| `Sources/PanelView.swift` | The panel |
| `Sources/main.swift` | The arrow in the menu bar |
| `Sources/Shim.m` | Calls into the private framework |
| `Tests/run.sh` | Checks which icons get tucked away |
| `Tools/render.sh` | Redraws the icon and the panel images |
| `Tools/demo.sh` | Redraws the animation, with made-up icons |

## More from this family

<p align="center">
  <a href="https://github.com/iiy9/portbar"><img src="https://raw.githubusercontent.com/iiy9/portbar/main/docs/card.png" width="32%" alt="Portbar: see what runs on which port, and stop it"></a>
  <a href="https://github.com/iiy9/clipbar"><img src="https://raw.githubusercontent.com/iiy9/clipbar/main/docs/card.png" width="32%" alt="Clipbar: find what you copied five copies ago"></a>
  <a href="https://github.com/iiy9/cambar"><img src="https://raw.githubusercontent.com/iiy9/cambar/main/docs/card.png" width="32%" alt="Cambar: check yourself before the call"></a>
</p>

## Contributing

Bug reports, ideas and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

[Hidden Bar](https://github.com/dwarvesf/hidden) worked out how to hide icons on macOS 27. Tuckbar learned it from there.

[MIT license](LICENSE)
