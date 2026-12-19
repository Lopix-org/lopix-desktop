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
build/observer: tests/integration/observer.fsc $(WM) Makefile | build
	$(COMPILE) $< -o $@
check:
	$(COMPILE) --check src/main.fsc
	$(COMPILE) --check tests/policy.fsc
	$(COMPILE) --check tests/integration/observer.fsc
test: check build/policy
	build/policy
clean:
	rm -rf build

# The test has its own network, X sockets, home, devices and PID namespace.
PRIVATE = bwrap --unshare-all --die-with-parent --new-session --clearenv \
	--ro-bind /usr /usr --ro-bind /etc /etc --symlink usr/bin /bin \
	--symlink usr/lib /lib --symlink usr/lib64 /lib64 --dev /dev --proc /proc \
	--tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --dir /tmp/home \
	--setenv PATH /usr/bin:/bin --setenv HOME /tmp/home --setenv LANG C.UTF-8 \
	--setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth \
	--ro-bind "$(abspath $(SERVER))" /server --ro-bind "$(CURDIR)/build" /build \
	--chdir /tmp --

integration: build/lopix-wm build/observer
	$(PRIVATE) timeout 30 sh -ec '\
	/server :91 --headless --width 800 --height 600 --auth-out /tmp/auth & server=$$!; \
	for n in $$(seq 1 100); do test -s /tmp/auth && xdpyinfo >/dev/null 2>&1 && break; sleep .02; done; \
	xdpyinfo >/dev/null; \
	xmessage -title First -geometry 180x100+40+60 First & first=$$!; \
	xdotool search --sync --name "^First$$" >/dev/null; \
	/build/lopix-wm & wm=$$!; \
	/build/observer ready; \
	if /build/lopix-wm; then exit 1; else test $$? = 2; fi; \
	xdotool mousemove 90 90 keydown Alt_L mousedown 1 mousemove 130 120 mouseup 1 keyup Alt_L; \
	xdotool mousemove 130 120 keydown Alt_L mousedown 3 mousemove 160 140 mouseup 3 keyup Alt_L; \
	/build/observer moved; \
	xmessage -title Second -geometry 180x100+340+60 Second & second=$$!; \
	/build/observer pair; \
	xdotool mousemove 110 105 click 1; /build/observer clicked; \
	xdotool mousemove 360 75 click 1; /build/observer pair; \
	kill -TERM $$wm; wait $$wm; /build/observer stopped; \
	kill -0 $$first $$second; /build/lopix-wm & wm=$$!; /build/observer pair; \
	/build/observer run || { status=$$?; xprop -root; for id in $$(xdotool search --name "First|Second"); do xprop -id $$id; done; exit $$status; }; \
	kill -TERM $$wm; wait $$wm; \
	/build/observer stopped; \
	kill $$first $$server; wait $$server'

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
build/lopix-session: src/session/main.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-settings: src/settings/main.fsc $(wildcard src/settings/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/session-test: tests/session/run.fsc $(wildcard tests/session/*.fsc src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

.PHONY: session-check session-integration
check: session-check
session-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check src/settings/main.fsc
	$(COMPILE) --check tests/session/run.fsc
session-integration: build/lopix-session build/lopix-settings build/session-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/session-test

.PHONY: session-recovery
session-recovery: build/lopix-session build/lopix-wm build/lopix-shell build/session-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/session-test recovery

-include shell.mk
