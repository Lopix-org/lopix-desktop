include Makefile

BATTERY_INPUTS = src/shared/battery.fsc tests/battery/mock.fsc tests/battery/client.fsc tests/battery/run.fsc mk/suites/services/battery.mk $(SHARED_INPUTS)

$(call test-program,battery-client,battery/client,$(BATTERY_INPUTS))
$(call test-program,battery-run,battery/run,$(BATTERY_INPUTS))

.PHONY: battery-check battery-test
battery-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/battery.fsc
	$(COMPILE) -I tests --check tests/battery/mock.fsc
	$(COMPILE) -I tests --check tests/battery/client.fsc
	$(COMPILE) -I tests --check tests/battery/run.fsc
battery-test: battery-check build/battery-mock build/battery-client build/battery-run
	$(PRIVATE) timeout 40 dbus-run-session -- /build/battery-run
