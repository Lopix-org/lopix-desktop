include Makefile

QUICK_PUBLIC_QA_INPUTS = tests/quick_public_qa/run.fsc $(SHARED_INPUTS) quick-public-qa.mk \
	$(wildcard tests/integration/*.fsc)

build/quick-public-qa-test: $(QUICK_PUBLIC_QA_INPUTS) | build
	$(COMPILE) -I tests tests/quick_public_qa/run.fsc -o $@

QUICK_PUBLIC_QA_BINS = build/quick-public-qa-test build/lopix-shell build/lopix-session \
	build/lopix-wm build/lopix-settings

.PHONY: quick-public-qa-check quick-public-qa-controls quick-public-qa-ordinary-plain \
	quick-public-qa-ordinary-cm quick-public-qa-compact-plain quick-public-qa-compact-cm \
	quick-public-qa-plain quick-public-qa-composite quick-public-qa quick-public-qa-test \
	quick-input-check quick-input-ordinary-plain quick-input-ordinary-cm \
	quick-input-compact-plain quick-input-compact-cm quick-input-plain \
	quick-input-composite quick-input quick-input-test

quick-public-qa-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/quick_public_qa/run.fsc

quick-public-qa-controls: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/controls" /gallery
quick-public-qa-controls: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/controls
	$(PRIVATE) timeout 90 dbus-run-session -- /build/quick-public-qa-test controls

quick-public-qa-ordinary-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/ordinary-plain" /gallery
quick-public-qa-ordinary-plain: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/ordinary-plain
	$(PRIVATE) timeout 300 dbus-run-session -- /build/quick-public-qa-test ordinary

quick-public-qa-ordinary-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/ordinary-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-public-qa-ordinary-cm: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/ordinary-cm
	$(PRIVATE) timeout 300 dbus-run-session -- /build/quick-public-qa-test ordinary

quick-public-qa-compact-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/compact-plain" /gallery
quick-public-qa-compact-plain: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/compact-plain
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-public-qa-test compact

quick-public-qa-compact-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/compact-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-public-qa-compact-cm: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/compact-cm
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-public-qa-test compact

quick-public-qa-plain: quick-public-qa-controls quick-public-qa-ordinary-plain quick-public-qa-compact-plain
quick-public-qa-composite: quick-public-qa-ordinary-cm quick-public-qa-compact-cm
quick-public-qa: quick-public-qa-check quick-public-qa-plain quick-public-qa-composite
quick-public-qa-test: quick-public-qa

quick-input-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/quick_public_qa/run.fsc

quick-input-ordinary-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/quick-input-ordinary-plain" /gallery
quick-input-ordinary-plain: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/quick-input-ordinary-plain
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-public-qa-test input

quick-input-ordinary-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/quick-input-ordinary-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-input-ordinary-cm: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/quick-input-ordinary-cm
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-public-qa-test input

quick-input-compact-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/quick-input-compact-plain" /gallery
quick-input-compact-plain: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/quick-input-compact-plain
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-public-qa-test input-compact

quick-input-compact-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-public-qa-gallery/quick-input-compact-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-input-compact-cm: $(QUICK_PUBLIC_QA_BINS)
	mkdir -p build/quick-public-qa-gallery/quick-input-compact-cm
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-public-qa-test input-compact

quick-input-plain: quick-input-ordinary-plain quick-input-compact-plain
quick-input-composite: quick-input-ordinary-cm quick-input-compact-cm
quick-input: quick-input-check quick-input-plain quick-input-composite
quick-input-test: quick-input
