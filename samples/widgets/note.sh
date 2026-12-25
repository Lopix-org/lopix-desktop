#!/bin/sh
# The file note.txt in this folder. Its first line is on the taskbar, all of it is in the
# box, and a click on a line opens it to write in.
# lopix name: Note
# lopix runs: every 10 seconds
# lopix icon: edit
# lopix click: xdg-open note.txt

[ -e note.txt ] || echo "Write something here" > note.txt
cat note.txt
