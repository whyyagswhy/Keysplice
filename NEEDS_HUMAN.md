# Physical checks still open

Keysplice runs without an account or a system permission prompt. The following checks still need a person or another Mac.

* Move a playing window between Retina and non-Retina displays. Only one display was attached.
* Sleep and wake the Mac during a take. The tests sent the app sleep and wake notifications.
* Listen with VoiceOver and try system-wide Reduce Motion. The tests checked the accessibility tree, actions, keyboard paths and an app-local motion override.
* Drag a clip from Finder, scrub with a trackpad and try a protected folder. The tests used another process, a private file pasteboard and an unreadable fixture.
* Check an older Mac, a physical Intel Mac, another keyboard layout and first launch on a different machine. Release testing used macOS 27.3 on Apple silicon. The app targets macOS 14 and uses ad hoc signing.
