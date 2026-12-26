# Keysplice artwork

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Keysplice-Ivory.svg">
  <img width="348" src="./Keysplice-Ink.svg" alt="Keysplice">
</picture>

Use Ink on light backgrounds and Ivory on dark ones. The four strokes have the same tilt and spacing as the mark in the title bar. The letters are outlines, so you don't need to install a font.

| Asset | Files |
| --- | --- |
| Wordmark | [On light](Keysplice-Ink.svg) · [On dark](Keysplice-Ivory.svg) |
| Symbol | [Color](Mark.svg) · [Ink](Mark-Ink.svg) · [Ivory](Mark-Ivory.svg) |
| Mac icon | [1024 px PNG](../Icon/Keysplice.png) · [ICNS](../../Keysplice/Resources/Keysplice.icns) |
| Illustrations | [Day](Four-Keys-Light.webp) · [Night](Four-Keys-Dark.webp) |
| Product images | [Running app](../../Documentation/Screenshots/README.md) · [Link preview](Link-Preview.png) · [Installer](../../Documentation/Install.webp) |

![An orange fan, yellow spring, blue plates and green gear float above four cream keys.](Four-Keys-Light.webp)
![The four objects cast shadows on graphite keys.](Four-Keys-Dark.webp)

[Download the artwork kit](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Artwork.zip) for the vector originals, transparent PNGs, app icon, illustrations, screenshots and preview card.

## How the artwork was made

Run `swift Design/Brand/Wordmarks.swift` in the project folder to redraw the SVGs. If you also want transparent PNGs, set `KEYSPLICE_LOGO_PNG` to an existing folder first. The [app icon](../Icon/Draw.swift) has its own drawing script.

I used OpenAI's image generator for the two illustrations above. The [original prompts](Artwork.md) describe the lighting and the four objects. The screenshots and the 16-second video show the app running.

The movies inside Keysplice come from the [Kinetic renderer](../Kinetic/Sculptures.cpp) and the [File Copy animation](../Delivery/Delivery.swift).

[Back to Keysplice](../../README.md)
