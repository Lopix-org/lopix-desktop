include Makefile

.PHONY: mpris-check mpris-test
mpris-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/mpris/player.fsc
	$(COMPILE) -I tests --check tests/mpris/players.fsc

$(call test-program,mpris-player,mpris/player,mk/suites/services/mpris.mk)
$(call test-program,mpris-players,mpris/players,src/keys/player.fsc src/keys/words.fsc mk/suites/services/mpris.mk)

mpris-test: mpris-check build/mpris-player build/mpris-players
	$(PRIVATE) timeout 60 dbus-run-session -- /build/mpris-players
