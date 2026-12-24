include Makefile

.PHONY: mpris-check mpris-test
mpris-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/mpris/player.fsc
	$(COMPILE) -I tests --check tests/mpris/players.fsc

build/mpris-player: tests/mpris/player.fsc mpris.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/mpris-players: tests/mpris/players.fsc src/keys/player.fsc src/keys/words.fsc mpris.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

mpris-test: mpris-check build/mpris-player build/mpris-players
	$(PRIVATE) timeout 60 dbus-run-session -- /build/mpris-players
