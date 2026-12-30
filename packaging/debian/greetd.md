# Lopix Keyring with greetd

On Debian 13 amd64, the recommended `lopix-keyring-login` package supports
password sign-in through greetd. This feature is experimental. Use a
disposable local account and sample passwords only.

## Check the session

Use the packaged Lopix launcher on `seat0`, virtual terminal 1, with the
standard Debian PAM configuration, `pam_unix`, `pam_systemd` and a working
user bus. The account needs a UID from 1000 to 59999, a home under `/home`
named after the user and the default XDG paths.

In **Settings → System → Privacy**, check **Active provider**. If another
Secret Service provider is available, Lopix leaves it in charge. If Lopix
Keyring is active, choose **Set up** and use the test account’s password
as the passphrase. With **Unlock Lopix Keyring at login** enabled, sign
out and sign in again with that password.

## If the keyring stays locked

Choose **Unlock** in Privacy. Passwordless sign-in and screen unlock skip
the login step. Changing your account password leaves the keyring passphrase
unchanged. Open the keyring with the old passphrase to change it.

Turn off **Unlock Lopix Keyring at login** to use manual unlock. The
package registers a greetd-specific profile through `pam-auth-update`
and leaves `/etc/pam.d/greetd` intact. Administrators can deselect the
profile in `pam-auth-update` or remove `lopix-keyring-login` to unregister it.
