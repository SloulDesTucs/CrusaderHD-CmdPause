# Code signing policy

Current releases are unsigned. The project is preparing for a future
[SignPath Foundation application](https://signpath.org/terms).

GitHub Actions builds both executables from the tagged source on a Windows runner
and validates the packaged launcher. The release job publishes the ZIP produced
by that run. It contains the original project source and binaries, the plain-text
guide, and the MIT license. The separate game installation supplies all game files.

The launcher stores settings and hotkey profiles locally. It only opens the
community website in your browser when you click its link.

Before enabling signing, the repository owner will confirm the author, reviewer,
and signing approver assignments, enforce MFA for the people in those roles, and
configure manual approval and SignPath's required executable metadata. The
signing input will come from the GitHub Actions build artifact. The home and
release pages will carry the Foundation attribution after enrollment.
