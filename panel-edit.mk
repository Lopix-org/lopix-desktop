include Makefile

.PHONY: panel-edit-test panel-edit-gallery
panel-edit-test panel-edit-gallery: build/lopix-session build/lopix-wm build/lopix-shell build/shell-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-test edit
panel-edit-gallery: PRIVATE_EXTRA = --bind "$(CURDIR)/build/panel-gallery" /gallery
panel-edit-gallery: build/panel-gallery
build/panel-gallery:
	mkdir -p $@
