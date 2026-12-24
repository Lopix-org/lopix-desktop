include Makefile

.PHONY: display-edit-test
display-edit-test: build/display-edit-test
	$(PRIVATE) /build/display-edit-test

build/display-edit-test: tests/display_edit/run.fsc src/settings/display_edit.fsc display-edit.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
