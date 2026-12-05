BUNDLE := build/KuroCat Todo.app
BUNDLE_TARGET := build/KuroCat\ Todo.app
BIN := $(BUNDLE)/Contents/MacOS/kurocat-todo
SOURCE := $(wildcard Sources/*.swift)

.PHONY: build run clean app
build: app
app: $(BUNDLE_TARGET)/Contents/MacOS/kurocat-todo $(BUNDLE_TARGET)/Contents/Info.plist

$(BUNDLE_TARGET)/Contents/MacOS/kurocat-todo: $(SOURCE)
	@mkdir -p '$(BUNDLE)/Contents/MacOS'
	MACOSX_DEPLOYMENT_TARGET=13.0 swiftc -parse-as-library -O -framework AppKit -framework SwiftUI -framework UserNotifications $(SOURCE) -o '$(BIN)'

$(BUNDLE_TARGET)/Contents/Info.plist: scripts/Info.plist
	@mkdir -p '$(BUNDLE)/Contents'
	cp '$<' '$@'

run: app
	./scripts/start.command

clean:
	rm -rf build
