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

The target is macOS on Apple silicon (arm64). Other platforms are not built or tested here, and the Linux
support libraries (`mcpelauncher-linux-bin`) are not part of this repository.

Every submodule comes from [Riftal-Games](https://github.com/Riftal-Games), where bmac maintains its own copy of
each one; no submodule is fetched from the upstream owners. Each of those repositories says in its README which project
it comes from and what licence that project states.

bmac's changes are ordinary commits on the `bmac` branch of the submodule they belong to:

| Repository (`bmac` branch) | What the commits do |
|---|---|
| [android_bionic](https://github.com/Riftal-Games/android_bionic) (the linker's `bionic`) | Stops the linker taking the execute permission from code that follows a writable segment on 16 KiB pages; 1.26.x libraries crashed while loading |
| [mcpelauncher-linker](https://github.com/Riftal-Games/mcpelauncher-linker) | Takes `bionic` and `core` from Riftal-Games, with `bionic` on its `bmac` branch |
| [mcpelauncher-client](https://github.com/Riftal-Games/mcpelauncher-client) | Implements `MainActivity.getTotalSpace`, so the game no longer sees an empty disk and can create a world |
| | Finds the `--webrtc-debug` switches under their 1.26 name (`webrtc::` instead of `rtc::`) |
| | Binds the HTTP JNI entry points to the game's own `libHttpClient`, so HTTP requests complete on 1.26.x |
| | Adds `--window-title` (`-wt`) for the game window's title |
| | Hides the in-window menu bar unless `--menubar` (`-mb`) is given |
| | Reads the sign-in window's output to the end, so a long sign-in result is not cut |
| | Quits the game on SIGTERM through the activity's pause, stop and destroy callbacks, instead of dropping the signal |
| | Closing the window (Cmd+Q, the close button, the menu's Quit) quits the game through the same callbacks, so the world is saved; the client exits by itself 10 s later if the game does not |
| | Passes the stack arguments of `glCopyImageSubData` to the host in macOS's layout, so the game's texture copies are no longer empty on Apple silicon |
| | Does the same for `glBlitFramebuffer`, `glTexSubImage3D` and `glCompressedTexSubImage3D`, which the host refused with a GL error |
| | Takes three upstream commits newer than the fork's base: a form of `doRequestAsync` the 27.0 betas call, the newer text input only from 1.26.50 on, and no more dump of all Java classes when the mouse pointer is released |
| | Takes keyboard and mouse input from a local socket when started with `--input-socket` (`-is`), so another program of the same user can play while the window is behind others |
| [mcpelauncher-core](https://github.com/Riftal-Games/mcpelauncher-core) | Replaces `getifaddrs` and `freeifaddrs` under their 1.26 name (`webrtc::` instead of `rtc::`) |
| | Takes three upstream commits newer than the fork's base: the 26.70 start-up fault repair answers SIGSEGV only, and the Linux repairs sit beside it in the crash handler |
| [libc-shim](https://github.com/Riftal-Games/libc-shim) | Makes timed waits on monotonic condition variables wait on macOS instead of returning at once |

[mcpelauncher-mac-bin](https://github.com/Riftal-Games/mcpelauncher-mac-bin) holds upstream's prebuilt support
libraries without FMOD, which is proprietary. The client then uses the game's own audio library.

bmac's [docs/upstream/patches.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/patches.md) lists
every change with its commit and the reason in full, and
[core-build.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/core-build.md) lists the repositories.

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
git submodule update --init --recursive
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

The client is `build/mcpelauncher-client/mcpelauncher-client`. How to start a game with it, and where the graphics
libraries go, is in bmac's
[docs/upstream/core-build.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/core-build.md) and
[client-cli.md](https://github.com/Riftal-Games/bmac/blob/main/docs/upstream/client-cli.md).

## Changing the engine

Commit to the `bmac` branch of the submodule's repository, one concern per commit with the reason in the message,
then move this repository's pin to that commit. A change to `bionic` also needs the linker's pin moved.

## Licence

GPL-3.0, the same as upstream; see [LICENSE](LICENSE). The submodules carry their own licences, and several
of them state none.
