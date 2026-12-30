# Using Lopix Desktop

Choose **Lopix Desktop** at the login screen. If you’re running the demo,
click inside its window first. The demo keeps changes only until you close it.

## Find an app or setting

Press **F4** or click the **L** on the taskbar to open Start. Type a name
and press **Enter**. Try searching for **large text** to go straight to
the control in Settings. Within Settings, **Ctrl+F** starts a new search.

Use **Apply** to save a preview or **Discard** to return to your saved
choices. When Settings asks about unsaved changes, **Cancel** keeps you
on the current page with your edits intact.

## Give each task its own space

Drag a window by its title bar to an edge for half the screen or a corner
for a quarter. Release it when the outline looks right. Drag the title
back toward the center to restore the floating window.

To put a window on another desktop, open Start, search for **workspaces**
and choose **Add…**. Name your new desktop and press **Enter**. You stay
on the original desktop. Right-click a window’s taskbar button, choose
**Move to desktop** and pick the new name. Click the desktop number on
the taskbar to follow it. Choose **All desktops** to keep a window visible
as you switch.

| Action | Default keys |
| --- | --- |
| Cycle through windows | Alt+Tab, or Alt+Shift+Tab to go back |
| Snap the active window | Super+Arrow, then release Super |
| Restore a floating window | Super+Home |
| Switch desktops | Ctrl+Super+Left or Right |
| Move a window to the next desktop | Super+Shift+Right |
| Show the desktop | Super+D |

Super is usually the key with a Windows logo. Search for **shortcuts**
in Start to review your bindings. In the demo, your usual desktop may
handle some shortcuts first.

## Make the taskbar yours

Right-click an empty spot on the taskbar and choose **Edit taskbar…**.
Drag the clock to a new spot, click an item to see its options or choose
**Add taskbar** to put another panel along a different edge. Use **Ctrl+Z**
to undo a change. Choose **Done** to save the layout.

With a keyboard, press **Tab** to reach the widget list. Select a widget
and press **Enter** to add it to the taskbar or **Ctrl+Enter** to place it
on the desktop. To get the original layout back, choose **Start from a
layout** and then **Classic**.

### Add a script widget

In an installed session, an executable in `~/.config/lopix/widgets/` can
supply a widget. Its first line of output appears on the panel. Click the
widget to read the remaining lines. Scripts run with your account’s
permissions, so review them before enabling them.

For a simple example, read `/usr/share/doc/lopix-desktop/widgets/note.sh`.
Copy it to your widgets directory, make the copy executable and choose
**Add widget → Note** from the taskbar menu. Edit `note.txt` in that
directory to change the message.

## Check where passwords are saved

Open **Settings → System → Privacy** and look at **Active provider**.
A standard installation starts Lopix Keyring by default when no other
Secret Service provider is running or available on demand. Switching
providers leaves saved passwords with the original provider.

**Lopix Keyring is experimental. Use a test account and sample data only.**
For manual unlock, turn off **Unlock Lopix Keyring at login** and apply
the change. To disable Lopix Keyring, turn off **Use Lopix Keyring at next
login**. Changing your account password leaves the keyring passphrase
unchanged.
You’ll need the previous passphrase to unlock it and set a new one.

## Recover a desktop that fails to start

Choose **Lopix (safe mode)** at the login screen. This starts a simple
layout without your startup apps or custom widgets. In Settings, use
**Put back** under **Last settings that worked** if a saved copy is available.
To reset only one part, such as the taskbar, choose **Use defaults** for
that part. Sign out and choose **Lopix Desktop** to try the repaired setup.
