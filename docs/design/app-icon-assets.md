# Scentory app icon assets

The editable source for the approved Scentory mark is `assets/branding/scentory-logo-original.png` (1254 × 1254 PNG). It is the owner-approved generated concept, retained unchanged. No third-party fonts or imagery are used.

## Rebuild

On macOS with Swift and AppKit available, run:

```sh
swift tool/generate_app_icons.swift
```

The deterministic script extracts the colored mark from its low-chroma paper texture and draws it centered on square canvases, preserving its proportions. iOS and Android legacy images use an opaque ivory background and a 2.5% canvas inset. Android adaptive foreground and monochrome images preserve transparent space around the mark and use 17% canvas inset so the full-height symbol stays within common launcher mask-safe areas; Android provides the ivory background layer separately. The monochrome layer is a grayscale transparent mark suitable for launcher tinting. Output paths and pixel sizes follow the checked-in iOS asset catalog and Android resource names.

## Inspection

The generated iOS 20–83.5 pt images (including 20 pt/1× and 29 pt/1×) and Android 48 dp density image are the intended small-size checks. The mark is scaled to nearly the full iOS canvas height while retaining its original proportions. Adaptive foreground layers stay transparent outside the mark so the launcher applies its own mask to a full-bleed ivory background instead of showing a smaller opaque square. The 1024 px iOS marketing image retains its opaque background and source colors. Android API 33+ launchers use the monochrome layer when themed icons are enabled.

There is no web target or web favicon in this project, so no web icon was introduced.
