# Shared by gallery-retirement.mk and retirement-protocol.mk, after the Makefile.
build/manager-trace.so: tests/gallery_retirement/manager_trace.fsc mk/suites/integration/retirement-trace.mk | build
	$(COMPILE) --shared $< -o $@

build/retirement-manager: tests/gallery_retirement/manager.fsc | build
	$(COMPILE) $< -o $@

# A new evidence directory for every try: build/NAME, then build/NAME.2 and so
# on. Nothing is deleted or written twice. Use it in one shell with $$out.
fresh = out="$(CURDIR)/build/$@"; n=1; \
	while ! mkdir "$$out" 2>/dev/null; do n=$$((n+1)); \
	test $$n -lt 1000 || { echo "no evidence directory for $@" >&2; exit 1; }; \
	out="$(CURDIR)/build/$@.$$n"; done; echo "evidence $$out"
