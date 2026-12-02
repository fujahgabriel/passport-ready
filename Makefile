# Simulator to build and test on. By default, the newest installed iPhone simulator is used.
# Override with: make test SIMULATOR="iPhone 16"
ifdef SIMULATOR
DESTINATION = platform=iOS Simulator,name=$(SIMULATOR)
else
SIM_ID := $(shell xcrun simctl list devices available -j 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; ids=[x["udid"] for r in sorted(d, key=lambda k: [int(p) if p.isdigit() else 0 for p in k.split("-")[-2:]], reverse=True) for x in d[r] if x["name"].startswith("iPhone")]; print(ids[0] if ids else "")')
DESTINATION = id=$(SIM_ID)
endif

.PHONY: help project open build test validate clean

help: ## Show available commands
	@grep -E '^[a-z]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-10s %s\n", $$1, $$2}'

project: ## Generate PassportPhoto.xcodeproj (needs `brew install xcodegen`)
	xcodegen generate

open: project ## Generate and open in Xcode
	open PassportPhoto.xcodeproj

build: project ## Build for the simulator
	xcodebuild -project PassportPhoto.xcodeproj -scheme PassportPhoto -destination '$(DESTINATION)' build

test: project ## Run unit tests (includes specs.json validation)
	xcodebuild -project PassportPhoto.xcodeproj -scheme PassportPhoto -destination '$(DESTINATION)' test

validate: ## Check specs.json is valid JSON
	python3 -m json.tool PassportPhoto/Resources/specs.json > /dev/null && echo "specs.json OK"

clean: ## Remove build output and the generated project
	rm -rf build DerivedData PassportPhoto.xcodeproj
