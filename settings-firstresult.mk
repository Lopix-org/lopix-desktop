include settings-timing.mk

# Reverse both participant and scene order in the second pass.
first_pairs = $(foreach c,$(1),$(foreach s,$(2),$(foreach e,$(3),$(4)-$(e)-$(s)-$(c))))
FIRST_CASES := $(call first_pairs,plain cm,graphite silver,stock native,out) \
               $(call first_pairs,cm plain,silver graphite,native stock,back)
.PHONY: settings-firstresult $(FIRST_CASES)
.NOTPARALLEL: settings-firstresult
settings-firstresult: $(FIRST_CASES)

# Rename only the imported entry point in a private build copy.
paren := (
build/first_fixture.fsc: tests/settings_timing/run.fsc settings-firstresult.mk | build
	$(file >$@,$(subst fn main$(paren),fn timing_main$(paren),$(file <$<)))
	@test -s $@

build/first-observer: tests/settings_firstresult/run.fsc build/first_fixture.fsc $(wildcard tests/settings_timing/*.fsc tests/integration/*.fsc tests/arch_accent/*.fsc tests/workflows/*.fsc tests/settings_flows/*.fsc tests/response/*.fsc tests/capacity/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-firstresult.mk | build
	$(COMPILE) -I tests -I build --check $<
	$(COMPILE) -I tests -I build $< -o $@

$(FIRST_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(FIRST_CASES): build/timing-stock build/timing-native build/first-observer build/lopix-session build/lopix-wm build/lopix-shell
	rm -rf build/$@
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/first-observer $(subst -, ,$@)
include tests/settings_firstresult/probes.mk

build/first-report: tests/settings_firstresult/report.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
