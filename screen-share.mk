include Makefile

.PHONY: screen-share-check screen-share-test
build/lopix-screen-share: src/session/screen_share_cli.fsc src/session/screen_share.fsc screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check src/session/screen_share.fsc
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

build/screen-share-test: tests/screen_share/run.fsc src/session/screen_share.fsc $(wildcard tests/integration/*.fsc) screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

screen-share-check: build/lopix-screen-share build/screen-share-test
screen-share-test: screen-share-check
	$(PRIVATE) timeout 60 dbus-run-session -- /build/screen-share-test
