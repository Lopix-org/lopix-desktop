include Makefile
# The rules are in quick: tests/task_cache/pure.fsc and source.fsc.

TASK_CACHE_INPUTS = tests/task_cache/cold.fsc tests/task_cache/mapped.fsc \
	$(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
	$(wildcard src/shell/*.fsc) task-cache.mk

build/task-cache-cold: tests/task_cache/cold.fsc $(TASK_CACHE_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/task-cache-mapped: tests/task_cache/mapped.fsc $(TASK_CACHE_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: task-cache-check task-cache-cold \
	task-cache-mapped task-cache
task-cache-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_cache/cold.fsc
	$(COMPILE) -I tests --check tests/task_cache/mapped.fsc

task-cache-cold: build/task-cache-cold | build
	$(PRIVATE) timeout 60 /build/task-cache-cold snapshot
	$(PRIVATE) timeout 60 /build/task-cache-cold reuse
	$(PRIVATE) timeout 60 /build/task-cache-cold failed

task-cache-mapped: build/task-cache-mapped | build
	$(PRIVATE) timeout 30 /build/task-cache-mapped

task-cache: task-cache-check task-cache-cold \
	task-cache-mapped
