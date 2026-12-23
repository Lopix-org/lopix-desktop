# versioned, independently installable packages.
# Standalone: use `make -f package.mk package` / `package-test`.
# Does not modify Makefile, dependencies.lock, src/, or sibling repos.
# Builds strictly from fresh `git archive` exports under OUT/STAGE.

FICSH_ROOT ?= $(HOME)/Desktop/FicshScript
FICSHC ?= $(if $(wildcard $(FICSH_ROOT)/build/ficshc),$(FICSH_ROOT)/build/ficshc,ficshc)
LOPIX_LIBS_REPO ?= ../lopix-libs
COMPOSITE_REPO ?= ../lopix-composite
SERVER ?= ../lopix-server/build/lopix-server
DESKTOP_REPO ?= $(CURDIR)
OUT ?= build/pkg
STAGE ?= $(OUT)/stage
FLAGS ?= -O2 --memory=fast

# Accept FLAGS=fast|strict|full as well as raw compiler flags.
ifeq ($(FLAGS),fast)
FLAGS := -O2 --memory=fast
endif
ifeq ($(FLAGS),strict)
FLAGS := -O2 --memory=strict
endif
ifeq ($(FLAGS),full)
FLAGS := -O2 --memory=full --no-proof-elision -g1
endif

.PHONY: package package-test package-clean

package:
	OUT="$(abspath $(OUT))" STAGE="$(abspath $(STAGE))" \
	FICSH_ROOT="$(FICSH_ROOT)" FICSHC="$(FICSHC)" \
	LOPIX_LIBS_REPO="$(LOPIX_LIBS_REPO)" COMPOSITE_REPO="$(COMPOSITE_REPO)" \
	DESKTOP_REPO="$(DESKTOP_REPO)" DESKTOP_REV="$(DESKTOP_REV)" \
	FLAGS="$(FLAGS)" \
	./tools/package.sh

package-test: package
	OUT="$(abspath $(OUT))" SERVER="$(SERVER)" FLAGS="$(FLAGS)" \
	FICSH_ROOT="$(FICSH_ROOT)" FICSHC="$(FICSHC)" \
	DESKTOP_REPO="$(abspath $(DESKTOP_REPO))" \
	./tests/packaging/verify.sh

package-clean:
	rm -rf "$(OUT)"
