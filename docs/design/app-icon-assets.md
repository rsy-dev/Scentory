# Scentory app icon assets

The editable source for the approved Scentory mark is `assets/branding/scentory-logo-original.png` (1254 × 1254 PNG). It is the owner-approved generated concept, retained unchanged. No third-party fonts or imagery are used.

## Rebuild

On macOS with Swift and AppKit available, run:

```sh
swift tool/generate_app_icons.swift
```

The deterministic script draws the source centered on square canvases with 6% outer padding for iOS and 20% for Android adaptive safe space. iOS images receive an opaque ivory background. Android legacy density icons receive the ivory background; adaptive foreground and monochrome images preserve transparency, with a separate ivory adaptive background color. The monochrome layer is a grayscale mark suitable for launcher tinting. Output paths and pixel sizes follow the checked-in iOS asset catalog and Android resource names.

## Inspection

The generated iOS 20–83.5 pt images (including 20 pt/1× and 29 pt/1×) and Android 48 dp density image are the intended small-size checks. The foreground uses extra inset to stay within Android's adaptive launcher safe zone. The 1024 px iOS marketing image retains its opaque background and source colors. Android API 33+ launchers use the monochrome layer when themed icons are enabled.

There is no web target or web favicon in this project, so no web icon was introduced.
