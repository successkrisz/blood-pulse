BLOOD := $(if $(wildcard .tools/.blood/bin/blood),$(CURDIR)/.tools/.blood/bin/blood,blood)
APP := build/Pulse.app/Contents
.PHONY: all test app
all: app

build/pulse: $(wildcard *.blood) package.lock host.c mac/system.m
	mkdir -p build
	$(BLOOD) build -o $@

app: build/pulse mac/Pulse.icns mac/Info.plist
	mkdir -p $(APP)/MacOS $(APP)/Resources
	cp build/pulse $(APP)/MacOS/Pulse
	cp mac/Pulse.icns $(APP)/Resources/
	cp mac/Info.plist $(APP)/
	codesign --force --sign - build/Pulse.app
	codesign --verify --deep --strict build/Pulse.app

test: build/pulse
	$(BLOOD) check
	$(BLOOD) lint pulse
	$(BLOOD) test
	sh tests.sh

.PHONY: test-status
test-status:
	mkdir -p build
	clang -fobjc-arc -framework AppKit mac/status_tests.m host.c -o build/status-tests
	build/status-tests
