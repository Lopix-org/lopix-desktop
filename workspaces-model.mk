include Makefile

.PHONY: workspaces-model
workspaces-model: build/workspaces-model
	$(PRIVATE) /build/workspaces-model

build/workspaces-model: tests/workspaces_model/run.fsc src/shared/workspaces.fsc workspaces-model.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
