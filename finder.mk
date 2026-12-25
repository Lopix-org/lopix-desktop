include Makefile

# lopix-finder, the names of the files of the user. The test makes its own folders.
# The measurements are with a million names.
build/finder-million: tests/finder/million.fsc tests/finder/desk.fsc src/shared/find_files.fsc finder.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: finder-million finder-million-flat
finder-million finder-million-flat: build/lopix-finder build/finder-million
	$(PRIVATE) timeout 200 dbus-run-session -- /build/finder-million $(if $(filter %-flat,$@),flat)
