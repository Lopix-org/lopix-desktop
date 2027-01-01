include Makefile

# interchange
.PHONY: interchange interchange-off interchange-external interchange-composite
interchange: interchange-off interchange-external interchange-composite

$(call test-program,interchange,interchange/run,tests/workflows/driver.fsc tests/integration/xlib.fsc mk/suites/integration/checks.mk)

interchange-external: PRIVATE_EXTRA += --ro-bind "$(abspath $(or $(XCOMPMGR),$(error Set XCOMPMGR to the xcompmgr executable)))" /manager
interchange-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /manager
interchange-off interchange-external interchange-composite: PRIVATE_EXTRA += \
	--ro-bind "$(abspath $(FEATHERPAD_ROOT))" /qt \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GDK_BACKEND x11 --setenv GSK_RENDERER cairo --setenv QT_QPA_PLATFORM xcb \
	--setenv MOZ_ENABLE_WAYLAND 0 --setenv LIBGL_ALWAYS_SOFTWARE 1
interchange-off interchange-external interchange-composite: build/interchange build/lopix-session build/lopix-wm build/lopix-shell
	test -n "$(FEATHERPAD_ROOT)" -a -x "$(FEATHERPAD_ROOT)/usr/bin/featherpad"
	$(PRIVATE) timeout -k 3 120 dbus-run-session -- /build/interchange $@

# qa05
QA05_INPUTS = tests/qa05/run.fsc mk/suites/integration/checks.mk \
	src/shell/quick_network.fsc src/shared/network.fsc \
	src/shell/quick_audio.fsc src/shared/audio.fsc src/shared/mpris.fsc \
	src/shell/removable_media_ctl.fsc src/shared/removable_media.fsc \
	src/session/lifecycle_ctl.fsc src/session/lifecycle_check.fsc src/session/session_lifecycle.fsc \
	src/session/lock_ctl.fsc src/session/lock_coordinator.fsc \
	src/shared/power_inhibitors.fsc \
	$(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS)

.PHONY: qa05-check qa05-test
qa05-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/qa05/run.fsc
	$(COMPILE) --check src/notifications/main.fsc

$(call test-program,qa05-qn-fixture,network/fixture,mk/suites/integration/checks.mk)

build/qa05-sound.so: tests/audio/stand_in.fsc mk/suites/integration/checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) --shared $< -o $@

$(call test-program,qa05-rm-fixture,removable_media/fixture,mk/suites/integration/checks.mk)

$(call test-program,qa05-inhibitors-fixture,power_inhibitors/fixture,mk/suites/integration/checks.mk)

build/qa05-mock-locker: tests/lock_ctl/mock_locker.fsc mk/suites/integration/checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/qa05-notifications: src/notifications/main.fsc $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/integration/checks.mk | build
	$(COMPILE) $< -o $@

$(call test-program,qa05-run,qa05/run,$(QA05_INPUTS))

qa05-test: build/power-bus.conf qa05-check build/qa05-qn-fixture build/qa05-sound.so build/qa05-rm-fixture build/qa05-inhibitors-fixture build/qa05-mock-locker build/qa05-notifications build/qa05-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/qa05-run

# qa07
# Each family has its own desktop, so that they can run side by side.
QA07_FAMILIES := $(addprefix qa07-,gtk qt sdl firefox chromium code office wine)
.PHONY: qa07-test qa07-versions $(QA07_FAMILIES)
qa07-test: qa07-versions $(QA07_FAMILIES)
qa07-versions:
	@echo "VERSION lopix-desktop: $$(git rev-parse --short HEAD)"
	@echo "VERSION lopix-composite: $$(git -C ../lopix-composite rev-parse --short HEAD 2>/dev/null || echo unknown)"
	@echo "VERSION lopix-libs: $$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' dependencies.lock | cut -c1-7)"
	@pacman -Q firefox chromium code onlyoffice-bin wine 2>/dev/null | sed 's/^/VERSION /' || true
$(QA07_FAMILIES): qa07-%: build/lopix-wm
	bwrap --unshare-all --die-with-parent --new-session --clearenv \
		--ro-bind /usr /usr --ro-bind /etc /etc --ro-bind-try /opt /opt \
		--symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
		--dev /dev --proc /proc --tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix \
		--dir /tmp/home --dir /tmp/run \
		--setenv PATH /usr/bin:/bin \
		--setenv HOME /tmp/home \
		--setenv XDG_CONFIG_HOME /tmp/home/.config \
		--setenv XDG_DATA_HOME /tmp/home/.local/share \
		--setenv XDG_CACHE_HOME /tmp/home/.cache \
		--setenv XDG_RUNTIME_DIR /tmp/run \
		--setenv LANG C.UTF-8 \
		--setenv DISPLAY :91 \
		--setenv XAUTHORITY /tmp/auth \
		--setenv LIBGL_ALWAYS_SOFTWARE 1 \
		--setenv MOZ_ENABLE_WAYLAND 0 \
		--setenv QT_QPA_PLATFORM xcb \
		--setenv GDK_BACKEND x11 \
		--setenv SDL_VIDEODRIVER x11 \
		--setenv WINEDLLOVERRIDES "mscoree,mshtml=" \
		--ro-bind "$(abspath $(SERVER))" /server \
		--ro-bind "$(abspath $(COMPOSITE))" /composite \
		--ro-bind "$(CURDIR)/build" /build \
		--ro-bind "$(CURDIR)/tests/qa07" /qa07 \
		--chdir /tmp -- timeout 90 dbus-run-session -- python3 /qa07/run_suite.py $*

# response
# The speed runs come first and one after the other: nothing may run beside them.
# After them the rules for closing, which mostly wait for the 2 s a program has to answer.
RESPONSE_SPEED := response-speed-plain response-speed-composite
RESPONSE_PLAIN := $(addsuffix -plain,response-answers response-meanwhile response-others response-force response-small)
RESPONSE_CASES := $(RESPONSE_SPEED) $(RESPONSE_PLAIN)
.PHONY: response response-plain response-composite $(RESPONSE_CASES)
response: response-plain response-composite
response-plain: response-speed-plain $(RESPONSE_PLAIN)
response-composite: response-speed-composite
response-speed-composite: | response-speed-plain
$(RESPONSE_PLAIN): | $(RESPONSE_SPEED)
$(RESPONSE_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1 $(if $(findstring composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite)
$(RESPONSE_CASES): build/response-test build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 40 dbus-run-session -- /build/response-test $(word 2,$(subst -, ,$@))

build/response-test: tests/response/run.fsc $(wildcard tests/response/*.fsc) tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) mk/suites/integration/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)
