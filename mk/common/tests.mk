# Only the plain one-source builds use this shorthand. Keep extra steps,
# overlays, nonstandard flags and runtime setup in the suite that needs them.
BUILD_TEST = $(COMPILE) -I tests $< -o $@

# Keep the check and compile in separate commands so a failed check stops Make.
define CHECKED_TEST
$(COMPILE) -I tests --check $<
$(BUILD_TEST)
endef
define CHECKED_SHORTCUT_TEST
$(COMPILE) -I tests -I tests/shortcuts --check $<
$(COMPILE) -I tests -I tests/shortcuts $< -o $@
endef

# $(call test-program,output,source under tests without .fsc,other prerequisites)
define test-program
$(eval build/$(1): tests/$(2).fsc $(3) $(SHARED_INPUTS) mk/common/tests.mk | build ; $$(BUILD_TEST))
endef

# Serialize recursive tray and Start runs without resetting a parent's jobserver.
ifeq ($(LOPIX_SERIAL),1)
.NOTPARALLEL:
endif
