FLAGS ?= -O2 --memory=fast
FEATURE_SUITES_LOG ?= build/feature-suites
PYTHON ?= python3
.PHONY: feature-suites
feature-suites:
	@$(PYTHON) tools/feature-suites.py --root "$(CURDIR)" --log-dir "$(abspath $(FEATURE_SUITES_LOG))" --flags "$(FLAGS)" --jobs 16
