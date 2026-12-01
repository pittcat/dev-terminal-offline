.PHONY: download runtime test-runtime clean

download:
	./scripts/download.sh

runtime:
	./scripts/prepare-runtime.sh

test-runtime: runtime
	./tests/test_runtime.sh

clean:
	rm -rf build/
