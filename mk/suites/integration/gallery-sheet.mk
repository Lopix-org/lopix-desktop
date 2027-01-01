# The Reading view gallery, built from the pinned libraries. A SHEET from an
# older build shows an older widget and gives a false result either way, so SHEET
# is not read. OTHER_SHEET tests another executable, for example a packaged one,
# and the trace says so.
sheet_mode := $(or $(patsubst --memory=%,%,$(filter --memory=%,$(FLAGS))),fast)
sheet_tree := build/sheet-$(LOPIX_LIBS_REV)
pinned_sheet := $(sheet_tree)/build/$(sheet_mode)/examples/property_sheet
gallery_sheet := $(or $(OTHER_SHEET),$(pinned_sheet))
sheet_note = $(if $(OTHER_SHEET),NOT the pinned libraries: $(OTHER_SHEET),libs=$(LOPIX_LIBS_REV))
$(if $(SHEET),$(info SHEET is ignored. The gallery is built from libraries $(LOPIX_LIBS_REV)))

# FLAGS can change without a file changing. The stamp's name holds them.
sheet_stamp := $(sheet_tree)/flags-$(shell echo '$(FLAGS) $(FICSHC)' | cksum | tr ' ' -)
$(sheet_tree)/.ready: dependencies.lock | build
	rm -rf $(sheet_tree)
	mkdir -p $(sheet_tree)
	git -C $(LOPIX_LIBS_REPO) archive --format=tar $(LOPIX_LIBS_REV) >$(sheet_tree).tar
	tar -C $(sheet_tree) -xf $(sheet_tree).tar
	touch $@
$(sheet_stamp): $(sheet_tree)/.ready
	rm -f $(sheet_tree)/flags-*
	touch $@
$(pinned_sheet): $(sheet_stamp)
	+$(MAKE) -B -C $(sheet_tree) -f sheet-demo.mk sheet-demo MEMORY=$(sheet_mode) FLAGS='$(FLAGS)' FICSH_ROOT='$(FICSH_ROOT)' SHEET=
	test -x $@
