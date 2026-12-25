include Makefile

TRANSIENT_CASES := task-transients-folds task-transients-skips
TRANSIENT_COMPOSITE := $(addsuffix -composite,$(TRANSIENT_CASES))
.PHONY: task-transients task-transients-composite $(TRANSIENT_CASES) $(TRANSIENT_COMPOSITE)
task-transients: $(TRANSIENT_CASES)
task-transients-composite: $(TRANSIENT_COMPOSITE)
$(TRANSIENT_CASES) $(TRANSIENT_COMPOSITE): private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
$(TRANSIENT_CASES) $(TRANSIENT_COMPOSITE): task-transients-%: all build/task-transients-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-transients-test $(subst -, ,$*)

build/task-transients-test: tests/task_transients/run.fsc $(wildcard tests/integration/*.fsc) task-transients.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
