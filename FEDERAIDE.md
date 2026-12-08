# Fedoraide Android toolchains

This branch builds Go and Zig for the `in.rocklab.federaide` app prefix. It
uses the Termux recipes and the Android runtime already shipped by Fedoraide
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
`ROCK-LAB-PRIVATE-LIMITED/federaide-toolchains`. Open **Actions → Build and
publish Fedoraide toolchains → Run workflow**. GitHub builds the ARM64 and
x86-64 packages and publishes a release with the four `.deb` files and their
checksums after all builds pass. The workflow creates each release from the
commit it built. This fork keeps the upstream workflows for reference under
`.github/upstream-workflows/`.

## Install on Android

Use a Fedoraide Mobile APK that includes `fpkg`. In its embedded terminal, run:

```sh
fpkg install go
fpkg install zig
```

`fpkg` selects the Android architecture, verifies the package from the latest
release, and installs it through the app’s existing APT. APT may download
prebuilt dependencies from the configured package sources. `fpkg` holds the
installed package so a regular Termux upgrade leaves the Fedoraide build in
place. Run the same command after the next release to install its package.
