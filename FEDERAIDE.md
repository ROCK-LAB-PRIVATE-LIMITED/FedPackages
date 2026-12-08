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

## Build and device checks

Build in the supported Termux Linux packaging environment. The configured app
prefix differs from the public Termux repositories, so use matching local
dependencies or let the builder compile them. The package build runs on the
build machine and produces `.deb` files.

```sh
./build-package.sh -a aarch64 -o ../Federaide-toolchain-build golang zig
./build-package.sh -a x86_64 -o ../Federaide-toolchain-build golang zig
```

After installing the matching packages in the app’s Termux environment, use
`FederaideMobile/scripts/check-termux-toolchains.sh` there to exercise Go’s
compiler, cgo and argument handling, and Zig’s compiler and run path. Check both
ABI builds before publishing packages. See the upstream [package build
documentation](https://github.com/termux/termux-packages/wiki/Building-packages)
for setting up the Linux builder.
