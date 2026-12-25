include Makefile

# What a recording costs a game, and what the server answers about its pictures.
# Half a minute each, only in the sandbox, nothing on the screen.
#   make -f record-screen.mk record-cost            without a graphics card
#   make -f record-screen.mk record-card RENDER_NODE=/dev/dri/renderD128
# record-card also checks the colors of what the card has encoded, with FFmpeg.
.PHONY: record-cost record-card
RENDER_NODE ?=
build/record-measure: $(wildcard tests/record_video/*.fsc) record-screen.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests tests/record_video/measure.fsc -o $@

record-cost: build/lopix-recorder build/record-measure
	$(PRIVATE) timeout 90 /build/record-measure

record-card: private PRIVATE_EXTRA = --ro-bind /sys /sys --dev-bind "$(RENDER_NODE)" "$(RENDER_NODE)"
record-card: build/lopix-recorder build/record-measure
	@test -n "$(RENDER_NODE)" || { echo "Name the graphics card, for example RENDER_NODE=/dev/dri/renderD128"; exit 2; }
	$(PRIVATE) timeout 90 /build/record-measure "$(RENDER_NODE)"
