# Contributing

Bug reports, ideas and pull requests are welcome.

## Report a bug

Open an [issue](https://github.com/iiy9/tuckbar/issues/new/choose). The most useful details are your macOS version and the app whose icon misbehaved. Check the [limits](README.md#limits) first.

## Change the code

1. Fork the repository and create a branch.
2. Run `./build.sh install`. This replaces the copy in `/Applications` and opens it. Hiding does not work from any other folder.
3. Try your change on macOS 27: hide an icon, show it, and quit Tuckbar. Every icon should come back.
4. Open a pull request that says what changed and how you tried it.

If the panel looks different, run `./Tools/demo.sh` (needs ffmpeg) and commit the new animation.

For a larger change, open an issue first so we can agree on the approach.

If you change the panel or the icon, run `./Tools/render.sh` and commit the new images.

## Ground rules

- **No permissions.** Tuckbar must never ask for Accessibility, Screen Recording or any other access. Changes that need one will not be merged.
- **Never leave icons stuck.** If something fails, icons must stay visible or come back.
- Keep calls to the private framework inside `Sources/Shim.m`.
- Keep it small. No third-party dependencies.

By contributing you agree that your work is released under the [MIT license](LICENSE).
