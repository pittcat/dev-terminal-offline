.PHONY: download plugins parsers runtime config build test-runtime test-shell test-nvim test-installer package verify-package clean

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

clean:
	rm -rf build/
