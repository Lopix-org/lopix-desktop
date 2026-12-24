include Makefile

.PHONY: snap-zones-check snap-zones-test
build/snap-zones-test: tests/snap_zones/run.fsc src/shared/snap_zones.fsc src/settings/zone_edit.fsc snap-zones.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check src/shared/snap_zones.fsc
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

snap-zones-check: build/snap-zones-test
snap-zones-test: snap-zones-check
	$(PRIVATE) timeout 30 /build/snap-zones-test
