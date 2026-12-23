# Shared by gallery-retirement.mk and retirement-protocol.mk, after the Makefile.
build/manager-trace.so: tests/gallery_retirement/manager_trace.fsc retirement-trace.mk | build
	$(COMPILE) --shared $< -o $@

build/retirement-manager: tests/gallery_retirement/manager.fsc | build
	$(COMPILE) $< -o $@
