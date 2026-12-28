# Orca Unlocker Next

A native Steam DLC unlocker for macOS 13 and later, maintained by [XaviFortes](https://github.com/XaviFortes).

This project continues [Orca Unlocker](https://github.com/MiningOrca/orcaunlocker), originally developed by **MiningOrca**. It preserves the original Git history. Please report issues with Next [here](https://github.com/XaviFortes/orca-unlocker-next/issues).

## Steam library discovery

You can leave external drives disconnected. The launcher scans available Steam libraries and skips unavailable ones with a warning. If none of the configured libraries can be read, it reports the error. Reconnect a drive and reopen the launcher to include its games again.

Next keeps the original settings and game configuration paths, including `.orcaunlocker`. Both versions can access the same files.

## Getting started

See [Releases](https://github.com/XaviFortes/orca-unlocker-next/releases) for published builds and the [usage guide](docs/usage.md) for the interface, file checks and diagnostics. Screenshots in the guide show the original launcher.

The SwiftUI app targets Apple Silicon and Intel Macs. Intel hardware has not been verified. The launcher checks for local DLC files but does not download them.

## Development

The project uses Swift 6, Rust with Cargo, and the macOS SDK. Run `bash scripts/test.sh` to build the helper, app and CLI and run the test suites. To check library discovery alone, run the following from the repository root.

```sh
cargo test --locked --manifest-path helper/Cargo.toml discovery_tests
```

The app bundle is named `Orca Unlocker Next.app` and the CLI is `orca-unlocker-next`. Packaging requires separate Mineshaft runtime artifacts. Source builds and tests do not include those binaries.

## Credits and license

Required Notice: Copyright © 2026 MiningOrca

The launcher source retains the [PolyForm Noncommercial License 1.0.0](LICENSE.md). The proprietary [Mineshaft runtime components](docs/legal/MINESHAFT-NOTICE.txt) are separate and remain the property of MiningOrca. This repository does not grant permission to redistribute them.

Orca Unlocker Next is independent of Valve and game publishers. Steam is a trademark of Valve Corporation.
