include Makefile

KEYRING_INPUTS = $(wildcard src/session/*.fsc src/settings/*.fsc src/settings/modules/*.fsc) $(SHARED_INPUTS) mk/suites/session/keyring.mk
build/keyring-test: tests/keyring.fsc $(KEYRING_INPUTS) | build
	$(COMPILE) $< -o $@
build/keyring-catalog: tests/settings_catalog/run.fsc tests/arch_routes/settings-routes.tsv $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

.PHONY: keyring-test
keyring-test: PRIVATE_EXTRA = --tmpfs /usr/share/dbus-1/services --setenv XDG_DATA_HOME /tmp/home/.local/share \
	--bind "$(CURDIR)/build/keyring-shots" /out
keyring-test: build/lopix-session build/lopix-keyring-prompt build/lopix-settings build/keyring-catalog build/keyring-test
	mkdir -p build/keyring-shots
	$(PRIVATE) timeout 15 /build/keyring-catalog
	$(PRIVATE) timeout 30 dbus-run-session -- /build/keyring-test
