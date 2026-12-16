# Poppy

Poppy is a little calico cat for the macOS menu bar. She walks along the bottom of your primary display, hops over imaginary obstacles, scratches at the edges and trades playful taps with a tiny mouse. When she gets tired, she curls up for a nap.

![Poppy enjoying head scratches, following a cursor and wiggling before a pounce](Docs/Cursor.gif)

## Play with her

Wiggle the pointer quickly back and forth in front of Poppy. She’ll put her current activity on hold, perk up, wiggle her bum and pounce. If she’s in the air, she lands first.

- Slowly stroke the top of her head while she sits or naps. Watch for the heart.
- Move the pointer near her front paws and she’ll take a little swipe.
- Sweep the pointer along the bottom of the screen. When she’s in the mood, she’ll give chase. Look for the butt wiggle and try to dodge her jump.

Poppy takes breaks between ordinary chases, but a deliberate wiggle gets her attention during a break, too. When the cursor is high up, she runs underneath it and jumps as high as she can.

## Look up

Every so often, a robin appears after Poppy scratches at the edge of the screen. She climbs up after it, takes a swipe and slides back to the floor.

![Poppy scaling the screen edge to chase a robin](Docs/Bird.gif)

[Watch her longer routine, including the toy mouse](Docs/Poppy.gif)

## Bring Poppy home

1. Download [Poppy.zip](https://github.com/seanmcmahon101/intruder_poppy/releases/latest/download/Poppy.zip) and unzip it.
2. Move **Poppy.app** to Applications and open it. Poppy supports macOS 13 Ventura or later on Apple silicon and Intel.
3. Click the cat in the menu bar to switch Poppy on or off. The switch remembers its setting. **Quit Poppy** closes the app for this session.

Poppy registers to open at login on its first launch. You can manage this in **System Settings → General → Login Items**. If you move the app later, check the login item still points to the installed copy.

The app is locally signed and has no Apple notarisation. macOS may warn you on first launch. If you trust the download, use **System Settings → Privacy & Security → Open Anyway** after trying to open it.

## How it works

Poppy uses Swift, AppKit, Core Graphics and Core Animation. Her coat, eyes, paws and moving tail are drawn in code. The transparent window ignores clicks and follows the usable bottom edge above the Dock. Switching Poppy off stops the animation timer. She also pauses when the display sleeps.

While the animation runs, Poppy samples the current pointer position with AppKit. She never moves your pointer, captures clicks or saves a cursor history.

There are no external dependencies, trackers or network calls. The original cat photos stay private.

## Build and test

Run the following on a Mac with Xcode and its command-line tools.

```sh
./build.sh test
./build.sh
dist/Poppy.app/Contents/MacOS/Poppy --smoke-test
```

The first command checks motion on five desktop sizes and rasterises every action in both directions. The smoke test needs a logged-in graphical session. It exercises the live menu, switch, animation layers, simulated cursor activity and pause/resume logic without registering a login item.

The universal app and release archive are in `dist/`. Run `./build.sh preview` to regenerate the animations in `.build/Poppy.gif`, `.build/Cursor.gif` and `.build/Bird.gif`.
