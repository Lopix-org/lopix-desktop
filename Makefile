FICSH_ROOT ?= $(HOME)/Desktop/FicshScript
FICSHC ?= $(if $(wildcard $(FICSH_ROOT)/build/ficshc),$(FICSH_ROOT)/build/ficshc,ficshc)
SERVER ?= ../lopix-server/build/lopix-server
FLAGS ?= -O2 --memory=fast
include dependencies.lock
LOPIX_LIBS_REPO ?= ../lopix-libs
PINNED_LIBS := build/lopix-libs-$(LOPIX_LIBS_REV)
LOPIX_LIBS ?= $(PINNED_LIBS)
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
	--setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth \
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

COMPOSITE ?= ../lopix-composite/build/lopix-composite
.PHONY: integration-composite
integration: build/lopix-wm build/wm-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-test
integration-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
integration-composite: build/lopix-wm build/wm-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-test composite

ifeq ($(LOPIX_LIBS),$(PINNED_LIBS))
LIB_INPUTS := $(PINNED_LIBS)/.ready
$(LIB_INPUTS): dependencies.lock | build
	mkdir -p $(PINNED_LIBS)
	git -C $(LOPIX_LIBS_REPO) archive --format=tar $(LOPIX_LIBS_REV) src > $(PINNED_LIBS)/src.tar
	tar -C $(PINNED_LIBS) -xf $(PINNED_LIBS)/src.tar
	touch $@
else
LIB_INPUTS := $(wildcard $(LOPIX_LIBS)/src/lopix/*/*.fsc)
endif

SHARED_INPUTS = $(wildcard src/shared/*.fsc) $(LIB_INPUTS) Makefile dependencies.lock
check: $(LIB_INPUTS)
build/lopix-wm build/policy: $(SHARED_INPUTS)
build/lopix-session: src/session/main.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
# Temporary diagnosis selector. A single surviving stamp makes a change of
# host invalidate the public executable even when both sources are older.
SETTINGS_HOST ?= native
ifeq ($(SETTINGS_HOST),native)
SETTINGS_ENTRY := src/settings/candidate.fsc
SESSION_DRIVER := build/settings-session-test
SESSION_TIMEOUT := 100
session-integration session-recovery: private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
else ifeq ($(SETTINGS_HOST),legacy)
SETTINGS_ENTRY := src/settings/main.fsc
SESSION_DRIVER := build/session-test
SESSION_TIMEOUT := 60
else
$(error SETTINGS_HOST must be native or legacy)
endif

SETTINGS_STAMP := build/.settings-$(SETTINGS_HOST)
$(SETTINGS_STAMP): | build
	rm -f build/.settings-native build/.settings-legacy
	touch $@

SETTINGS_INPUTS := $(wildcard src/settings/*.fsc src/settings/modules/*.fsc) $(addprefix src/shell/,art.fsc quick_audio.fsc quick_power.fsc edit_launcher_icon.fsc bluetooth_agent.fsc bluetooth_live.fsc bluetooth_words.fsc quick_bluetooth.fsc status_parts.fsc platform.fsc desktop_host.fsc desktop_ctl.fsc status_widgets_ctl.fsc) $(SHARED_INPUTS)
build/lopix-settings: $(SETTINGS_ENTRY) $(SETTINGS_INPUTS) $(SETTINGS_STAMP) | build
	$(COMPILE) $< -o $@

# Only the editor input profile changes. Keep the same entry point and Session fixtures.
NATIVE_SESSION_PROFILE = -I tests --overlay tests/session/profile.fsc tests/settings_session/native.fsc
build/settings-session-test: tests/session/run.fsc $(wildcard tests/settings_session/*.fsc tests/session/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) | build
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
ifeq ($(SETTINGS_HOST),native)
	$(COMPILE) $(NATIVE_SESSION_PROFILE) --check tests/session/run.fsc
endif

.PHONY: session-recovery
session-recovery: build/lopix-wm build/lopix-shell
session-integration session-recovery: build/lopix-session build/lopix-settings build/session-test $(SESSION_DRIVER)
ifeq ($(SETTINGS_HOST),native)
	mkdir -p build/$@
endif
	$(PRIVATE) timeout $(SESSION_TIMEOUT) dbus-run-session -- /$(SESSION_DRIVER) $(if $(filter session-recovery,$@),recovery)

-include shell.mk

-include feature-suites.mk
