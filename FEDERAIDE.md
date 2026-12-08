# FEDERaiDE Android toolchains

This branch builds Go and Zig for the `in.rocklab.federaide` app prefix. It
uses the Termux recipes and the Android runtime already shipped by FEDERaiDE
Mobile. Start with the versions pinned in `packages/golang/build.sh` and
`packages/zig/build.sh`.

Go preserves the first real argument when Android has passed the linker’s
argument through to the runtime. It uses the executable path reported by the
app’s launch hook and retries child processes through the embedded Bash when
the direct launch fails in that environment. The package defaults to its local
toolchain so automatic downloads cannot silently replace these patches.

Zig builds against the Android NDK’s Bionic libc. Its package build checks for
a PIE executable with the Android interpreter. The executable-path patch
allows Zig to find its own compiler and libraries under the app prefix.

## Publish from GitHub Actions

Push this branch to the default branch of the public GitHub repository
`ROCK-LAB-PRIVATE-LIMITED/FedPackages`. Open **Actions → Build and
publish FEDERaiDE toolchains → Run workflow**. Select a toolchain and
architecture, or build both of each. For an ARM64 phone and a Go-only run,
choose `golang` and `aarch64`. GitHub publishes the successful builds with
checksums and carries forward packages from the previous release. Zig's first
run builds the host compiler and LLVM. Later jobs can reuse those host tools
from the GitHub Actions cache. This fork
keeps the upstream workflows for reference under
`.github/upstream-workflows/`.

## Install on Android

Use a FEDERaiDE Mobile APK that includes `fpkg`. In its embedded terminal, run:

```sh
fpkg install go
fpkg install zig
```

`fpkg` selects the Android architecture, verifies the package from the latest
release, and installs it through the app’s existing APT. APT may download
prebuilt dependencies from the configured package sources. `fpkg` holds the
installed package so a regular Termux upgrade leaves the FEDERaiDE build in
place. Run the same command after the next release to install its package.
