include Makefile

TASK_CACHE_INPUTS = tests/task_cache/pure.fsc tests/task_cache/source.fsc \
	$(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
	$(wildcard src/shell/*.fsc) task-cache.mk

build/task-cache-pure: tests/task_cache/pure.fsc $(TASK_CACHE_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/task-cache-source: tests/task_cache/source.fsc $(TASK_CACHE_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: task-cache-check task-cache-pure task-cache-source task-cache
task-cache-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_cache/pure.fsc
	$(COMPILE) -I tests --check tests/task_cache/source.fsc

task-cache-pure: build/task-cache-pure | build
	$(PRIVATE) timeout 60 /build/task-cache-pure

task-cache-source: build/task-cache-source | build
	$(PRIVATE) timeout 60 /build/task-cache-source

task-cache: task-cache-check task-cache-pure task-cache-source
