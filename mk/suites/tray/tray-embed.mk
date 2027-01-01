include Makefile

TRAY_EMBED_INPUTS = $(wildcard src/shell/tray_embed*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-embed.mk
$(call test-program,tray-embed-test,tray_embed/run,$(wildcard tests/tray_embed/*.fsc) $(TRAY_EMBED_INPUTS))

.PHONY: tray-embed tray-embed-check tray-embed-plain tray-embed-composite
tray-embed-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_embed.fsc
	$(COMPILE) -I tests --check tests/tray_embed/xlib.fsc
	$(COMPILE) -I tests --check tests/tray_embed/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_embed/run.fsc

tray-embed-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-embed" /gallery
tray-embed-plain: build/tray-embed-test
	mkdir -p build/tray-embed
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-embed-test plain

tray-embed-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-embed" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-embed-composite: build/tray-embed-test
	mkdir -p build/tray-embed
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-embed-test composite

tray-embed: tray-embed-check tray-embed-plain tray-embed-composite
