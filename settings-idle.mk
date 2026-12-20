include settings-candidate.mk

.PHONY: settings-idle idle-plain idle-access
.NOTPARALLEL: settings-idle
settings-idle: idle-plain idle-access

build/idle-observer: tests/settings_idle/run.fsc tests/settings_timing/resources.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/capacity/*.fsc tests/workflows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-idle.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

idle-plain idle-access: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
idle-access: PRIVATE_EXTRA += --setenv IDLE_ACCESS 1 --ro-bind "$(abspath $(COMPOSITE))" /composite
idle-plain idle-access: build/idle-observer build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/idle-observer
