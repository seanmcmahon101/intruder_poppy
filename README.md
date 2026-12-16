# Poppy

Poppy is a little calico cat for the macOS menu bar. She walks along the bottom of your primary display, hops over imaginary obstacles, scratches at the edges and trades playful taps with a tiny mouse. When she gets tired, she curls up for a nap.

![Poppy walking, scratching, chasing a mouse and napping](Docs/Poppy.gif)

## Bring Poppy home

1. Download [Poppy.zip](https://github.com/seanmcmahon101/intruder_poppy/releases/latest/download/Poppy.zip) and unzip it.
2. Move **Poppy.app** to Applications and open it. Poppy supports macOS 13 Ventura or later on Apple silicon and Intel.
3. Click the cat in the menu bar to switch Poppy on or off. The switch remembers its setting. **Quit Poppy** closes the app for this session.

Poppy registers to open at login on its first launch. You can manage this in **System Settings → General → Login Items**. If you move the app later, check the login item still points to the installed copy.

The app is locally signed and has no Apple notarisation. macOS may warn you on first launch. If you trust the download, use **System Settings → Privacy & Security → Open Anyway** after trying to open it.

## How it works

Poppy uses Swift, AppKit, Core Graphics and Core Animation. Her coat, eyes, paws and moving tail are drawn in code. The transparent window ignores clicks and follows the usable bottom edge above the Dock. Switching Poppy off stops the animation timer. She also pauses when the display sleeps.

There are no external dependencies, trackers or network calls. The original cat photos stay private.

## Build and test

Run the following on a Mac with Xcode and its command-line tools.

```sh
./build.sh test
./build.sh
dist/Poppy.app/Contents/MacOS/Poppy --smoke-test
```

The first command checks motion on five desktop sizes and rasterises every action in both directions. The smoke test needs a logged-in graphical session. It exercises the live menu, switch, animation layers and pause/resume logic without registering a login item.

The universal app and release archive are in `dist/`. Run `./build.sh preview` to regenerate the short animation in `.build/Poppy.gif`.
