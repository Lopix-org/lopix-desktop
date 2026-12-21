include Makefile
DOCUMENTS := tests/settings_document_references
MEASURE := -f $(DOCUMENTS)/measure.mk

.NOTPARALLEL: settings-document-references
.PHONY: settings-document-references document-replay settings-document-references-check
settings-document-references: document-replay

document-replay:
	$(MAKE) -f settings-workspace-host.mk $(MEASURE) workspace-host-graphite-48-100-plain workspace-host-silver-36-125-cm
	$(MAKE) -f settings-handlers-host.mk $(MEASURE) handlers-host-graphite-48-100-plain handlers-host-silver-36-125-cm
	$(MAKE) -f settings-bindings-host.mk $(MEASURE) bindings-host-graphite-48-100-plain bindings-host-silver-36-125-cm
	$(MAKE) -f settings-taskbar-host.mk $(MEASURE) taskbarhost-graphite-48-100-plain taskbarhost-silver-36-125-cm
	$(MAKE) -f settings-native-access.mk $(MEASURE) native-access-graphite native-access-silver-cm

settings-document-references settings-document-references-check: private PRIVATE_EXTRA = \
	--ro-bind "$(CURDIR)/$(DOCUMENTS)" /documents
settings-document-references settings-document-references-check: build/settings-document-check
	$(PRIVATE) /build/settings-document-check
	$(PRIVATE) env -C /documents sha256sum --strict --check manifests.sha256
	$(PRIVATE) env -C /documents/approved sha256sum --strict --check /documents/approved.sha256

build/settings-document-check: $(DOCUMENTS)/check.fsc $(SHARED_INPUTS) settings-document-references.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
