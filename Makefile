.PHONY: all build verify checksum icon clean

all: build

build:
	./scripts/build.sh

verify:
	./scripts/verify.sh

checksum:
	cd app/bin && sha256sum shenzhuo > ../../SHA256SUMS

icon:
	node scripts/process_logo.js

clean:
	rm -f dist/*.fpk dist/*.fpk.sha256
