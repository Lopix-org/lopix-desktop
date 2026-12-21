include Makefile

QA_INPUTS := tests/start_public_qa/run.fsc tests/integration/xlib.fsc tests/integration/process.fsc start-public-qa.mk
QA_OBSERVER_INPUTS := tests/start_public_qa/observer.fsc tests/integration/xlib.fsc tests/integration/process.fsc start-public-qa.mk

build/start-public-qa: $(QA_INPUTS) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_public_qa/run.fsc
	$(COMPILE) -I tests tests/start_public_qa/run.fsc -o $@

build/start-public-qa-observer: $(QA_OBSERVER_INPUTS) $(LIB_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_public_qa/observer.fsc
	$(COMPILE) -I tests tests/start_public_qa/observer.fsc -o $@

build/start-public-qa-app: tests/start_public_qa/app.fsc start-public-qa.mk | build
	$(COMPILE) --check tests/start_public_qa/app.fsc
	$(COMPILE) tests/start_public_qa/app.fsc -o $@

.PHONY: start-public-qa-check start-public-qa start-public-qa-plain start-public-qa-composite start-public-qa-narrow
start-public-qa-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/start_public_qa/run.fsc
	$(COMPILE) -I tests --check tests/start_public_qa/observer.fsc
	$(COMPILE) --check tests/start_public_qa/app.fsc

start-public-qa: start-public-qa-plain start-public-qa-composite start-public-qa-narrow

QA_RUNTIME := build/start-public-qa build/start-public-qa-observer build/start-public-qa-app \
	build/lopix-session build/lopix-shell build/lopix-wm build/lopix-settings

start-public-qa-plain: build/start-public-qa build/start-public-qa-observer build/start-public-qa-app \
	build/lopix-session build/lopix-shell build/lopix-wm build/lopix-settings
	mkdir -p "$(GALLERY)/plain"
	$(PRIVATE) timeout 240 dbus-run-session -- /build/start-public-qa plain

start-public-qa-composite: build/start-public-qa build/start-public-qa-observer build/start-public-qa-app \
	build/lopix-session build/lopix-shell build/lopix-wm build/lopix-settings
	mkdir -p "$(GALLERY)/composite"
	$(PRIVATE) timeout 240 dbus-run-session -- /build/start-public-qa composite

start-public-qa-narrow: build/start-public-qa build/start-public-qa-observer build/start-public-qa-app \
	build/lopix-session build/lopix-shell build/lopix-wm build/lopix-settings
	mkdir -p "$(GALLERY)/narrow"
	$(PRIVATE) timeout 180 dbus-run-session -- /build/start-public-qa narrow

start-public-qa-plain: GALLERY ?= $(CURDIR)/build/start-public-qa-gallery
start-public-qa-composite: GALLERY ?= $(CURDIR)/build/start-public-qa-gallery
start-public-qa-narrow: GALLERY ?= $(CURDIR)/build/start-public-qa-gallery
start-public-qa-plain: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/plain" /gallery
start-public-qa-composite: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/composite" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
start-public-qa-narrow: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/narrow" /gallery
