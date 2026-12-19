include Makefile

COMPOSITE ?= ../lopix-composite/build/lopix-composite
DEMO_PROGRAMS = build/lopix-demo build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings

.PHONY: demo demo-check demo-test demo-test-composite
demo: $(DEMO_PROGRAMS)
	build/lopix-demo

build/lopix-demo: tools/demo/main.fsc tools/demo/lifecycle.fsc demo.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tools $< -o $@

build/demo-test: tests/demo/run.fsc tools/demo/lifecycle.fsc demo.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tools $< -o $@

demo-check: $(LIB_INPUTS)
	$(COMPILE) -I tools --check tools/demo/main.fsc
	$(COMPILE) -I tools --check tests/demo/run.fsc

DEMO_PRIVATE = bwrap --unshare-all --die-with-parent --new-session --clearenv \
	--ro-bind /usr /usr --ro-bind /etc /etc --symlink usr/bin /bin \
	--symlink usr/lib /lib --symlink usr/lib64 /lib64 --proc /proc --dev /dev \
	--tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --dir /tmp/home \
	--setenv HOME /tmp/home --setenv PATH /usr/bin --setenv LANG C.UTF-8 \
	--setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth \
	--setenv DBUS_SESSION_BUS_ADDRESS unix:path=/nonexistent \
	--ro-bind "$(abspath $(SERVER))" /lopix-server/build/lopix-server \
	--ro-bind "$(CURDIR)/build" /build --chdir /

demo-test: $(DEMO_PROGRAMS) build/demo-test
	$(DEMO_PRIVATE) -- timeout 40 /build/demo-test

demo-test-composite: $(DEMO_PROGRAMS) build/demo-test
	$(DEMO_PRIVATE) --ro-bind "$(abspath $(COMPOSITE))" /lopix-composite/build/lopix-composite -- timeout 40 /build/demo-test composite
