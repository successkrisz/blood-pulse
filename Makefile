BLOOD := $(if $(wildcard .tools/.blood/bin/blood),$(CURDIR)/.tools/.blood/bin/blood,blood)
APP := build/Pulse.app/Contents
SWIFT := -module-cache-path build/modules
.PHONY: all test app
all: app

build/pulse: main.blood package.blood host.c
	mkdir -p build
	$(BLOOD) build -o $@

build/Pulse.icns: mac/icon.swift
	mkdir -p build/Pulse.iconset
	swift $(SWIFT) mac/icon.swift
	iconutil -c icns build/Pulse.iconset

app: build/pulse build/Pulse.icns mac/Pulse.swift mac/Info.plist
	mkdir -p $(APP)/MacOS $(APP)/Resources
	cp build/pulse $(APP)/MacOS/pulse-cli
	cp build/Pulse.icns $(APP)/Resources/
	cp mac/Info.plist $(APP)/
	swiftc $(SWIFT) -parse-as-library -O mac/Pulse.swift -o $(APP)/MacOS/Pulse
	codesign --force --sign - $(APP)/MacOS/pulse-cli
	codesign --force --sign - build/Pulse.app
	codesign --verify --deep --strict build/Pulse.app

test: build/pulse
	$(BLOOD) check
	$(BLOOD) lint
	$(BLOOD) test
	sh tests.sh
