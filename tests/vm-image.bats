#!/usr/bin/env bats
# Tests of the Alpine cloud image selection in scripts/test/run-vm-test.sh with a fake "curl".

setup() {
	ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
	unset OUT_DIR TARGETS_FILE GITHUB_ACTIONS
	bin="$BATS_TEST_TMPDIR/bin"
	mkdir -p "$bin"
	export LISTING="$BATS_TEST_TMPDIR/listing.html"
	# The fake curl prints a checksum for a .sha512 URL. For other URLs, it prints $LISTING.
	cat >"$bin/curl" <<'SH'
#!/bin/sh
for url; do :; done
case "$url" in
*.sha512) echo "0123456789abcdef0123456789abcdef  $(basename "${url%.sha512}")" ;;
*) cat "$LISTING" ;;
esac
SH
	chmod +x "$bin/curl"
	PATH="$bin:$PATH"
	# Names from the Alpine 3.23 and 3.24 directories: old formats, other image types, and new names.
	for name in \
		generic_alpine-3.24.1-x86_64-bios-cloudinit-r0.qcow2 \
		generic_alpine-3.24.9-aarch64-uefi-cloudinit-r0.qcow2 \
		nocloud_alpine-3.24.9-x86_64-cloudinit-r0.qcow2 \
		alpine-3.24.9-x86_64-bios-cloudinit-r0.qcow2 \
		alpine-3.24.2-x86_64-cloudinit-r2.qcow2 \
		alpine-3.24.4-x86_64-cloudinit-r0.qcow2 \
		alpine-3.24.4-x86_64-cloudinit-r2.qcow2 \
		alpine-3.24.4-x86_64-cloudinit-r2.qcow2.sha512 \
		alpine-3.24.4-x86_64-cloudinit-metal-r0.qcow2 \
		alpine-3.24.4-x86_64-tiny-r0.qcow2 \
		alpine-3.24.3-aarch64-cloudinit-r0.qcow2; do
		echo "<a href=\"$name\">$name</a>"
	done >"$LISTING"
}

image_key() {
	run "$ROOT/scripts/test/run-vm-test.sh" --image-key alpine "$@"
}

@test "virt uses the newest image with the new name" {
	image_key 3.24 virt x86_64
	[ "$status" -eq 0 ]
	[ "$output" = alpine-3.24.4-x86_64-cloudinit-r2.qcow2-0123456789abcdef ]
}

@test "lts uses the metal image" {
	image_key 3.24 lts x86_64
	[ "$status" -eq 0 ]
	[ "$output" = alpine-3.24.4-x86_64-cloudinit-metal-r0.qcow2-0123456789abcdef ]
}

@test "aarch64 uses the aarch64 image" {
	image_key 3.24 virt aarch64
	[ "$status" -eq 0 ]
	[ "$output" = alpine-3.24.3-aarch64-cloudinit-r0.qcow2-0123456789abcdef ]
}

@test "a release with only old names stops" {
	image_key 3.23 virt x86_64
	[ "$status" -eq 1 ]
	[[ "$output" == *"Cannot find an Alpine 3.23 x86_64 cloud image"* ]]
}
