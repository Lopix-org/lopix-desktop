include mk/suites/integration/ux-review.mk

# The Taskbar page of Settings beside the taskbar it changes, in the real desktop.
.PHONY: settings-taskbar
$(UX_BIN)/settings-taskbar-test: tests/settings_taskbar/run.fsc $(wildcard tests/displays/*.fsc) tests/settings_collection_parity/ui.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc) tests/shortcuts/product.fsc $(SHARED_INPUTS) mk/suites/settings/settings-taskbar.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

settings-taskbar: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --bind "$(CURDIR)/build/$@" /gallery
settings-taskbar: $(UX_DESKTOP) $(UX_BIN)/settings-taskbar-test
	mkdir -p build/$@
	rm -f build/$@/failed.png build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,settings-taskbar-test)
