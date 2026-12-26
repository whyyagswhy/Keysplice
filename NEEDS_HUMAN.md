# Physical checks still open

The app needs no permission dialog, service, login or key. These checks require hardware or session changes I did not make on a shared Mac.

* Only one display was attached. Drag the playing window between a Retina and a non-Retina screen and check the video, click targets and frame pacing there.
* I posted sleep and wake notifications to this app only. Check a physical sleep and wake with a take in progress.
* I checked the accessibility tree, actions, keyboard paths and app-local Reduce Motion override. Listen with VoiceOver and repeat with the system Reduce Motion switch enabled. I left the actual accessibility settings unchanged.
* Drops used another process and a private file pasteboard. Check a physical Finder drag and trackpad scrub. The file-denial test used a new unreadable fixture. A macOS privacy prompt was neither required nor forced.
* Builds and runs here use Apple silicon, macOS 27.3 and ad hoc signing. The deployment target is macOS 14. An older Mac, a different keyboard layout and Gatekeeper behavior on another machine remain unverified.
