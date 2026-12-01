.PHONY: download plugins runtime config build test-runtime test-shell clean

download:
	./scripts/download.sh

plugins:
	./scripts/download-plugins.sh zsh
	./scripts/download-plugins.sh fzf

runtime:
	./scripts/prepare-runtime.sh

config:
	./scripts/build-config.sh

build: download plugins runtime config

test-runtime: runtime
	./tests/test_runtime.sh

test-shell: runtime config
	./tests/test_zsh.sh

clean:
	rm -rf build/
