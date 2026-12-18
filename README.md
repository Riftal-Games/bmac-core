# bmac-core

bmac-core is the engine of [bmac](https://github.com/Riftal-Games/bmac), a macOS launcher for Minecraft: Bedrock
Edition. It loads the Android version of the game and runs it in a window. bmac starts it as a separate process;
the two share no code.

It is a fork of [minecraft-linux/mcpelauncher-manifest](https://github.com/minecraft-linux/mcpelauncher-manifest)
(branch `ng`). Almost everything here is the work of the mcpelauncher authors and contributors. Upstream's
[README](https://github.com/minecraft-linux/mcpelauncher-manifest#readme) has its system requirements, supported
game versions and known bugs.

This project is unofficial. It is not affiliated with, endorsed by or supported by Mojang or Microsoft. It
contains no game files: you need your own copy of the game.

## What the fork adds

The target is macOS on Apple silicon (arm64). Other platforms are not built or tested here.

- Submodule pins for `mcpelauncher-core`, `libc-shim` and `mcpelauncher-client` moved to newer upstream commits,
  which game 1.26.x needs.
- `bmac-prepare.sh`, which checks the submodules out from their upstream repositories and applies the patches.
- Patches to submodules, kept as files under [`patches/<submodule path>/`](patches) because the submodules are not
  forked. Each file starts with what it changes and why:

| Patch | What it does |
|---|---|
| `mcpelauncher-linker/bionic/01-writable-segment-page-rounding` | Stops the linker taking the execute permission from code that follows a writable segment on 16 KiB pages; 1.26.x libraries crashed while loading |
| `mcpelauncher-client/01-get-total-space` | Implements `MainActivity.getTotalSpace`, so the game no longer sees an empty disk and can create a world |
| `mcpelauncher-core/01-webrtc-ifaddrs-hook-names`, `mcpelauncher-client/02-webrtc-debug-names` | Finds the hooked WebRTC functions under their 1.26 name (`webrtc::` instead of `rtc::`) |
| `libc-shim/01-macos-condvar-monotonic-clock` | Makes timed waits on monotonic condition variables wait on macOS instead of returning at once |
| `mcpelauncher-client/03-httpclient-jni-binding` | Binds the HTTP JNI entry points to the game's own `libHttpClient`, so HTTP requests complete on 1.26.x |
| `mcpelauncher-client/04-window-title` | Adds `--window-title` (`-wt`) for the game window's title |
| `mcpelauncher-client/05-menubar-flag` | Hides the in-window menu bar unless `--menubar` (`-mb`) is given |

bmac's [docs/upstream/patches.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/patches.md) lists
every change with its commit and the reason in full.

## Tested game versions

In testing on macOS arm64, 1.21.72.01 and 1.26.71.1 start and load a world; neither is a supported release yet.

1.26.71.1 also needs files that are not in this repository: a compatibility mod, two replacement libraries and the
ANGLE and MoltenVK graphics libraries. bmac's
[ADR-011](https://github.com/Riftal-Games/bmac/blob/main/docs/decisions/ADR-011-latest-release-run.md) and
[ADR-013](https://github.com/Riftal-Games/bmac/blob/main/docs/decisions/ADR-013-libmaesdk-substitute.md) describe
them. Neither this repository nor bmac contains them: they come from the user's own downloads or are built on
the user's machine.

## Build on macOS

Needs Xcode's command line tools and Homebrew `cmake`, `ninja` and `openssl@3`.

```sh
git clone https://github.com/Riftal-Games/bmac-core
cd bmac-core
./bmac-prepare.sh
cmake -S . -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DBUILD_UI=OFF -DBUILD_WEBVIEW=OFF -DENABLE_QT_ERROR_UI=OFF \
  -DMSA_DAEMON_PATH=. -DXAL_WEBVIEW_QT_PATH=. \
  -DUSE_OWN_CURL=ON \
  -DOPENSSL_ROOT_DIR="$(brew --prefix openssl@3)"
ninja -C build mcpelauncher-client
```

A plain `git submodule update` fails in a clone of this fork, because upstream's relative submodule URLs resolve
against the fork's owner; `bmac-prepare.sh` handles that. Running it again changes nothing.

The client is `build/mcpelauncher-client/mcpelauncher-client`. How to start a game with it, and where the graphics
libraries go, is in bmac's
[docs/upstream/core-build.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/core-build.md) and
[client-cli.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/client-cli.md).

## Changing a patch

Work on commits in the prepared submodule, so two patches that touch one file stay separate. One concern per
patch file.

1. With the submodule at its pinned commit and no patch applied, apply and commit each patch in name order
   (`git apply --index`), with the patch's description as the commit message.
2. Amend the commit of the patch you change, or add a commit for a new one.
3. Write every commit after the pinned one back to its file, in the same order:
   `git show --format=%B <commit> | cat -s > patches/<submodule path>/<nn>-<name>.patch`.

That is the commit message and diff, without `git format-patch`'s header and stats; the header would put the
committer's name and address into the patch file.

## Licence

GPL-3.0, the same as upstream; see [LICENSE](LICENSE). The submodules carry their own licences.
