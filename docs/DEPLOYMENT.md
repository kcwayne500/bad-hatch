# Building and deploying Battle Pets

## Play the evaluation build

Open the [GitHub Pages game](https://kcwayne500.github.io/bad-hatch/) in a WebGL 2 browser. A desktop-sized window works best. Enter a name (blank uses Rusty), select **Begin the Season**, then feed, train and enter a battle. A victory opens a choice of three prizes. Closing the tab or refreshing ends the session.

[Phase 1 downloads](https://github.com/kcwayne500/bad-hatch/releases/tag/phase-1) include a Linux x86_64 archive and a debug-signed Android evaluation APK. Extract the Linux archive and launch `./battle-pets.x86_64` on a graphical Linux desktop. Android supports arm64-v8a and x86_64. To install on your own Android device, open the APK on it or use `adb -s YOUR_DEVICE install battle-pets.apk`. Keep the supplied licenses with redistributed builds.

## Set up a Linux x86_64 development machine

Install Git, Bash, curl, unzip, tar, coreutils and Python 3 with venv/pip. Godot needs a working GL desktop for interactive native play. Run from the repository root.

```sh
git clone https://github.com/kcwayne500/bad-hatch.git
cd bad-hatch
git remote add upstream https://github.com/mansyar/battle-pets.git
scripts/setup.sh
scripts/test.sh --coverage --min 80
```

Setup verifies the Godot editor and official export-template archives against pinned SHA-512 hashes, installs the templates used by the three presets, creates a local Python environment for gd-tools 0.10.0 and installs the isolated .NET 8.0.428 SDK if needed. Allow several GB of free space during installation. Engine binaries and the SDK live in `${XDG_CACHE_HOME:-$HOME/.cache}/bad-hatch`. Templates are under `${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable`. Python packages live in the checkout's `.venv`. The script uses the Godot binary for a headless import before builds or tests. [Godot release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)

Open the project in the editor with `~/.cache/bad-hatch/godot --editor --path godot` using the default cache path. Press F6 for the current scene or F5 for the full season. To exercise a single seeded battle or season from the shell, use the CLI commands in the README, substituting the installed binary for `godot`. To run generator tests alone, use the isolated SDK:

```sh
cd tools/ppc/harness
~/.cache/bad-hatch/dotnet/dotnet run -c Release -- test reports all 100
~/.cache/bad-hatch/dotnet/dotnet run -c Release -- bake reports/sample quadruped:42 name=Smoke
```

## Build and preview

```sh
scripts/build.sh web
python3 scripts/serve.py --port 8765
# In another terminal, build the native executable
scripts/build.sh linux
```

The preview serves only `dist/web` over loopback at `http://127.0.0.1:8765/`. The native executable is `dist/linux/battle-pets.x86_64` with embedded game data. For an Android debug export, provide the local SDK and JDK paths. The verified host used OpenJDK 21, SDK build-tools 36.0.0 and Android platform 36.

```sh
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
export ANDROID_HOME="$HOME/Android/Sdk"
scripts/build.sh android
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose dist/android/battle-pets.apk
```

The Android script creates temporary editor settings containing those paths. Godot manages the standard development keystore in user storage. Its key and settings are outside Git. This is a sideload build. Store release signing, Play distribution and physical-device qualification require separate work.

## Publish, verify and roll back

With Git push access and a GitHub CLI login that can administer the fork's Pages site, run `scripts/deploy.sh`. It builds the single-threaded Compatibility export, stages only named game files and license notices in a temporary checkout, pushes a normal fast-forward update to `gh-pages`, and enables branch publishing on first deployment. Pages serves the branch root over HTTPS. No credentials or game backend are required in the browser.

```sh
gh api repos/kcwayne500/bad-hatch/pages/builds/latest --jq '{status,commit}'
curl -fsSI https://kcwayne500.github.io/bad-hatch/index.wasm
curl -fsSI https://kcwayne500.github.io/bad-hatch/index.pck
```

Confirm the published revision is built and both requests return 200. The server must serve Wasm as `application/wasm`, JavaScript as a JavaScript MIME type and the pack as `application/octet-stream`. This release uses neither threads nor GDExtension. Cross-origin isolation headers are optional for this preset. Keep the export filenames together on the same origin. Verify the game in a browser through the reward screen after each deployment. [Godot web export requirements](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

To restore an earlier site, revert the faulty deployment commit on `gh-pages` and push the revert, or check out the known-good source release and rerun the deployment script. The original source tag and Phase 1 release are separate restore points.
