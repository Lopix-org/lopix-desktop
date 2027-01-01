FICSH_ROOT ?= $(HOME)/Desktop/FicshScript
FICSHC ?= $(if $(wildcard $(FICSH_ROOT)/build/ficshc),$(FICSH_ROOT)/build/ficshc,ficshc)
SERVER ?= ../lopix-server/build/lopix-server
FLAGS ?= -O2 --memory=fast
include dependencies.lock
LOPIX_LIBS_REPO ?= ../lopix-libs
CRYPTO_ABI ?= 3
ifneq ($(CRYPTO_ABI),3)
ifneq ($(CRYPTO_ABI),4)
$(error Choose CRYPTO_ABI=3 or CRYPTO_ABI=4)
endif
endif
PINNED_LIBS := build/lopix-libs-$(LOPIX_LIBS_REV)$(if $(filter 4,$(CRYPTO_ABI)),-crypto4)
LOPIX_LIBS ?= $(PINNED_LIBS)
# A desktop portal for tests, beside the client that it checks.
PORTAL_FIXTURE = $(LOPIX_LIBS)/tests/portal_client/fixture.fsc
COMPILE = $(FICSHC) -I src -I $(LOPIX_LIBS)/src -I $(FICSH_ROOT) $(FLAGS) --mem-warnings-as-errors --mem-strict-static -Wmem-unchecked-alloc

build:
	mkdir -p $@

ifeq ($(LOPIX_LIBS),$(PINNED_LIBS))
LIB_INPUTS := $(PINNED_LIBS)/.ready
$(LIB_INPUTS): dependencies.lock | build
	mkdir -p $(PINNED_LIBS)
	git -C $(LOPIX_LIBS_REPO) archive --format=tar $(LOPIX_LIBS_REV) src LICENSE NOTICE tests/portal_client > $(PINNED_LIBS)/src.tar
	tar -C $(PINNED_LIBS) -xf $(PINNED_LIBS)/src.tar
ifeq ($(CRYPTO_ABI),4)
	sed -i 's/^extern "libcrypto\.so\.3"/extern "libcrypto.so.4"/' $(PINNED_LIBS)/src/lopix/service/secret_*.fsc
endif
	touch $@
# Desktop executables have stable names. Invalidate those consumers when
# switching back to a previously extracted copy with older timestamps.
ABI_STAMP := build/.keyring-crypto$(CRYPTO_ABI)
$(ABI_STAMP): | build
	rm -f build/.keyring-crypto3 build/.keyring-crypto4
	touch $@
LIB_INPUTS += $(ABI_STAMP)
else
LIB_INPUTS := $(wildcard $(LOPIX_LIBS)/src/lopix/*/*.fsc)
endif

# A different compiler, library tree or flag set must invalidate old programs
# even when switching back to one that was extracted earlier.
BUILD_STAMP ?= build/.compile
.PHONY: FORCE
$(BUILD_STAMP): FORCE | build
	@set -e; tmp=$@.$$$$; trap 'rm -f "$$tmp"' EXIT; \
	printf '%s\n' "$(COMPILE)" "LOPIX_FICSHC=$(LOPIX_FICSHC)" "CRYPTO_ABI=$(CRYPTO_ABI)" >"$$tmp"; \
	cmp -s "$$tmp" $@ || mv -f "$$tmp" $@

LIB_INPUTS += $(BUILD_STAMP) $(wildcard $(FICSHC) $(LOPIX_FICSHC))
SHARED_INPUTS := $(wildcard src/shared/*.fsc) $(LIB_INPUTS) Makefile dependencies.lock mk/common/compiler.mk
