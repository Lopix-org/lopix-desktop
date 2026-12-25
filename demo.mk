include notifications.mk

COMPOSITE ?= ../lopix-composite/build/lopix-composite
DEMO_PROGRAMS = build/lopix-notifications build/lopix-demo build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings

# The demo has these when they are built. Session starts them.
DEMO_MORE = build/lopix-finder build/lopix-keys build/lopix-recorder build/lopix-screenshot build/lopix-screenshot-overlay

.PHONY: demo-build demo demo-check demo-test
demo-build: $(DEMO_PROGRAMS) $(DEMO_MORE)

build/lopix-keys: $(wildcard src/keys/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) src/keys/main.fsc -o $@
build/lopix-screenshot: src/shell/screenshot_tool.fsc $(wildcard src/shell/capture/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-screenshot-overlay: src/shell/screenshot_overlay.fsc $(wildcard src/shell/capture/*.fsc) src/settings/placement.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

demo: demo-build
	build/lopix-demo

build/lopix-demo: tools/demo/main.fsc tools/demo/lifecycle.fsc tools/demo/journal.fsc tools/demo/ended.fsc demo.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tools $< -o $@

build/demo-test: tests/demo/run.fsc tools/demo/lifecycle.fsc tools/demo/journal.fsc tools/demo/ended.fsc demo.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tools $< -o $@

demo-check: $(LIB_INPUTS)
	$(COMPILE) -I tools --check tools/demo/main.fsc
	$(COMPILE) -I tools --check tests/demo/run.fsc

DEMO_PARENT = bwrap --unshare-all --die-with-parent --new-session --clearenv \
	--ro-bind /usr /usr --ro-bind /etc /etc --symlink usr/bin /bin \
	--symlink usr/lib /lib --symlink usr/lib64 /lib64 --proc /proc --dev /dev \
	--tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --dir /tmp/home \
	--setenv HOME /tmp/home --setenv PATH /usr/bin --setenv LANG C.UTF-8 \
	--setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth --setenv LOPIX_DEMO_LOG /tmp/demo.log \
	--setenv DBUS_SESSION_BUS_ADDRESS unix:path=/nonexistent \
	--ro-bind "$(abspath $(SERVER))" /lopix-server/build/lopix-server --chdir /
DEMO_PRIVATE = $(DEMO_PARENT) --ro-bind "$(CURDIR)/build" /build

demo-test: $(DEMO_PROGRAMS) build/demo-test
	$(DEMO_PRIVATE) -- timeout 40 /build/demo-test

.PHONY: demo-test-notifications demo-test-notifications-composite
demo-test-notifications: demo-build build/demo-test
	$(DEMO_PARENT) $(foreach bin,$(filter-out build/lopix-notifications,$(DEMO_PROGRAMS)) build/demo-test,--ro-bind "$(CURDIR)/$(bin)" /$(bin)) -- timeout 40 /build/demo-test incomplete

demo-test-notifications-composite: demo-build build/demo-test
	$(DEMO_PRIVATE) --ro-bind "$(abspath $(COMPOSITE))" /lopix-composite/build/lopix-composite -- timeout 40 /build/demo-test notifications composite
