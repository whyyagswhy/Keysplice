# Decisions

* The project directory started empty and inherited a Git root outside the allowed folder. Use a separate local repository and no remote. Restrict writes, fixtures and captures to this root. Build on this Mac, as the task specifically requires macOS and the Hermes contribution instructions govern a different repository.
* No user input or approval is expected in the design process. Make each phase reviewable in Git and keep going. Never grant permissions, send input to another app or capture the desktop. Use scoped window capture or AppKit rendering. Use a per-process Xcode selection.
