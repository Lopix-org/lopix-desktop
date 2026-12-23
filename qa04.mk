include Makefile

QA04_INPUTS = tests/qa04/run.fsc qa04.mk \
	src/shell/desktop_ctl.fsc src/shared/desktop_layout.fsc \
	src/shell/panel_behavior_ctl.fsc src/shared/panel_behavior.fsc \
	src/settings/profile_ctl.fsc src/shared/profile_bundle.fsc \
	src/shell/status_widgets_ctl.fsc src/shared/status_widgets.fsc \
	src/settings/decoration_ctl.fsc src/shared/decoration_prefs.fsc \
	src/wm/overview_ctl.fsc src/shared/overview_plan.fsc \
	src/wm/rules_ctl.fsc src/shared/window_rules.fsc \
	src/settings/input_controller.fsc src/shared/input_preferences.fsc \
	$(SHARED_INPUTS)

.PHONY: qa04-check qa04-test
qa04-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/qa04/run.fsc

build/qa04-run: tests/qa04/run.fsc $(QA04_INPUTS) | build
	$(COMPILE) $< -o $@

qa04-test: qa04-check build/qa04-run
	$(PRIVATE) timeout 60 /build/qa04-run
