include Makefile

# Independent public acceptance observer for  Taskbar options.
# Runs in the existing private Bubblewrap fixture with its own gallery bind.
.PHONY: task-strip-options-qa-controls task-strip-options-qa-legacy
.PHONY: task-strip-options-qa-v5 task-strip-options-qa-narrow
.PHONY: task-strip-options-qa-narrow-composite task-strip-options-qa-composite
.PHONY: task-strip-options-qa-plain task-strip-options-qa-test task-strip-options-qa-check
.PHONY: task-strip-options-qa

OPTIONSQA_BIN = build/task-strip-options-qa-live

$(OPTIONSQA_BIN): tests/task_strip_options_qa/run.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) task-strip-options-qa.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

task-strip-options-qa-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_strip_options_qa/run.fsc

task-strip-options-qa-controls task-strip-options-qa-legacy \
task-strip-options-qa-v5 task-strip-options-qa-narrow: \
	$(OPTIONSQA_BIN) build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p "build/$@"
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-options-qa-live $(patsubst task-strip-options-qa-%,%,$@)

task-strip-options-qa-controls task-strip-options-qa-legacy \
task-strip-options-qa-v5 task-strip-options-qa-narrow: PRIVATE_EXTRA = \
	--setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery

# Composite variant starts the read-only prebuilt compositor for real capture
# and ownership checks; it is only usable when COMPOSITE is present.
task-strip-options-qa-composite task-strip-options-qa-narrow-composite: PRIVATE_EXTRA = \
	--setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/task-strip-options-qa-composite" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
task-strip-options-qa-composite: \
	$(OPTIONSQA_BIN) build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p build/task-strip-options-qa-composite
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-options-qa-live controls
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-options-qa-live legacy
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-options-qa-live v5
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-options-qa-live narrow

task-strip-options-qa-plain: task-strip-options-qa-controls task-strip-options-qa-legacy \
	task-strip-options-qa-v5 task-strip-options-qa-narrow

task-strip-options-qa-test: task-strip-options-qa-check task-strip-options-qa-plain \
	task-strip-options-qa-composite

task-strip-options-qa: task-strip-options-qa-test
