include Makefile

WCE_INPUTS = src/wm/frame.fsc tests/wm_caption_edges/run.fsc mk/suites/wm/wm-caption-edges.mk $(SHARED_INPUTS)

.PHONY: wm-caption-edges-check wm-caption-edges-plain wm-caption-edges-composite wm-caption-edges-test
wm-caption-edges-check: $(LIB_INPUTS)
	$(COMPILE) --check src/wm/frame.fsc
	$(COMPILE) -I tests --check tests/wm_caption_edges/run.fsc

$(call test-program,wm-caption-edges-test,wm_caption_edges/run,$(WCE_INPUTS))

wm-caption-edges-plain: wm-caption-edges-check build/lopix-wm build/wm-caption-edges-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-caption-edges-test

wm-caption-edges-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-caption-edges-composite: wm-caption-edges-check build/lopix-wm build/wm-caption-edges-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-caption-edges-test composite

wm-caption-edges-test: wm-caption-edges-plain wm-caption-edges-composite
