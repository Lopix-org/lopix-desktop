# Optional second -f for the unmodified stock dummy recipes. Keep their
# observer, compositor, Xorg and xinit, adding a private authorization file.
build/display-auth: tests/settings_display_parity/auth.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

AUTH_BIND = --setenv XAUTHORITY /tmp/auth --ro-bind "$(XINIT)" /real-xinit \
    --ro-bind "$(CURDIR)/build/display-auth" /xinit
display-scale display-scale-composite: SCALE_CM += $(AUTH_BIND)
display-position display-position-composite display-rate display-rate-composite: POSITION_CM += $(AUTH_BIND)
display-scale display-scale-composite display-position display-position-composite display-rate display-rate-composite: build/display-auth
