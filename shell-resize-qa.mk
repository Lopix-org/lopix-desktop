include Makefile

RESIZE_COMPOSITE := resize-qa-composite resize-qa-early resize-qa-immediate resize-qa-painted
RESIZE_CASES := resize-qa resize-qa-negative $(RESIZE_COMPOSITE)
.PHONY: $(RESIZE_CASES)
RESIZE_GALLERY ?= $(CURDIR)/build/resize-qa
$(RESIZE_CASES): build/lopix-shell build/lopix-wm build/shell-test build/lopix-settings
	mkdir -p "$(RESIZE_GALLERY)/$@"
	$(PRIVATE) timeout 60 dbus-run-session -- /build/shell-test $(if $(filter $(RESIZE_COMPOSITE),$@),composite,resize)
$(RESIZE_CASES): PRIVATE_EXTRA = --bind "$(RESIZE_GALLERY)/$@" /gallery --setenv LOPIX_RESIZE_CONTROLS 1
$(RESIZE_COMPOSITE): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
resize-qa-negative: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_WRONG_TARGET 1
resize-qa-early: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_EARLY 1
resize-qa-immediate: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_IMMEDIATE 1
resize-qa-painted: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_PAINTED 1
