include settings-candidate.mk

VALIDATION := $(foreach scheme,graphite silver,$(foreach scale,100 125,validation-$(scheme)-$(scale)-plain validation-$(scheme)-$(scale)-cm))
.PHONY: settings-validation $(VALIDATION)
settings-validation: $(VALIDATION)

build/validation-test: tests/settings_validation/run.fsc $(wildcard tests/settings_body/reader.fsc tests/settings_frame_access/reader.fsc tests/settings_host/pointer.fsc tests/settings_journey/startup.fsc tests/settings_flows/native.fsc tests/arch_routes/*.fsc tests/integration/*.fsc tests/response/*.fsc) $(SHARED_INPUTS) settings-validation.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(VALIDATION): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %-cm,$(VALIDATION)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(VALIDATION): build/validation-test build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/validation-test $(subst -, ,$(patsubst validation-%,%,$@))
