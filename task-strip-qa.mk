include Makefile

# Independent public task-strip QA. Each target runs on a private Bubblewrap
# archive with its own gallery directory; use -j1 and lock broad gates.
.PHONY: task-strip-qa task-strip-qa-controls task-strip-qa-wired
task-strip-qa: task-strip-qa-controls task-strip-qa-wired

STRIPQA_BIN = build/task-strip-qa-live

$(STRIPQA_BIN): tests/task_strip_qa/run.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) task-strip-qa.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

task-strip-qa-controls task-strip-qa-wired: $(STRIPQA_BIN) build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p "build/$@"
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-strip-qa-live $(patsubst task-strip-qa-%,%,$@)

task-strip-qa-controls task-strip-qa-wired: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery
