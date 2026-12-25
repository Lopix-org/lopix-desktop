include notifications.mk

STATUS_QA_SOURCES = $(wildcard tests/status_qa/*.fsc) status-qa.mk
STATUS_QA_GALLERY = build/status-qa
STATUS_QA_DEPS = build/lopix-session build/lopix-wm build/lopix-shell \
	build/lopix-notifications build/status-qa-menu-app build/status-qa-test

build/status-qa-menu-app: tests/status_qa/menu_app.fsc tests/status_qa/x11.fsc \
	$(SHARED_INPUTS) $(NOTIFICATION_INPUTS) | build
	$(COMPILE) -I tests --check tests/status_qa/menu_app.fsc
	$(COMPILE) -I tests tests/status_qa/menu_app.fsc -o $@

build/status-qa-test: tests/status_qa/run.fsc tests/status_qa/x11.fsc \
	$(SHARED_INPUTS) $(NOTIFICATION_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: status-qa status-qa-check status-qa-plain status-qa-composite

status-qa-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/status_qa/x11.fsc
	$(COMPILE) -I tests --check tests/status_qa/menu_app.fsc
	$(COMPILE) -I tests --check tests/status_qa/run.fsc

# PICTURES=1 keeps a picture of every step in build/status-qa.
STATUS_QA_CASES := status-qa-plain status-qa-composite
status-qa: $(STATUS_QA_CASES)
$(STATUS_QA_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(STATUS_QA_GALLERY)/$(patsubst status-qa-%,%,$@)" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite $(if $(PICTURES),--setenv PICTURES 1)
$(STATUS_QA_CASES): status-qa-%: status-qa-check $(STATUS_QA_DEPS)
	mkdir -p $(STATUS_QA_GALLERY)/$*
	$(PRIVATE) timeout 60 dbus-run-session -- /build/status-qa-test $*
