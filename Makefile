BUNDLE := build/KuroCat Todo.app
BUNDLE_TARGET := build/KuroCat\ Todo.app
BIN := $(BUNDLE)/Contents/MacOS/kurocat-todo
SOURCE := $(wildcard Sources/*.swift)
BATCH_TEST := build/reminder-batch-tests

.PHONY: build run clean app test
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

test: $(BATCH_TEST)
	./$(BATCH_TEST)

$(BATCH_TEST): Sources/ReminderBatch.swift Sources/TodoStore.swift Tests/ReminderBatchTests.swift
	@mkdir -p build
	MACOSX_DEPLOYMENT_TARGET=13.0 swiftc -parse-as-library -framework AppKit -framework SwiftUI Sources/ReminderBatch.swift Sources/TodoStore.swift Tests/ReminderBatchTests.swift -o $@

clean:
	rm -rf build
