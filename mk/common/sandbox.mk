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
build/hang-report: tests/hang/report.fsc $(BUILD_STAMP) | build
	$(COMPILE) $< -o $@

# A server that gets touch devices and gestures from a script. It is built from
# the server's sources, with the input that its own tests have for libinput.
LOPIX_SERVER_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-server
build/touch-server: tests/touch_input/server.fsc $(LOPIX_SERVER_REPO)/tests/scripted_input.fsc mk/common/sandbox.mk $(BUILD_STAMP) | build
	$(FICSHC) -I $(LOPIX_SERVER_REPO)/src -I $(LOPIX_SERVER_REPO)/tests -I $(FICSH_ROOT) $(FLAGS) $< -o $@
COMPOSITE ?= ../lopix-composite/build/lopix-composite
# The library that sound is asked through. Tests mount a stand-in over it.
SOUND_LIBRARY := $(realpath $(firstword $(wildcard /usr/lib/libpulse.so.0 /usr/lib64/libpulse.so.0 /usr/lib/x86_64-linux-gnu/libpulse.so.0)))

# Orca and its matching Python and GObject libraries in the private root.
READER_ENV = --ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory
