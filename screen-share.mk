include Makefile

.PHONY: screen-share-check screen-share-capture-test screen-share-question-test screen-share-test
build/lopix-screen-share: src/session/screen_share_cli.fsc $(wildcard src/session/screen_share*.fsc) src/settings/placement.fsc screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check src/session/screen_share.fsc
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

build/screen-share-test: tests/screen_share/run.fsc src/session/screen_share.fsc $(wildcard tests/integration/*.fsc) screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/screen-share-question-test: tests/screen_share/question.fsc tests/reader/reader.fsc $(wildcard tests/integration/*.fsc) screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/reader $< -o $@

ASK_RUNS := plain large small reader
screen-share-check: build/lopix-screen-share build/screen-share-test build/screen-share-question-test
screen-share-capture-test: screen-share-check
	$(PRIVATE) timeout 60 dbus-run-session -- /build/screen-share-test
screen-share-question-test: screen-share-check build/lopix-wm
	set -e; for run in $(ASK_RUNS); do echo "$$run"; $(PRIVATE) timeout 60 dbus-run-session -- /build/screen-share-question-test $$run; done
screen-share-test: screen-share-capture-test screen-share-question-test
