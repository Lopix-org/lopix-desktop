include Makefile

.PHONY: desktop-layout-check desktop-layout-test
build/desktop-layout-run: tests/desktop_layout/run.fsc src/shared/desktop_layout.fsc desktop-layout.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

desktop-layout-check: build/desktop-layout-run
desktop-layout-test: build/desktop-layout-run
	$(PRIVATE) timeout 30 /build/desktop-layout-run
