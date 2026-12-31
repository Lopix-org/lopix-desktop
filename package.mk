# Packages of Lopix. See docs/packaging.md.
# make -f package.mk recipes                 source and recipes of each product
#   PRODUCTS='server celest libs'            only these; each has a release of its own
# make -f package.mk stage DESTDIR=/a/folder  all files where DISTRO has them
# make -f package.mk package-test            checks that tree
FICSH_ROOT ?= $(HOME)/Desktop/FicshScript
LOPIX_LIBS_REPO ?= ../lopix-libs
COMPOSITE_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-composite
LOPIX_SERVER_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-server
LOPIX_APPS_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-apps
LOPIX_KEYRING_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-keyring
OUT ?= build/pkg
PRODUCTS ?= server composite keyring desktop apps
DISTRO ?= arch
# Mandatory when staging Fedora (44 or 45).
FEDORA_RELEASE ?=
export FEDORA_RELEASE LOPIX_KEYRING_REPO
# Only these packages, or all.
PACKAGES ?=
FLAGS ?= -O2 --memory=fast
# Compilers at the same time.
JOBS ?= 4
export FICSH_ROOT LOPIX_LIBS_REPO COMPOSITE_REPO LOPIX_SERVER_REPO LOPIX_APPS_REPO FLAGS JOBS

# make -f package.mk bundle       one zip with everything and an installer, to try it elsewhere
LOPIX_WEB_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-web
export LOPIX_WEB_REPO

.PHONY: recipes programs stage package-test package-clean bundle
recipes:
	sh packaging/sources.sh "$(OUT)" $(PRODUCTS)
programs: recipes
	sh "$(OUT)/$$(cat "$(OUT)/current")/desktop/packaging/tree.sh" build "$(OUT)/$$(cat "$(OUT)/current")"
stage: programs
	@test -n "$(DESTDIR)" || { echo "DESTDIR is not set" >&2; exit 1; }
	sh "$(OUT)/$$(cat "$(OUT)/current")/desktop/packaging/tree.sh" stage "$(OUT)/$$(cat "$(OUT)/current")" "$(DISTRO)" "$(abspath $(DESTDIR))" $(PACKAGES)
package-test: programs
	sh tests/packaging/versions.sh
	sh tests/packaging/verify.sh "$(OUT)/$$(cat "$(OUT)/current")"
package-clean:
	rm -rf "$(OUT)"
bundle: programs
	sh "$(OUT)/$$(cat "$(OUT)/current")/desktop/packaging/bundle/make.sh" "$(OUT)/$$(cat "$(OUT)/current")" "$(OUT)/bundle"
