include Makefile

QA09_INPUTS = tests/qa09/run.fsc tests/qa09/reader.fsc qa09.mk \
	src/shell/layout_recovery.fsc src/shared/panel_activation.fsc \
	src/shared/widget_layout.fsc src/shared/widgets.fsc src/shared/layout.fsc \
	src/settings/presets.fsc src/settings/profile_ctl.fsc src/shared/profile_bundle.fsc \
	src/shared/snap_zones.fsc src/shell/clipboard_history.fsc \
	src/shared/extended_shortcuts.fsc src/shared/shortcuts.fsc \
	src/settings/decoration_ctl.fsc src/shared/decoration_prefs.fsc \
	src/shared/a11y_notify.fsc $(SHARED_INPUTS)

.PHONY: qa09-check qa09-test
qa09-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/qa09/reader.fsc
	$(COMPILE) --check tests/qa09/run.fsc

build/qa09-reader: tests/qa09/reader.fsc $(QA09_INPUTS) | build
	$(COMPILE) $< -o $@

build/qa09-run: tests/qa09/run.fsc $(QA09_INPUTS) | build
	$(COMPILE) $< -o $@

qa09-test: qa09-check build/qa09-reader build/qa09-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/qa09-run
