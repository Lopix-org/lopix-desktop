include Makefile

.PHONY: qa07-test
qa07-test: build/lopix-wm
	@echo "VERSION lopix-desktop: $$(git rev-parse --short HEAD)"
	@echo "VERSION lopix-composite: $$(git -C ../lopix-composite rev-parse --short HEAD 2>/dev/null || echo unknown)"
	@echo "VERSION lopix-libs: $$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' dependencies.lock | cut -c1-7)"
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
		--chdir /tmp -- timeout 240 dbus-run-session -- python3 /qa07/run_suite.py
