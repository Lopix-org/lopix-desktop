FICSH_ROOT ?= $(HOME)/Desktop/FicshScript
FICSHC ?= $(if $(wildcard $(FICSH_ROOT)/build/ficshc),$(FICSH_ROOT)/build/ficshc,ficshc)
SERVER ?= ../lopix-server/build/lopix-server
FLAGS ?= -O2 --memory=fast
include dependencies.lock
LOPIX_LIBS_REPO ?= ../lopix-libs
CRYPTO_ABI ?= 3
ifneq ($(CRYPTO_ABI),3)
ifneq ($(CRYPTO_ABI),4)
$(error Choose CRYPTO_ABI=3 or CRYPTO_ABI=4)
endif
endif
PINNED_LIBS := build/lopix-libs-$(LOPIX_LIBS_REV)$(if $(filter 4,$(CRYPTO_ABI)),-crypto4)
LOPIX_LIBS ?= $(PINNED_LIBS)
# A desktop portal for tests, beside the client that it checks.
PORTAL_FIXTURE = $(LOPIX_LIBS)/tests/portal_client/fixture.fsc
COMPILE = $(FICSHC) -I src -I $(LOPIX_LIBS)/src -I $(FICSH_ROOT) $(FLAGS) --mem-warnings-as-errors --mem-strict-static -Wmem-unchecked-alloc
WM = $(wildcard src/wm/*.fsc)
.PHONY: all check test integration clean
all: build/lopix-wm build/lopix-session build/lopix-settings
build:
	mkdir -p $@
build/lopix-wm: src/main.fsc $(WM) Makefile | build
	$(COMPILE) $< -o $@
build/policy: tests/policy.fsc src/wm/policy.fsc Makefile | build
	$(COMPILE) $< -o $@
build/wm-test: tests/integration/run.fsc $(wildcard tests/integration/*.fsc) Makefile | build
	$(COMPILE) -I tests $< -o $@
check:
	$(COMPILE) -I tests --check tests/integration/run.fsc
	$(COMPILE) --check src/main.fsc
	$(COMPILE) --check tests/policy.fsc
test: check build/policy
	build/policy
clean:
	rm -rf build

# The test has its own network, X sockets, home, devices and PID namespace.
# Without the system font cache every program scans all fonts at its first
# text. Under load that holds the WM for seconds at the first window.
# Orca loads GStreamer, which scans every installed plugin in a new home. That is
# four seconds of work for each scene. No test plays Orca sounds, so no plugins.
PRIVATE = bwrap --unshare-all --die-with-parent --new-session --clearenv \
	--ro-bind /usr /usr --ro-bind /etc /etc --symlink usr/bin /bin \
	--ro-bind-try /var/cache/fontconfig /var/cache/fontconfig \
	--symlink usr/lib /lib --symlink usr/lib64 /lib64 --dev /dev --proc /proc \
	--tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --dir /tmp/home \
	--setenv PATH /usr/bin:/bin --setenv HOME /tmp/home --setenv LANG C.UTF-8 \
	--setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth --setenv LOPIX_APP_MOTION 0 \
	--setenv GST_PLUGIN_SYSTEM_PATH_1_0 /none \
	--ro-bind "$(abspath $(SERVER))" /server --ro-bind "$(CURDIR)/build" /build \
	$(PRIVATE_EXTRA) --chdir /tmp --
# For a test that hung before: $(call WATCHED,SECONDS) COMMAND. A failure or a
# timeout prints the state and stack of each process in the sandbox. Reading a
# stack needs the capability, which counts only inside the sandbox.
WATCHED = $(subst --chdir /tmp --,--cap-add CAP_SYS_PTRACE --chdir /tmp --,$(PRIVATE)) \
	timeout $$(($(1) + 60)) dbus-run-session -- /build/hang-report $(1)
build/hang-report: tests/hang/report.fsc | build
	$(COMPILE) $< -o $@

# A server that gets touch devices and gestures from a script. It is built from
# the server's sources, with the input that its own tests have for libinput.
LOPIX_SERVER_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-server
build/touch-server: tests/touch_input/server.fsc $(LOPIX_SERVER_REPO)/tests/scripted_input.fsc Makefile | build
	$(FICSHC) -I $(LOPIX_SERVER_REPO)/src -I $(LOPIX_SERVER_REPO)/tests -I $(FICSH_ROOT) $(FLAGS) $< -o $@

COMPOSITE ?= ../lopix-composite/build/lopix-composite
.PHONY: integration-composite
integration: build/lopix-wm build/wm-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-test
integration-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
# Longer: its windows draw nothing, and each drag waits for that once.
integration-composite: build/lopix-wm build/wm-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/wm-test composite

ifeq ($(LOPIX_LIBS),$(PINNED_LIBS))
LIB_INPUTS := $(PINNED_LIBS)/.ready
$(LIB_INPUTS): dependencies.lock | build
	mkdir -p $(PINNED_LIBS)
	git -C $(LOPIX_LIBS_REPO) archive --format=tar $(LOPIX_LIBS_REV) src LICENSE NOTICE tests/portal_client > $(PINNED_LIBS)/src.tar
	tar -C $(PINNED_LIBS) -xf $(PINNED_LIBS)/src.tar
ifeq ($(CRYPTO_ABI),4)
	sed -i 's/^extern "libcrypto\.so\.3"/extern "libcrypto.so.4"/' $(PINNED_LIBS)/src/lopix/service/secret_*.fsc
endif
	touch $@
# Desktop executables have stable names. Invalidate those consumers when
# switching back to a previously extracted copy with older timestamps.
ABI_STAMP := build/.keyring-crypto$(CRYPTO_ABI)
$(ABI_STAMP): | build
	rm -f build/.keyring-crypto3 build/.keyring-crypto4
	touch $@
LIB_INPUTS += $(ABI_STAMP)
else
LIB_INPUTS := $(wildcard $(LOPIX_LIBS)/src/lopix/*/*.fsc)
endif

