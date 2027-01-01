include Makefile

REMOVABLE_MEDIA_INPUTS = src/shared/removable_media.fsc tests/removable_media/fixture.fsc tests/removable_media/run.fsc mk/suites/services/removable-media.mk $(SHARED_INPUTS)

$(call test-program,removable-media-fixture,removable_media/fixture,$(REMOVABLE_MEDIA_INPUTS))
$(call test-program,removable-media-run,removable_media/run,$(REMOVABLE_MEDIA_INPUTS))

.PHONY: removable-media-check removable-media-test
removable-media-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/removable_media.fsc
	$(COMPILE) -I tests --check tests/removable_media/fixture.fsc
	$(COMPILE) -I tests --check tests/removable_media/run.fsc
removable-media-test: removable-media-check build/removable-media-fixture build/removable-media-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/removable-media-run
