include mk/suites/settings/settings-candidate.mk
include tests/settings_display_parity/access.mk

DISPLAY_EDITOR ?= $(NATIVE_SETTINGS)
PARITY := tests/settings_display_parity
NATIVE_SINGLE := native-editor native-saved
NATIVE_DUAL := native-position native-scale native-rate
SINGLE := $(NATIVE_SINGLE) $(addsuffix -scaled,$(NATIVE_SINGLE)) $(addsuffix -composite,$(NATIVE_SINGLE)) native-editor-conflict native-editor-conflict-composite
DUAL := $(NATIVE_DUAL) $(addsuffix -composite,$(NATIVE_DUAL))
.PHONY: settings-display-parity $(SINGLE) $(DUAL)
settings-display-parity: $(SINGLE) $(DUAL)

define observer
build/native-$(1): tests/display_$(1)/run.fsc $$(wildcard $$(PARITY)/*.fsc tests/integration/*.fsc src/settings/*.fsc) tests/response/close.fsc tests/workflows/driver.fsc $$(SHARED_INPUTS) mk/suites/settings/settings-display-parity.mk | build
	$$(DISPLAY_COMPILE) --overlay $$(PARITY)/legacy.fsc $$(PARITY)/native.fsc --check $$<
	$$(DISPLAY_COMPILE) --overlay $$(PARITY)/legacy.fsc $$(PARITY)/native.fsc $$< -o $$@
build/native-$(1): $$(DISPLAY_INPUTS)
$(filter native-$(1) native-$(1)-%,$(SINGLE) $(DUAL)): build/native-$(1)
endef
$(foreach suite,editor saved position scale,$(eval $(call observer,$(suite))))
build/native-editor: tests/settings_input/clipboard.fsc tests/settings_flows/native.fsc
build/native-position: tests/settings_document_references/measure.fsc
native-rate native-rate-composite: build/native-position
native-rate native-rate-composite: RATE = --setenv DISPLAY_RATE 1
$(SINGLE) $(DUAL): all $(DISPLAY_EDITOR)
$(SINGLE) $(DUAL): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-shots" /gallery \
    $(if $(filter-out build/lopix-settings,$(DISPLAY_EDITOR)),--ro-bind "$(abspath $(DISPLAY_EDITOR))" /build/lopix-settings) \
    $(if $(filter %-composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite) $(DUMMY)
$(SINGLE):
	mkdir -p build/$@-shots
	$(PRIVATE) timeout 90 dbus-run-session -- /$(filter build/native-%,$^) $(if $(filter %-scaled,$@),scaled) $(if $(findstring conflict,$@),conflict)

build/display-auth: $(PARITY)/auth.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

$(DUAL): DUMMY = --setenv DISPLAY :99 --setenv XDG_RUNTIME_DIR /tmp/run --perms 0700 --dir /tmp/run \
    --dir /var/lib/xkb --tmpfs /etc/X11 --tmpfs /usr/share/X11/xorg.conf.d --dir /etc/X11/xorg.conf.d \
    --ro-bind "$(CURDIR)/tests/display_drivers/dummy.conf" /etc/X11/xorg.conf \
    --tmpfs /usr/lib/xorg/modules/xlibre-25/drivers \
    --ro-bind "$(DUMMY_DRIVERS)/dummy_drv.so" /usr/lib/xorg/modules/xlibre-25/drivers/dummy_drv.so \
    --ro-bind "$(XLIBRE)" /Xorg --ro-bind "$(XINIT)" /real-xinit --ro-bind /usr/bin/xrandr /xrandr \
    --ro-bind "$(CURDIR)/$(filter build/native-%,$^)" /probe $(RATE)
$(DUAL): build/display-auth
	mkdir -p build/$@-shots
	$(PRIVATE) timeout 90 dbus-run-session -- /build/display-auth >build/$@-shots/run.log 2>&1
	grep -Fx "$(if $(findstring scale,$@),Scale,Position) result 0" build/$@-shots/run.log
