include ses05.mk

POPUP_MENU_INPUTS = tests/popup_menu/run.fsc tests/tray_popup/xlib.fsc $(SHARED_INPUTS) popup-menu.mk

build/popup-menu-test: $(POPUP_MENU_INPUTS) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: popup-menu popup-menu-check popup-menu-plain popup-menu-composite
popup-menu-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/popup_menu.fsc
	$(COMPILE) --check src/shared/popup_message.fsc
	$(COMPILE) --check src/shell/menus.fsc

popup-menu: popup-menu-check popup-menu-plain popup-menu-composite

popup-menu-plain popup-menu-composite: build/popup-menu-test build/lopix-locker
popup-menu-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/popup-menu" /gallery
popup-menu-plain:
	mkdir -p build/popup-menu
	$(PRIVATE) timeout 120 dbus-run-session -- /build/popup-menu-test plain
popup-menu-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/popup-menu" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
popup-menu-composite:
	mkdir -p build/popup-menu
	$(PRIVATE) timeout 180 dbus-run-session -- /build/popup-menu-test composite
