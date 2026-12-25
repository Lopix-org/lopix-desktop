include Makefile

# What a recording costs a game, in the sandbox, nothing on the screen. No target here
# touches a graphics card but record-card.
#   make -f record-screen.mk record-cost      a recording, half a minute
#   make -f record-screen.mk record-speed     the encoder alone, on one thread
#   make -f record-screen.mk record-shapes    src/record/va.fsc against /usr/include/va
.PHONY: record-cost record-speed record-shapes record-card
RECORD_INPUTS := $(wildcard tests/record_video/*.fsc src/record/*.fsc) record-screen.mk $(SHARED_INPUTS)
build/record-measure: $(RECORD_INPUTS) | build
	$(COMPILE) -I tests tests/record_video/measure.fsc -o $@
build/record-speed: $(RECORD_INPUTS) | build
	$(COMPILE) -I tests tests/record_video/speed.fsc -o $@

record-cost: build/lopix-recorder build/record-measure
	$(PRIVATE) timeout 90 /build/record-measure
record-speed: build/record-speed
	$(PRIVATE) timeout 90 /build/record-speed

record-shapes: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/record_video" /from
record-shapes: | build
	@$(PRIVATE) sh -c 'gcc -Wall -o /tmp/shapes /from/shapes.c && /tmp/shapes' > build/record_shapes.fsc
	@$(COMPILE) build/record_shapes.fsc -o build/record-shapes
	@$(PRIVATE) /build/record-shapes

# DANGER. A run of this on 25 December 2026 most likely hung an RX 7800 XT and took the
# computer down. Save everything first. One step in each run, in this order:
#   make -f record-screen.mk record-card RENDER_NODE=/dev/dri/renderD128 \
#       I_ACCEPT_THE_CARD_MAY_HANG=1 STEP=query
# build/record-card/steps.log has a line on the disk before everything that could hang.
RENDER_NODE ?=
STEP ?=
I_ACCEPT_THE_CARD_MAY_HANG ?=
CARD_STEPS = query convert key two server memory game cost
CARD_LOG = build/record-card/steps.log
record-card: private PRIVATE_EXTRA = --ro-bind /sys /sys --dev-bind "$(RENDER_NODE)" "$(RENDER_NODE)" --bind "$(CURDIR)/build/record-card" /log
ifeq ($(I_ACCEPT_THE_CARD_MAY_HANG)$(words $(STEP))$(filter $(STEP),$(CARD_STEPS)),11$(STEP))
record-card: build/lopix-recorder build/record-measure
	@test -c "$(RENDER_NODE)" || { echo "Name the graphics card, for example RENDER_NODE=/dev/dri/renderD128"; exit 2; }
	@mkdir -p build/record-card; touch $(CARD_LOG)
	@if tail -n 1 $(CARD_LOG) | grep -q '^  '; then echo "The run before this one did not end. Its last line:"; tail -n 1 $(CARD_LOG); fi
	@echo "$$(date '+%F %T') $(STEP) begins, $(RENDER_NODE)" >> $(CARD_LOG); sync $(CARD_LOG) build/record-card
	$(PRIVATE) timeout -k 60 90 /build/record-measure "$(RENDER_NODE)" $(STEP); code=$$?; \
	echo "$$(date '+%F %T') $(STEP) ended, exit $$code" >> $(CARD_LOG); sync $(CARD_LOG); exit $$code
else
record-card:
	@echo "This can hang the graphics card and take the computer down, as it most likely did on 25 December 2026."
	@echo "It runs only with I_ACCEPT_THE_CARD_MAY_HANG=1, RENDER_NODE=/dev/dri/... and one STEP of: $(CARD_STEPS)"
	@exit 2
endif
