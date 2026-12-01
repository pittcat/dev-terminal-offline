.PHONY: download plugins parsers runtime config build test-runtime test-shell test-nvim test-installer package verify-package prepare-ubuntu test-ubuntu prepare-qemu test-qemu test-release clean

download:
	./scripts/download.sh

plugins:
	./scripts/download-plugins.sh zsh
	./scripts/download-plugins.sh fzf
	./scripts/download-plugins.sh nvim

parsers:
	./scripts/download-parsers.sh
	./scripts/build-parsers.sh

runtime:
	./scripts/prepare-runtime.sh

config: parsers
	./scripts/build-config.sh

build: download plugins runtime config

test-runtime: runtime
	./tests/test_runtime.sh

test-shell: runtime config
	./tests/test_zsh.sh

test-nvim: runtime config
	./tests/test_nvim.sh

test-installer: runtime config
	./tests/test_installer.sh

package: build
	./scripts/build-package.sh
	./scripts/verify-package.sh

verify-package:
	./scripts/verify-package.sh

prepare-ubuntu:
	./tests/prepare_ubuntu.sh

test-ubuntu: package
	./tests/test_ubuntu.sh 22.04
	./tests/test_ubuntu.sh 24.04

prepare-qemu:
	./tests/prepare_qemu.sh

test-qemu: package
	./tests/test_qemu.sh 22.04
	./tests/test_qemu.sh 24.04

test-release: test-runtime test-shell test-nvim test-installer test-ubuntu test-qemu

clean:
	rm -rf build/
