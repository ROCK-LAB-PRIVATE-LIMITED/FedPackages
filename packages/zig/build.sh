TERMUX_PKG_HOMEPAGE=https://ziglang.org
TERMUX_PKG_DESCRIPTION="General-purpose programming language and toolchain"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="zig/LICENSE"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.17.1"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL=https://ziglang.org/download/${TERMUX_PKG_VERSION}/zig-bootstrap-${TERMUX_PKG_VERSION}.tar.xz
TERMUX_PKG_SHA256=58c099060ad9237496c7e7f57235d9eb9e5a3713e7df5f90d8ccc06391a359dd
TERMUX_PKG_DEPENDS="clang, resolv-conf"
TERMUX_PKG_ANTI_BUILD_DEPENDS="clang, resolv-conf"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

# termux-elf-cleaner causes zig Segmentation Fault
TERMUX_PKG_NO_ELF_CLEANER=true

termux_step_post_get_source() {
	local p
	for p in "${TERMUX_PKG_BUILDER_DIR}/${TERMUX_PKG_VERSION}"/*.diff; do
		echo "Applying patch: $(basename "${p}")"
		sed "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" "${p}" | \
			patch --silent -p1
	done
}

termux_step_pre_configure() {
	termux_setup_cmake
	termux_setup_ninja
	termux_setup_zig
	ZIG_TARGET_NAME="${TERMUX_ARCH}-linux-android.${TERMUX_PKG_API_LEVEL}"
	local sysroot="$TERMUX_STANDALONE_TOOLCHAIN/sysroot"
	local triple="$TERMUX_HOST_PLATFORM"
	local crt_dir="$sysroot/usr/lib/$triple/$TERMUX_PKG_API_LEVEL"
	[[ -f "$crt_dir/crtbegin_dynamic.o" ]] || termux_error_exit "Missing Android CRT in $crt_dir"
	export FEDERAIDE_ZIG_CRT="$crt_dir"
	export FEDERAIDE_ZIG_LIBC="$TERMUX_PKG_TMPDIR/android-libc.txt"
	cat > "$FEDERAIDE_ZIG_LIBC" <<-EOF
	include_dir=$sysroot/usr/include
	sys_include_dir=$sysroot/usr/include/$triple
	gcc_dir=$crt_dir
	crt_dir=$crt_dir
	msvc_lib_dir=
	kernel32_lib_dir=
	darwin_sdk_dir=
	EOF

	export TERMUX_PKG_MAKE_PROCESSES

	# zig 0.11.0+ uses 3 stages bootstrapping build system
	# for which NDK can't be used anymore
	unset AS CC CFLAGS CPP CPPFLAGS CXX CXXFLAGS LD LDFLAGS \
		PKGCONFIG PKG_CONFIG PKG_CONFIG_LIBDIR

	# todo: if zig ever builds on-device, implement whatever would work there as an else block
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		export PKG_CONFIG="/usr/bin/pkg-config"
	fi
}

termux_step_make() {
	# build.patch switch to ninja to make CI build <6 hours
	if [[ "${CI:-}" == true ]]; then
		export FEDERAIDE_ZIG_HOST_CACHE="$TERMUX_SCRIPTDIR/.zig-host-cache"
	fi
	if ! ./build "${ZIG_TARGET_NAME}" baseline; then
		local configure_log="out/build-llvm-${ZIG_TARGET_NAME}-baseline/CMakeFiles/CMakeConfigureLog.yaml"
		if [[ -f "$configure_log" ]]; then
			cp "$configure_log" "$TERMUX_SCRIPTDIR/zig-cmake-configure.log" || true
		fi
		return 1
	fi
}

termux_step_make_install() {
	rm -fr "${TERMUX_PREFIX}/lib/zig"
	mkdir -p "${TERMUX_PREFIX}/lib"
	cp -fr "out/zig-${ZIG_TARGET_NAME}-baseline" "${TERMUX_PREFIX}/lib/zig"
	ln -fsv "../lib/zig/zig" "${TERMUX_PREFIX}/bin/zig"
}

termux_step_post_massage() {
	local zig="$TERMUX_PKG_MASSAGEDIR/$TERMUX_PREFIX_CLASSICAL/lib/zig/zig"
	local elf
	elf=$("${READELF:-llvm-readelf}" -hl "$zig") || termux_error_exit "Failed to inspect the Zig compiler"
	if [[ "$elf" != *'DYN ('* || "$elf" != *'/system/bin/linker64]'* ]]; then
		termux_error_exit "The Zig compiler must be an Android PIE with linker64 as its interpreter"
	fi
}
