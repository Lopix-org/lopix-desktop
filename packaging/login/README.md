# Lopix Keyring with SDDM

On Arch and CachyOS, the `lopix-keyring-login` package adds login integration
for SDDM. The desktop runs without it. This feature is experimental. Use a
disposable local account and sample passwords only.

## Set up automatic unlock

1. Sign in to **Lopix Desktop** with a password on the primary seat (`seat0`).
2. In **Settings → System → Privacy**, check **Active provider**. An
   existing Secret Service provider takes priority and keeps its own data.
3. If Lopix Keyring is active, choose **Set up** to create a keyring using
   the test account’s password. Leave **Unlock Lopix Keyring at login** on.
4. Sign out and sign back in with the password. Check **Active provider**
   again. If the keyring is still locked, choose **Unlock**.

The login integration expects the packaged session launcher, a local user
with UID 1000–59999, a home under `/home` named after the user, default XDG
paths and a working user bus. Automatic sign-in skips password unlock.
Changing your account password leaves the keyring passphrase unchanged.
Unlock with the previous passphrase before changing it.

## Switch to manual unlock

Turn off **Unlock Lopix Keyring at login** in Privacy. This affects your
account only.

The login package adds optional PAM hooks to a recognized stock SDDM
password policy. It leaves customized policies alone. Administrators can
remove the hooks from an unchanged enrolled policy with
`/usr/lib/lopix/keyring-enroll remove sddm` as root. To restore them, use
`/usr/lib/lopix/keyring-enroll install sddm`. Review local policy changes
and any `.pacnew` files before upgrading SDDM.
