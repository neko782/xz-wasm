SHELL := /bin/bash

.PHONY: submodule build docker-build clean

submodule:
	git submodule update --init --checkout

build: submodule
	./scripts/build-wasi.sh

docker-build: submodule
	./scripts/build-docker.sh

clean:
	rm -rf build dist
