include Makefile

TRAY_ACCESS_INPUTS = $(wildcard src/shell/tray_access*.fsc) $(wildcard src/shell/access*.fsc) \
	$(wildcard src/shell/tray_view*.fsc) $(wildcard src/shell/tray_popup*.fsc) \
	$(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-access.mk

$(call test-program,tray-access-menu-fixture,tray_menu/fixture,$(TRAY_ACCESS_INPUTS))

$(call test-program,tray-access-view-fixture,tray_view/fixture,$(TRAY_ACCESS_INPUTS))

$(call test-program,tray-access-host,tray_access/host,$(wildcard tests/tray_access/*.fsc) $(TRAY_ACCESS_INPUTS))

$(call test-program,tray-access-observer,tray_access/observer,$(wildcard tests/tray_access/*.fsc) $(TRAY_ACCESS_INPUTS) $(wildcard tests/integration/*.fsc))

$(call test-program,tray-access-test,tray_access/run,$(wildcard tests/tray_access/*.fsc) $(TRAY_ACCESS_INPUTS) $(wildcard tests/integration/*.fsc))

build/tray-access-public-app: tests/tray_interact/menu_app.fsc $(wildcard tests/tray_interact/*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

build/tray-access-public: tests/tray_access/public.fsc $(wildcard tests/tray_access/*.fsc) \
	tests/tray_interact/x11.fsc $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

TRAY_ACCESS_BINS = build/tray-access-menu-fixture build/tray-access-view-fixture \
	build/tray-access-host build/tray-access-observer build/tray-access-test
TRAY_ACCESS_PUBLIC_DEPS = build/lopix-wm build/lopix-shell \
	build/tray-access-public-app build/tray-access-public

.PHONY: tray-access tray-access-check tray-access-plain tray-access-composite \
	tray-access-public-check tray-access-public-plain tray-access-public-composite \
	tray-access-public
tray-access-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_access.fsc
	$(COMPILE) --check src/shell/access.fsc
	$(COMPILE) -I tests --check tests/tray_access/host.fsc
	$(COMPILE) -I tests --check tests/tray_access/observer.fsc
	$(COMPILE) -I tests --check tests/tray_access/run.fsc

tray-access-public-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/tray_interact/x11.fsc
	$(COMPILE) -I tests --check tests/tray_access/public.fsc

tray-access-public-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-access-public-gallery" /gallery
tray-access-public-plain: tray-access-public-check $(TRAY_ACCESS_PUBLIC_DEPS)
	mkdir -p build/tray-access-public-gallery
	$(PRIVATE) timeout 90 dbus-run-session -- /build/tray-access-public plain

tray-access-public-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-access-public-gallery" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-access-public-composite: tray-access-public-check $(TRAY_ACCESS_PUBLIC_DEPS)
	mkdir -p build/tray-access-public-gallery
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-access-public composite

tray-access-public:
	@$(MAKE) LOPIX_SERIAL=1 -k -f mk/suites/tray/tray-access.mk tray-access-public-plain tray-access-public-composite

tray-access-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-access" /gallery
tray-access-plain: $(TRAY_ACCESS_BINS)
	mkdir -p build/tray-access
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-access-test plain

tray-access-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-access" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-access-composite: $(TRAY_ACCESS_BINS)
	mkdir -p build/tray-access
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-access-test composite

tray-access: tray-access-check tray-access-plain tray-access-composite
