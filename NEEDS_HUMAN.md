# What still needs a hands-on check

Keysplice doesn't ask for an account or screen recording permission. I tested version 1.0.0 on an Apple silicon Mac running macOS 27.3. These checks still need a person or different hardware.

* Move the window between a Retina display and a non-Retina display during playback. I had one display.
* Put the Mac to sleep halfway through a take, then wake it up. The tests simulated the notifications.
* Listen to the controls with VoiceOver and turn on Reduce Motion in System Settings. The tests checked labels, actions and keyboard navigation, and simulated Reduce Motion inside the app.
* Drag a clip from Finder, scrub with a trackpad and open a file in a protected folder. The tests used a separate process, a private pasteboard and a deliberately unreadable file.
* Try a different keyboard layout and open the download on another Mac. The app targets macOS 14 and uses ad hoc signing. The Intel build ran under Rosetta, but I haven't tried a physical Intel Mac or an older Mac.
