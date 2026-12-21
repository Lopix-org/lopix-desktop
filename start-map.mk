include Makefile

HOST_INPUTS := tests/start_map/host.fsc src/shell/start_view.fsc $(wildcard src/shell/catalog.fsc src/shell/art.fsc src/shell/pins.fsc) $(SHARED_INPUTS) start-map.mk
build/start-map-host: $(HOST_INPUTS) | build
	$(COMPILE) -I tests tests/start_map/host.fsc -o $@
build/start-map-observer: tests/start_map/observer.fsc $(LIB_INPUTS) start-map.mk | build
	$(COMPILE) -I tests tests/start_map/observer.fsc -o $@
build/start-map: tests/start_map/run.fsc tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-map.mk | build
	$(COMPILE) -I tests tests/start_map/run.fsc -o $@

.PHONY: start-map-check start-map start-map-plain start-map-composite
start-map-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/start_map/host.fsc
	$(COMPILE) -I tests --check tests/start_map/observer.fsc
	$(COMPILE) -I tests --check tests/start_map/run.fsc

start-map: start-map-plain start-map-composite
start-map-plain: build/start-map build/start-map-host build/start-map-observer
	mkdir -p "$(GALLERY)/plain"
	$(PRIVATE) timeout 180 dbus-run-session -- /build/start-map plain
start-map-composite: build/start-map build/start-map-host build/start-map-observer
	mkdir -p "$(GALLERY)/composite"
	$(PRIVATE) timeout 180 dbus-run-session -- /build/start-map composite
start-map-plain: GALLERY ?= $(CURDIR)/build/start-map-gallery
start-map-composite: GALLERY ?= $(CURDIR)/build/start-map-gallery
start-map-plain: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/plain" /gallery
start-map-composite: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/composite" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
