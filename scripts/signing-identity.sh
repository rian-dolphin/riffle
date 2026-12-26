#!/bin/sh
# Prints instructions for a local self-signed code-signing certificate. It changes nothing:
# you do the steps yourself in Keychain Access. With a stable identity, macOS keeps the
# Accessibility and Screen Recording grants across rebuilds; ad hoc signing does not.
set -eu

name=${1:-AltTab Blood Local Signing}

cat <<EOF_TEXT
Create a local code-signing certificate named "$name"

1. Open Keychain Access (Spotlight, or /System/Applications/Utilities/Keychain Access.app).
2. Menu: Keychain Access > Certificate Assistant > Create a Certificate...
3. Fill in:
     Name:                 $name
     Identity Type:        Self Signed Root
     Certificate Type:     Code Signing
   Leave Keychain as "login" and leave "Let me override defaults" unticked. Click Create,
   then Done. Keychain Access may ask for your login password.
4. In the "login" keychain, open "Certificates" (or "My Certificates") and double-click
   "$name". Expand "Trust" and set "When using this certificate" to "Always Trust".
   Close the window and enter your password when asked.
5. Check it is listed (read-only):
     security find-identity -v -p codesigning
   The output should include a line ending in "$name".
6. Build with it:
     SIGN_IDENTITY="$name" scripts/bundle.sh
   Grant Accessibility and Screen Recording once for the first build signed this way.
   Later rebuilds with the same identity keep those grants.

Notes
- The private key stays in your login keychain. Do not export or share it.
- To remove the certificate, delete it in Keychain Access. Apps signed with it then
  fail verification and macOS treats them as new apps.
- Switching from ad hoc to a named identity counts as a new app: grant the permissions again once.
EOF_TEXT
