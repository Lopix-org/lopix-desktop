include Makefile

LR_INPUTS = src/shell/layout_recovery.fsc src/shared/panel_activation.fsc src/shared/widget_layout.fsc src/shared/widget_file.fsc src/shared/widgets.fsc src/shared/layout.fsc tests/layout_recovery/run.fsc layout-recovery.mk $(SHARED_INPUTS)

.PHONY: layout-recovery-check layout-recovery-test
layout-recovery-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/layout_recovery.fsc
	$(COMPILE) -I tests --check tests/layout_recovery/run.fsc

build/layout-recovery-test: tests/layout_recovery/run.fsc $(LR_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

layout-recovery-test: layout-recovery-check build/layout-recovery-test
	$(PRIVATE) timeout 30 /build/layout-recovery-test