# How I chose Keysplice

The part I wanted to try was playing the last movement in a recording first. In the File Copy demo that became a checkmark appearing before the progress bar had moved. I could play the other parts when they felt right, then hand someone the movie and a list of exact frame numbers.

For that combination of steps, my December 26, 2026 search came back with **no equivalent found**. Plenty of tools can retime an object or trigger a clip from a keyboard. What I couldn't find was one that assigned keys to separate movements it found inside a single screen recording, played them in place and gave me the timing of the take.

## Where I looked

I started with [42 ideas](Research/Ideas.md) and picked six. I ran ten searches for each, varying the product names, the job someone might describe and the techniques a developer might use. I included public listings on the Mac App Store, GitHub, Product Hunt, Hacker News, Reddit and Setapp. I followed promising leads into manuals, source repositories and research papers.

The [search log](Research/Searches.md) covers all 172 web searches and 11 Product Hunt topic lookups, including the searches that turned up little. I used the archived two-pass method from `scour-the-web` to find candidates and then read the sources. The local copy of that skill and a dedicated Reddit scraper weren't available.

Some pages showed up only as snippets. Product Hunt limits its search coverage, and a site search can easily miss a Reddit post or an app listing. I didn't buy access or create accounts. An unlisted prototype, a custom editing setup or a newer release could change the result.

## The first six ideas

### A · Motion pickup

