include Makefile

BATTERY_INPUTS = src/shared/battery.fsc tests/battery/mock.fsc tests/battery/client.fsc tests/battery/run.fsc battery.mk $(SHARED_INPUTS)

build/battery-mock: tests/battery/mock.fsc $(BATTERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/battery-client: tests/battery/client.fsc $(BATTERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/battery-run: tests/battery/run.fsc $(BATTERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: battery-check battery-test
battery-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/battery.fsc
	$(COMPILE) -I tests --check tests/battery/mock.fsc
	$(COMPILE) -I tests --check tests/battery/client.fsc
	$(COMPILE) -I tests --check tests/battery/run.fsc
battery-test: battery-check build/battery-mock build/battery-client build/battery-run
	$(PRIVATE) timeout 40 dbus-run-session -- /build/battery-run
