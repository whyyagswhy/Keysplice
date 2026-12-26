# Keysplice artwork

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Keysplice-Ivory.svg">
  <img width="348" src="./Keysplice-Ink.svg" alt="Keysplice">
</picture>

The four strokes start a little earlier as you move to the right. Their angle and spacing follow the mark in the app’s title bar. The glyphs are original vector paths. They work without fonts.

| Asset | Files |
| --- | --- |
| Wordmark | [On light](Keysplice-Ink.svg) · [On dark](Keysplice-Ivory.svg) |
| Symbol | [Color](Mark.svg) · [Ink](Mark-Ink.svg) · [Ivory](Mark-Ivory.svg) |
| Mac icon | [1024 px PNG](../Icon/Keysplice.png) · [ICNS](../../Keysplice/Resources/Keysplice.icns) |
| Illustrations | [Day](Four-Keys-Light.webp) · [Night](Four-Keys-Dark.webp) |
| Product images | [Running app](../../Documentation/Screenshots/README.md) · [Link preview](Link-Preview.png) · [Installer](../../Documentation/Install.webp) |

![Four miniature objects from the Kinetic demo suspended above four cream keys](Four-Keys-Light.webp)
![The same set in graphite](Four-Keys-Dark.webp)

[Download the artwork kit](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Artwork.zip) for the vector originals, transparent PNGs, app icon, illustrations, screenshots and preview card.

## Production

Run `swift Design/Brand/Wordmarks.swift` from the project root to regenerate the SVGs. Set `KEYSPLICE_LOGO_PNG` to an existing folder for transparent PNG copies. The icon has its own [drawing code](../Icon/Draw.swift). The original [Kinetic geometry](../Kinetic/Sculptures.cpp) and the [File Copy demo](../Delivery/Delivery.swift) are generated separately. Both movies ship in the app.

The two studio illustrations were made with OpenAI’s built-in image generator. They depict the movements in Kinetic. The [generation prompts](Artwork.md) document the direction. The screenshots and silent walkthrough show the real application.

[Back to Keysplice](../../README.md)
