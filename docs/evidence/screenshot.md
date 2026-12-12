# MoSlide M0 screenshot evidence

## Result

- Artifact: `docs/images/moslide-m0.png`
- Format: PNG, 2160×1440, sRGB, RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- OCR sanity check sees the document title bar, both slide list entries,
  `MoOffice M0`, and the `1/2` status line.

## Commands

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
local development symlink to the installed Vulkan runtime:

```sh
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE=.mooncakes/wzzc-dev/moui_skia/.skia-cache/release/dev-6d73578a36/linux-Release-x64-static/package \
MOUI_SKIA_SKIA_LIB_DIR=.mooncakes/wzzc-dev/moui_skia/.skia-cache/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64 \
MOUI_SKIA_STUB_LIB=.mooncakes/wzzc-dev/moui_skia/.skia-cache/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project . --out docs/images/moslide-m0.png --json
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
does not require a display.
