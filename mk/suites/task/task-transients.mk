include Makefile

TRANSIENT_CASES := task-transients-folds task-transients-skips
.PHONY: task-transients $(TRANSIENT_CASES)
task-transients: $(TRANSIENT_CASES)
# Without movements: it waits for one change of the ground of Start, and a fade has many.
$(TRANSIENT_CASES): private PRIVATE_EXTRA = --setenv LOPIX_APP_MOTION 0 --bind "$(CURDIR)/build/$@-gallery" /gallery
$(TRANSIENT_CASES): task-transients-%: all build/task-transients-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-transients-test $(subst -, ,$*)

build/task-transients-test: tests/task_transients/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/task-transients.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
