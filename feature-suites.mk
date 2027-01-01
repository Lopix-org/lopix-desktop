ifndef FEATURE_SUITES_INCLUDED
FEATURE_SUITES_INCLUDED := 1
FLAGS ?= -O2 --memory=fast
FEATURE_SUITES_LOG ?= build/feature-suites
PYTHON ?= python3
.PHONY: feature-suites
feature-suites:
	@$(PYTHON) tools/feature-suites.py --root "$(CURDIR)" --log-dir "$(abspath $(FEATURE_SUITES_LOG))" --flags="$(FLAGS)" --jobs 16

# No running session, display, or compiler needed.
.PHONY: build-system-test
build-system-test:
	$(PYTHON) tests/build/suites.py
	$(PYTHON) tests/build/incremental.py
endif
