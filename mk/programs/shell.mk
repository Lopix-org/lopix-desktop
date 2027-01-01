SHELL_COMPILE = $(COMPILE) $(if $(findstring $(LOPIX_LIBS)/src,$(COMPILE)),,-I $(LOPIX_LIBS)/src)
SHELL_INPUTS := src/shell/main.fsc $(SHARED_INPUTS) mk/programs/shell.mk \
	$(wildcard src/shell/*.fsc src/shell/capture/*.fsc src/notifications/*.fsc src/dns/*.fsc themes/index/*.webp) \
	src/settings/popup_surface.fsc src/settings/setups.fsc \
	$(addprefix src/session/,bus_output.fsc clock_format.fsc date_words.fsc lifecycle_ctl.fsc lifecycle_check.fsc \
	lock_ctl.fsc lock_coordinator.fsc lock_view.fsc region_env.fsc secret_input.fsc session_lifecycle.fsc user_picture.fsc)
OPEN_WITH_INPUTS := src/shell/open_with/main.fsc $(wildcard src/shell/open_with/*.fsc) src/settings/apps.fsc $(PLACEMENT_INPUTS) mk/programs/shell.mk
KEYS_PROGRAM := src/keys/main.fsc $(wildcard src/keys/*.fsc) $(PLACEMENT_INPUTS) mk/programs/shell.mk

# Settings embeds VERSION on the About page.
SETTINGS_ENTRY := src/settings/main.fsc
SETTINGS_INPUTS := VERSION src/finder/drives.fsc $(SHARED_INPUTS) mk/programs/shell.mk \
	$(wildcard src/settings/*.fsc src/settings/modules/*.fsc src/dns/*.fsc) \
	$(addprefix src/session/,asked_words.fsc autostart.fsc autostart_files.fsc clock_format.fsc crash_files.fsc \
	crash_names.fsc crash_words.fsc date_words.fsc log_files.fsc region_env.fsc startup_apps.fsc) \
	$(addprefix src/shell/,art.fsc logo.fsc loop_wait.fsc capture/offer.fsc quick_audio.fsc quick_power.fsc \
	edit_launcher_icon.fsc edit_layouts_rules.fsc edit_session.fsc edit_strip_rules.fsc bluetooth_agent.fsc \
	bluetooth_live.fsc bluetooth_words.fsc quick_bluetooth.fsc status_parts.fsc platform.fsc desktop_host.fsc \
	desktop_ctl.fsc status_widgets_ctl.fsc)

build/lopix-shell: $(SHELL_INPUTS) | build
	$(SHELL_COMPILE) $< -o $@
build/lopix-open-with: $(OPEN_WITH_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-settings: $(SETTINGS_ENTRY) $(SETTINGS_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-keys: $(KEYS_PROGRAM) | build
	$(COMPILE) $< -o $@
