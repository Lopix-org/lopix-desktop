include Makefile

REMOVABLE_MEDIA_INPUTS = src/shared/removable_media.fsc tests/removable_media/fixture.fsc tests/removable_media/run.fsc removable-media.mk $(SHARED_INPUTS)

build/removable-media-fixture: tests/removable_media/fixture.fsc $(REMOVABLE_MEDIA_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/removable-media-run: tests/removable_media/run.fsc $(REMOVABLE_MEDIA_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: removable-media-check removable-media-test
removable-media-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/removable_media.fsc
	$(COMPILE) -I tests --check tests/removable_media/fixture.fsc
	$(COMPILE) -I tests --check tests/removable_media/run.fsc
removable-media-test: removable-media-check build/removable-media-fixture build/removable-media-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/removable-media-run
