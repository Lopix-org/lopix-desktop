include Makefile

.PHONY: workareas
workareas: build/workareas
	build/workareas

build/workareas: tests/workareas/run.fsc src/shared/workareas.fsc workareas.mk Makefile | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
