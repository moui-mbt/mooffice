# MoSlide screenshot evidence

## M1 result

- Artifact: `docs/images/moslide-m1.png`
- Format: PNG, 2160×1440, RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `0fa6fd28d35755e6b02c11fe659cc5bfdd38fb03556ecbead9290240d5eaff11`
- The seeded app loads the demo, selects the body text shape `#3` on slide 2,
  opens its in-place editor, and sets the draft text to
  `正文 M1 已编辑 · 选择框 + 文本编辑`. The capture therefore shows the selection
  frame, all eight handles, the overlay text field, both real content thumbnails,
  and the dirty/status UI. OCR sanity checks see the title bar, toolbar,
  `1. MoOffice M0` / `2. M0 vertical spike` thumbnails, the edited CJK body text,
  and the `2/2` status line. A pixel sanity check finds the accent selection
  component spanning `(714,542)–(1389,896)`, which contains the 1.5px frame and
  the eight resize handles around the inset editor overlay.

The screenshot app is `tools/screenshot_m1` and uses the public `Msg`/`update`
path, so it does not special-case the renderer. The default requested command is:

```sh
moui agent screenshot --project . --app tools/screenshot_m1 \
  --out docs/images/moslide-m1.png --json
```

On this machine the default link line fails because only `libvulkan.so.1` is
installed while Skia requests the development name `-lvulkan`. The successful
offscreen capture reused the cached Skia and stub build plus a local linker
alias:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_m1 \
  --out "$ROOT/docs/images/moslide-m1.png" --json
```

The command returned:

```json
{
  "schemaVersion": 1,
  "ok": true,
  "tool": "agent.screenshot",
  "toolVersion": "0.10.7",
  "project": {
    "root": "/home/chuang/orca/workspaces/mooffice/mooffice-m0",
    "module": "moui-mbt/mooffice",
    "app": "tools/screenshot_m1"
  },
  "artifact": {
    "path": "/home/chuang/orca/workspaces/mooffice/mooffice-m0/docs/images/moslide-m1.png",
    "width": 2160,
    "height": 1440,
    "renderer": "skia",
    "scheme": "light"
  },
  "diagnostics": []
}
```

The raw response is also stored in
`docs/evidence/moslide-m1-screenshot-skia.txt`. This is a real offscreen
Skia render, not a mocked image. CI does not run this screenshot command because
the GitHub runner does not install the full Skia/Vulkan link toolchain.

## M0 result

### Result

- Artifact: `docs/images/moslide-m0.png`
- Format: PNG, 2160×1440, sRGB, RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- OCR sanity check sees the document title bar, both slide list entries,
  `MoOffice M0`, and the `1/2` status line.

### Commands

The exact requested command on this machine is:

```sh
moui agent screenshot --project . --out docs/images/moslide-m0.png --json
```

With `MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` (the fast-check workaround) it aborts
with `could not create the skia renderer`, because that hatch intentionally links
the SKIA-unavailable stub. Without the hatch, the real offscreen Skia link on
this machine initially failed at `/usr/bin/ld: cannot find -lvulkan`: only
`libvulkan.so.1` was installed, while the Skia link line requests the
development name `-lvulkan`. Raw logs are in
`docs/evidence/moslide-m0-screenshot.txt`,
`docs/evidence/moslide-m0-screenshot-xvfb.txt`, and
`docs/evidence/moslide-m0-screenshot-skia-blocker.txt`; the successful JSON
response is in `docs/evidence/moslide-m0-screenshot-skia.txt`.

The successful capture used the existing cached Skia release and stub plus a
local development symlink to the installed Vulkan runtime. The cache paths are
absolute because MoUI runs the Skia prebuild from the dependency directory, so
relative paths can resolve against the wrong working directory:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --out "$ROOT/docs/images/moslide-m0.png" --json
```

The command returned:

```json
{
  "schemaVersion": 1,
  "ok": true,
  "tool": "agent.screenshot",
  "toolVersion": "0.10.7",
  "artifact": {
    "path": "docs/images/moslide-m0.png",
    "width": 2160,
    "height": 1440,
    "renderer": "skia",
    "scheme": "light"
  },
  "diagnostics": []
}
```

`xvfb-run` was also attempted; it did not fix the missing Skia/Vulkan link
component. With the local Vulkan symlink and cached paths, the offscreen path
does not require a display. The committed PNG was regenerated from the final
renderer source (11 tests passing) and has SHA-256
`e8ba87b40dc036776418abf36edecac4aca59f040dc9eed00fed2a5cf0a28b25`.
