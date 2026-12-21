include Makefile

TRAY_SPACE_INPUTS = $(wildcard src/shell/tray_space*.fsc) src/shell/panel.fsc \
	src/shell/widget_slots.fsc $(wildcard src/shell/tray_view*.fsc) \
	$(wildcard src/shell/tray_item*.fsc) $(SHARED_INPUTS) tray-space.mk
TRAY_SPACE_TEST_INPUTS = tests/tray_space/run.fsc $(wildcard tests/tray_space/*.fsc) $(TRAY_SPACE_INPUTS)

.PHONY: tray-space tray-space-check
tray-space-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_space.fsc
	$(COMPILE) --check src/shell/panel.fsc
	$(COMPILE) --check src/shell/widget_slots.fsc
	$(COMPILE) -I tests --check tests/tray_space/run.fsc

build/tray-space-test: $(TRAY_SPACE_TEST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

tray-space: tray-space-check build/tray-space-test
	$(PRIVATE) timeout 60 /build/tray-space-test
