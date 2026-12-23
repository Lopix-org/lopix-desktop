include Makefile

AN_INPUTS = src/shared/a11y_notify.fsc tests/a11y_notify/run.fsc a11y-notify.mk $(SHARED_INPUTS)

.PHONY: a11y-notify-check a11y-notify-test
a11y-notify-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/a11y_notify.fsc
	$(COMPILE) -I tests --check tests/a11y_notify/run.fsc

build/a11y-notify-test: tests/a11y_notify/run.fsc $(AN_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

a11y-notify-test: a11y-notify-check build/a11y-notify-test
	$(PRIVATE) timeout 30 /build/a11y-notify-test