# The library that sound is asked through. Tests mount a stand-in over it.
SOUND_LIBRARY := $(realpath $(firstword $(wildcard /usr/lib/libpulse.so.0 /usr/lib64/libpulse.so.0 /usr/lib/x86_64-linux-gnu/libpulse.so.0)))
SHARED_INPUTS = $(wildcard src/shared/*.fsc) $(LIB_INPUTS) Makefile dependencies.lock
check: $(LIB_INPUTS)
build/lopix-wm build/policy: $(SHARED_INPUTS)
build/lopix-session: src/session/main.fsc $(wildcard src/session/*.fsc) VERSION $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-keyring-prompt: src/session/keyring_prompt.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
SETTINGS_ENTRY := src/settings/main.fsc
SESSION_DRIVER := build/settings-session-test
SESSION_TIMEOUT := 100
session-integration session-recovery: private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery

# The About page has the version in it.
SETTINGS_INPUTS := VERSION src/finder/drives.fsc $(wildcard src/settings/*.fsc src/settings/modules/*.fsc) $(addprefix src/shell/,art.fsc quick_audio.fsc quick_power.fsc edit_launcher_icon.fsc edit_layouts_rules.fsc edit_session.fsc edit_strip_rules.fsc bluetooth_agent.fsc bluetooth_live.fsc bluetooth_words.fsc quick_bluetooth.fsc status_parts.fsc platform.fsc desktop_host.fsc desktop_ctl.fsc status_widgets_ctl.fsc) $(SHARED_INPUTS)
build/lopix-settings: $(SETTINGS_ENTRY) $(SETTINGS_INPUTS) | build
	$(COMPILE) $< -o $@

build/lopix-screenshot-overlay: src/shell/screenshot_overlay.fsc $(wildcard src/shell/capture/*.fsc) src/settings/placement.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-screen-share: src/session/screen_share_cli.fsc src/session/bus_output.fsc $(wildcard src/session/screen_share*.fsc src/record/*.fsc) src/settings/placement.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-recorder: $(wildcard src/record/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) src/record/main.fsc -o $@

# The weather for its widget.
build/lopix-weather: $(wildcard src/weather/*.fsc) VERSION $(SHARED_INPUTS) | build
	$(COMPILE) src/weather/main.fsc -o $@

# Encrypted DNS.
build/lopix-dns: $(wildcard src/dns/*.fsc) src/session/background.fsc $(SHARED_INPUTS) | build
	$(COMPILE) src/dns/main.fsc -o $@

# The names of the files of the user.
build/lopix-finder: $(wildcard src/finder/*.fsc) src/session/background.fsc $(SHARED_INPUTS) | build
	$(COMPILE) src/finder/main.fsc -o $@

# Only the editor input profile changes. Keep the same entry point and Session fixtures.
NATIVE_SESSION_PROFILE = -I tests -I tests/shortcuts --overlay tests/session/profile.fsc tests/settings_session/native.fsc
build/settings-session-test: tests/session/run.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc \
    $(wildcard tests/settings_session/*.fsc tests/session/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $(NATIVE_SESSION_PROFILE) --check $<
	$(COMPILE) $(NATIVE_SESSION_PROFILE) $< -o $@

# The short-preview child always re-enters through /build/session-test.
build/session-test: tests/session/run.fsc $(wildcard tests/session/*.fsc src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

.PHONY: session-check session-integration
check: session-check
session-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check $(SETTINGS_ENTRY)
	$(COMPILE) --check tests/session/run.fsc
	$(COMPILE) $(NATIVE_SESSION_PROFILE) --check tests/session/run.fsc

.PHONY: session-recovery
session-recovery: build/lopix-wm build/lopix-shell
session-integration session-recovery: build/lopix-session build/lopix-settings build/session-test $(SESSION_DRIVER)
	mkdir -p build/$@
	$(PRIVATE) timeout $(SESSION_TIMEOUT) dbus-run-session -- /$(SESSION_DRIVER) $(if $(filter session-recovery,$@),recovery)

-include shell.mk

-include feature-suites.mk

-include keyring-agent.mk