Draw a line across a moving edge and recover the animation curve. [Motion Eyedropper](https://motion.dev/eyedropper) already follows objects in a recording and fits easing curves or springs. [ProtoPie Kinetics](https://kinetics.protopie.io/) extracts Bézier values. Drawing the line differently or exporting another language wouldn't change what someone came for.

### B · Material bench

[Periodic Table of NSVisualEffectView](https://mjtsai.com/blog/2022/05/04/periodic-table-of-nsvisualeffectview/) compares appearances. [MaterialView](https://github.com/OskarGroth/MaterialView) gives you live blur, color and saturation controls, and [Liquid Glass Sandbox](https://apps.apple.com/ca/app/liquid-glass-sandbox/id6755322252) lets you try glass controls.

I wanted to slide a calibrated chart under a real AppKit material and measure how much detail I could still see through it. That seemed different enough to build.

### C · Scroll fossil

[PageRibbon](https://apps.apple.com/us/app/pageribbon-screenshot-stitch/id6840198064) stitches a scrolling movie into one image. I thought clicking a sentence to jump back to that point in the recording might be new. [Byron Wall's Context Recorder](https://byroni.us/blog/turning-a-screen-recording-into-a-canvas) already did that too.

### D · Seam ripper

[ReverseORC](https://vvise.iat.sfu.ca/pubs/jiang2021reverseorc) watches a UI at several sizes to infer how it resizes. I'd proposed doing it from just two screenshots, which would give the app less evidence for the same guess.

### E · Vision proof

I wanted to see which words a screenshot would lose when reduced to fit a model's image budget. [GhostSnap](https://ghostsnap.app/) combines and compresses captures, [VisionSqueezer](https://visionsqueezer.com/guides/token-budget) targets an image budget and [vision-lens](https://pypi.org/project/vision-lens/) enlarges crops. Then I found [SlimSnap's comparison](https://slimsnap.ai/tools/see-what-ai-sees). It runs OCR before and after shrinking and reports which words survive.

I also tried two variations, G and Z. [ScreenSnap Pro](https://www.screensnap.pro/documentation/crop-and-cut) already closes gaps and [StoreScreenshot](https://storescreenshot.app/features/callouts) pulls details out of the picture. I dropped the whole group.

### F · Peripheral Dock

[AppIconPreview](https://github.com/sarensw/AppIconPreview) puts icons in context. [Search-and-select tests](https://uxbri.org/uxdb/methods/search-and-select-icon-recognition-test-9762a4ad/) time how quickly someone can pick one icon out of a crowd. A brief flash in a mock Dock combined the two, but I didn't trust the result for a designer who already knew which icon to look for.

## Getting closer to a playable movie

H and J both started with measuring the delay between two changes. [Is It Snappy?](https://apps.apple.com/us/app/is-it-snappy/id1219667593) and [inputLagTimer](https://github.com/stenyak/inputLagTimer) already tackle that. [ROIVert](https://roivert.net/) even lets you draw regions to get signals over time. Putting those signals on separate tracks would give me another graph.

For I, [Just Look!](https://www.reddit.com/r/macapps/comments/1wy714r/comparing_two_photos_is_easy_what_about_six_just/) already synchronized zoom across photos. Following a control when it moved to a different spot might help, but the comparison would break whenever tracking failed.

K was the first idea that let me change the timing of just one region. Both [Timeline Editing of Objects in Video](https://orca.cardiff.ac.uk/id/eprint/47331/) and [Layered Neural Rendering for Retiming People in Video](https://arxiv.org/abs/2009.07833) show independent retiming. An editor can also duplicate a track, mask a region and shift it in time.

For L, I looked at how much of an interface other tools could recover. [Lazy UIs](https://lazyuis.com/docs/video-to-ui) reconstructs screens and transitions. [Capture Motion](https://capturemotion.dev/blog/capture-motion-for-designers) brings web animation data into design tools, while [MoveMatic](https://apps.apple.com/us/app/movematic-flexible-motion/id6771238493?mt=12) animates elements and edits clips. [CoCapture](https://chensivan.github.io/papers/CHI2021_CoCapture.pdf) builds demos from captured DOM changes. [vidin](https://github.com/teunlao/vidin) tells an agent which parts of the picture changed.

That led to M. If the app could find the moving parts, I could put each one on a key and try a different order while watching the original pixels move in place.

[CHOPPL](https://docs.choppl.com/) assigns clips and slices to pads. [VDMX](https://vdmx.squarespace.com/tutorials/triggering-multiple-clips-at-the-same-time) starts prepared layers together. [DemoWiz](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/11/re-performing-software-demonstrations-for-a-live-presentation.pdf) helps a presenter follow the sequence of events in a demo, and [Dragimation](https://hci.rwth-aachen.de/publications/karrer2012b.pdf) changes keyframe timing. I still wanted to see whether I could get playable parts directly from one ordinary movie. I built a second prototype.

## Two working prototypes

[Prototype code](Research/Trials/) · [Test movie](Research/Trials/Shapes.mp4) · [Recorded output](Research/Trials/Result.txt)

In Material bench (B), I put bars of different widths behind an AppKit sidebar. I dragged the chart 58 points and sampled two pixel rows. Compare the [first chart](Research/Trials/Chart.png) with the [shifted chart](Research/Trials/Shifted.png). You can see the bars lose some contrast, but the lines are still quite distinct. Before trusting a number from this test, I'd need to calibrate how the window compositor handles that material. Once I'd picked a sidebar, I had little reason to come back.

The keyboard prototype (M) used a 90-frame H.264 movie with three movements and no layer information. At first, a single changed pixel counted as motion. Compression noise started everything on frame one. Looking for groups of changes put the starts at frames 12, 38 and 63.

The app assigned A, S and D in that order. I sent the keys through NSApplication in a different order, D, A, S. Compare [the starting state](Research/Trials/Unplayed.png) with [the first change](Research/Trials/Right.png). The control on the right moves by itself. In the original it moved last. The [second key](Research/Trials/Left.png) and the [final state](Research/Trials/All.png) show the other two starting independently. The bundled movie took 0.138 seconds to load and separate in that run. The log also records a slower attempt to open a file.

I picked Keysplice because I wanted to play another take before I even checked the numbers. A developer could try starting two parts together, staggering them or reversing them without rebuilding the app. The resulting movie and timing sheet could go straight into a request to a developer or a coding assistant.

I'd use it for separate movements against a steady background. A camera pan, a full-screen transition or one object covering another can defeat it.
