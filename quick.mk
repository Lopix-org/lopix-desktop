# Every test that calls the code directly, in one run: make -f quick.mk quick
# One line in tests/quick.tsv is one test. No desktop, no display.
include Makefile

QUICK_ROWS := $(shell sed '/^[^a-z]/d' tests/quick.tsv | tr -s ' \t' ';')
QUICK_TESTS := $(foreach row,$(QUICK_ROWS),$(firstword $(subst ;, ,$(row))))
# ONLY=start_recent/run runs that one.
ONLY ?= $(QUICK_TESTS)
QUICK_UNKNOWN := $(strip $(foreach name,$(ONLY),$(if $(filter $(name),$(QUICK_TESTS)),,$(name))))
ifneq ($(QUICK_UNKNOWN),)
$(error Unknown quick test in ONLY: $(QUICK_UNKNOWN))
endif
QUICK_CHOSEN := $(filter $(ONLY),$(QUICK_TESTS))
ifeq ($(QUICK_CHOSEN),)
$(error ONLY=$(ONLY) names no line of tests/quick.tsv)
endif
# A helper is NAME=TEST: tests/TEST.fsc is built as build/NAME.
QUICK_SELECTED_ROWS := $(filter $(addsuffix ;%,$(QUICK_CHOSEN)),$(QUICK_ROWS))
QUICK_HELPERS := $(sort $(foreach row,$(QUICK_SELECTED_ROWS),$(wordlist 2,9,$(subst ;, ,$(row)))))
QUICK_HELPER_NAMES := $(foreach h,$(QUICK_HELPERS),$(firstword $(subst =, ,$(h))))
QUICK_SOURCES := $(wildcard src/*.fsc src/*/*.fsc src/*/*/*.fsc) $(SHARED_INPUTS) VERSION tests/quick.tsv quick.mk
QUICK_PROGRAMS := $(QUICK_CHOSEN:%=build/quick/%) $(QUICK_HELPER_NAMES:%=build/%)

.PHONY: quick quick-programs quick-run
quick:
	@$(MAKE) --no-print-directory -k -f quick.mk quick-programs
	@$(MAKE) --no-print-directory -k -f quick.mk quick-run
	@echo "quick: $(words $(QUICK_CHOSEN)) tests passed"
quick-programs: $(QUICK_PROGRAMS)
quick-run: $(QUICK_CHOSEN:%=quick-run/%)

