include Makefile

CUE_INPUTS := tests/start_category_cue/run.fsc tests/integration/xlib.fsc tests/integration/process.fsc start-category-cue.mk
CUE_OBSERVER_INPUTS := tests/start_category_cue/observer.fsc tests/integration/xlib.fsc tests/integration/process.fsc start-category-cue.mk

build/start-category-cue: $(CUE_INPUTS) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_category_cue/run.fsc
	$(COMPILE) -I tests tests/start_category_cue/run.fsc -o $@

build/start-category-cue-observer: $(CUE_OBSERVER_INPUTS) $(LIB_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_category_cue/observer.fsc
	$(COMPILE) -I tests tests/start_category_cue/observer.fsc -o $@

build/start-category-cue-app: tests/start_category_cue/app.fsc start-category-cue.mk | build
	$(COMPILE) --check tests/start_category_cue/app.fsc
	$(COMPILE) tests/start_category_cue/app.fsc -o $@

.PHONY: start-category-cue-check start-category-cue start-category-cue-plain \
	start-category-cue-narrow start-category-cue-scaled

start-category-cue-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/start_category_cue/run.fsc
	$(COMPILE) -I tests --check tests/start_category_cue/observer.fsc
	$(COMPILE) --check tests/start_category_cue/app.fsc

CUE_RUNTIME := build/start-category-cue build/start-category-cue-observer build/start-category-cue-app \
	build/lopix-session build/lopix-shell build/lopix-wm build/lopix-settings

start-category-cue: start-category-cue-plain start-category-cue-narrow start-category-cue-scaled

start-category-cue-plain: $(CUE_RUNTIME)
	mkdir -p "$(GALLERY)/plain"
	$(PRIVATE) timeout 150 dbus-run-session -- /build/start-category-cue plain

start-category-cue-narrow: $(CUE_RUNTIME)
	mkdir -p "$(GALLERY)/narrow"
	$(PRIVATE) timeout 120 dbus-run-session -- /build/start-category-cue narrow

start-category-cue-scaled: $(CUE_RUNTIME)
	mkdir -p "$(GALLERY)/scaled"
	$(PRIVATE) timeout 120 dbus-run-session -- /build/start-category-cue scaled

start-category-cue-plain: GALLERY ?= $(CURDIR)/build/start-category-cue-gallery
start-category-cue-narrow: GALLERY ?= $(CURDIR)/build/start-category-cue-gallery
start-category-cue-scaled: GALLERY ?= $(CURDIR)/build/start-category-cue-gallery
start-category-cue-plain: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/plain" /gallery
start-category-cue-narrow: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/narrow" /gallery
start-category-cue-scaled: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/scaled" /gallery
