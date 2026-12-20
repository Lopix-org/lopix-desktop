include settings-candidate.mk

INPUT := $(foreach case,save focus menu map cancel paste listpaste query text,$(addprefix input-$(case)-,graphite silver graphite-cm silver-cm))
.PHONY: settings-input $(INPUT)
settings-input: $(INPUT)

build/input-observer: tests/settings_input/observer.fsc $(wildcard tests/settings_input/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) settings-input.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(INPUT): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv $(word 2,$(subst -, ,$@)) 1
$(filter %-cm,$(INPUT)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter %silver %silver-cm,$(INPUT)): PRIVATE_EXTRA += --setenv SILVER 1
$(INPUT): build/input-observer build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/input-observer