$(QUICK_TESTS:%=build/quick/%): build/quick/%: tests/%.fsc $(wildcard tests/*/*.fsc) $(QUICK_SOURCES) | build
	@mkdir -p $(@D)
	@$(COMPILE) -I tests -I tools $< -o $@

# A helper NAME.so is a library.
$(filter %.so,$(QUICK_HELPER_NAMES:%=build/%)): private COMPILE += --shared

# It gets stand-in monitors in the place of the kernel's devices.
build/quick/ddc/run: private COMPILE += --overlay src/shared/ddc_line.fsc tests/ddc/line.fsc
# It gets one program in the place of a display.
build/quick/open_again/early_end: private COMPILE += --overlay src/session/open_programs.fsc tests/open_again/one_window.fsc

define QUICK_HELPER
build/$(1): tests/$(2).fsc $(QUICK_SOURCES) | build
	@$$(COMPILE) -I tests $$< -o $$@
endef
# Desktop programs and shared fixtures already have a rule.
$(foreach h,$(filter-out lopix-% $(addsuffix =%,$(SHARED_HELPERS)),$(QUICK_HELPERS)),$(eval $(call QUICK_HELPER,$(firstword $(subst =, ,$(h))),$(lastword $(subst =, ,$(h))))))

# One private sandbox for each test. Only a failure prints what the test said.
.PHONY: $(QUICK_TESTS:%=quick-run/%)
# It reads the texts in the source.
quick-run/words/run: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/src" /src
# It reads the imports in the source and the list of packaged programs.
quick-run/screen_share/portal: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/session" /tree
quick-run/reachable/run: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/src" /tree/src \
	--ro-bind "$(CURDIR)/packaging" /tree/packaging --ro-bind "$(CURDIR)/tests" /tree/tests
# It reads the names of files in the source and the list of settings files.
quick-run/settings_files/run: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/src" /tree/src --ro-bind "$(CURDIR)/tests" /tree/tests
# It reads what there is to install, and the tables that say where it goes.
quick-run/package_tree/run: private PRIVATE_EXTRA = $(foreach d,src packaging session themes samples docs README.md LICENSE NOTICE,--ro-bind "$(CURDIR)/$(d)" /tree/desktop/$(d)) \
	$(foreach f,LICENSE NOTICE,--ro-bind "$(abspath $(LOPIX_LIBS))/$(f)" /tree/desktop/lopix-libs/$(f)) \
	--ro-bind "$(CURDIR)/dependencies.lock" /tree/desktop/dependencies.lock --ro-bind "$(abspath $(LOPIX_LIBS))/src" /tree/libs/$(LOPIX_LIBS_REV)/src
# It reads the pages and looks for the make files that they name.
quick-run/doc_commands/run: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)" /tree
# Its root folders are in build/, and one of them is a disk of 2 MB.
quick-run/bundle/run: bundle-roots
quick-run/bundle/run: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/packaging" /packaging --tmpfs /var/tmp \
	--bind "$(CURDIR)/build/bundle-roots" /roots --size 2097152 --tmpfs /roots/small
.PHONY: bundle-roots
bundle-roots: | build
	@rm -rf build/bundle-roots && mkdir -p build/bundle-roots
# The certificate and the addresses of a weather service of the test. It stands in the
# place of all certificates of the system, and only inside the sandbox.
WEATHER_CERTS = build/weather-certs
WEATHER_NAMES = api.open-meteo.com geocoding-api.open-meteo.com
$(WEATHER_CERTS)/.ready: quick.mk | build
	@mkdir -p $(@D)
	@printf '127.0.0.1 %s\n' localhost $(WEATHER_NAMES) >$(@D)/hosts
	@for name in good other; do openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 3650 -subj "/CN=Lopix test" \
		-addext "subjectAltName=DNS:$(word 1,$(WEATHER_NAMES)),DNS:$(word 2,$(WEATHER_NAMES))" -keyout $(@D)/$$name.key -out $(@D)/$$name.pem 2>/dev/null || exit 1; done
	@touch $@
quick-run/weather/run: $(WEATHER_CERTS)/.ready
quick-run/weather/run: private PRIVATE_EXTRA = --uid 0 --gid 0 --cap-add CAP_NET_BIND_SERVICE --ro-bind "$(CURDIR)/$(WEATHER_CERTS)" /certs \
	--ro-bind "$(CURDIR)/$(WEATHER_CERTS)/hosts" "$(realpath /etc/hosts)" \
	--ro-bind "$(CURDIR)/$(WEATHER_CERTS)/good.pem" "$(realpath /etc/ssl/certs/ca-certificates.crt)"
# Servers for lopix-dns in a network of its own, where every address leads back. The
# test's own authority stands in the place of all others, and only inside the sandbox.
DNS_CERTS = build/dns-certs
DNS_SIGN = openssl x509 -req -CA $(@D)/ca.pem -CAkey $(@D)/ca.key -copy_extensions copy -in $(@D)/$(1).csr -out $(@D)/$(1).pem $(2) 2>/dev/null
DNS_NAMES = subjectAltName=DNS:dns.quad9.net,DNS:doh.test,IP:10.0.0.1
DNS_KEY = -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj "/CN=Lopix test"
$(DNS_CERTS)/.ready: quick.mk | build
	@mkdir -p $(@D)
	@openssl req -x509 $(DNS_KEY) -days 3650 -keyout $(@D)/ca.key -out $(@D)/ca.pem 2>/dev/null
	@openssl req -x509 $(DNS_KEY) -days 3650 -addext "$(DNS_NAMES)" -keyout $(@D)/stranger.key -out $(@D)/stranger.pem 2>/dev/null
	@for name in good old; do openssl req $(DNS_KEY) -addext "$(DNS_NAMES)" -keyout $(@D)/$$name.key -out $(@D)/$$name.csr 2>/dev/null || exit 1; done
	@openssl req $(DNS_KEY) -addext "subjectAltName=DNS:other.test" -keyout $(@D)/wrong.key -out $(@D)/wrong.csr 2>/dev/null
	@$(call DNS_SIGN,good,-days 3650)
	@$(call DNS_SIGN,wrong,-days 3650)
	@$(call DNS_SIGN,old,-not_before 20200101000000Z -not_after 20210101000000Z)
	@touch $@
DNS_TESTS = quick-run/dns/https quick-run/dns/tls quick-run/dns/program quick-run/dns_service/run
$(DNS_TESTS): $(DNS_CERTS)/.ready
$(DNS_TESTS): private PRIVATE_EXTRA = --uid 0 --gid 0 --cap-add CAP_NET_BIND_SERVICE --cap-add CAP_NET_ADMIN --cap-add CAP_NET_RAW \
	--ro-bind "$(CURDIR)/$(DNS_CERTS)" /certs --ro-bind "$(CURDIR)/$(DNS_CERTS)/ca.pem" "$(realpath /etc/ssl/certs/ca-certificates.crt)"
# With the policy for the bus that is installed.
quick-run/dns_service/run: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/session" /tree --ro-bind "$(CURDIR)/tests" /tests
$(QUICK_TESTS:%=quick-run/%): quick-run/%:
	@log=build/quick/$*.log; from=$$(date +%s%3N); \
	$(PRIVATE) timeout 30 dbus-run-session -- /build/quick/$* >$$log 2>&1; code=$$?; \
	if grep -qF '[FAIL]' $$log && [ $$code = 0 ]; then code="0, but a check failed"; fi; \
	if [ "$$code" = 0 ]; then echo "PASS $* $$(($$(date +%s%3N) - from)) ms"; \
	else echo "FAIL $* exit $$code ($$log)"; tail -n 20 $$log; exit 1; fi
