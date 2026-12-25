# Key verification: trust boundaries and remaining acceptance

## Implemented contract

- Own fingerprint and QR are derived from the locally unlocked P-256 private scalar (`Q = d * G`), not server-reported fingerprints or the private JWK's claimed public coordinates. Locking the session removes the displayed own QR immediately.
- Colleague fingerprints are computed locally from canonical, on-curve P-256 public JWKs. Missing, non-canonical and off-curve keys cannot be marked verified. A reported fingerprint mismatch is diagnostic, never a trust anchor.
- Fingerprints retain the server interop contract: the first 128 bits of SHA-256 over `crv|x|y`, four groups of eight hexadecimal digits (35 display characters including spaces).
- Verification decisions are scoped by login account, exact server URL and colleague ID. Unscoped legacy decisions are discarded rather than inherited by whichever account logs in next.
- Storage operations are serialized and reload current persisted data before updating it, preventing overlapping stores from losing other accounts' decisions or resurrecting revoked decisions within this app isolate.
- Account/API changes clear visible trust state. Late loading, scanning and persistence callbacks do not update another account's sheet.
- A changed colleague key requires a new out-of-band comparison; marking it verified records the currently computed fingerprint. A QR match must identify exactly one colleague.
- `RecipientChecker` remembers the first key seen per colleague (`SeenKeysStore`, scoped by account and server). A different key, a new reader in a station or group chat, or a server-reported own key that does not match the unlocked one stops encryption until the user decides; a previously confirmed key needs a new confirmation.
- The account ID comes from the server. If this device already knows the own key under another account ID for the same server, sending stops; otherwise a changed ID would reset every remembered and confirmed number. Only people with a valid key count as known readers, so a key set up later is a new reader. Private chats state when the safety number has not been compared yet. An old passphrase that breaks today's rules is named after unlocking.
- New passphrases need 14 characters and must not be common or contain the user's name; a suggestion uses six words out of 2048 (66 bits). Changing the passphrase re-wraps the same private key on the device.
- The key that wraps the private key comes from the passphrase via `argon2id-m65536-t3-p4` (server ADR-0006). PBKDF2-SHA-256 with 600,000 rounds remains for servers up to 0.29 and for reading older envelopes. Unlocking with the passphrase replaces a PBKDF2 envelope in the background after a test opening; it keeps the random salt, so the salt still changes only with the passphrase. The app never computes with an unknown scheme name and asks for an update instead. Biometric unlock changes nothing.
- A valid public key is not proof of its owner's identity. Compare fingerprints via an independently trusted channel or in person. The backend remains untrusted for key ownership.

## Reproducibility

All Flutter workflows use Flutter 3.47.8. `pub get --enforce-lockfile`, localization generation, analysis and the complete test suite must pass without changing the committed lockfile. Native Android/iOS build and dependency-security workflows remain required CI evidence; no store workflow is invoked by this change.

## Not claimed

- Real-device camera permission/scanning, cross-device QR readability and secure-storage upgrade acceptance are still external acceptance tasks; widget tests do not replace them.
- The web client shows the same number and QR code and remembers keys in browser storage, but its code is delivered by the server. A server that changes that code can bypass the check there. See ADR-0004 in the server repository.
- The first key seen is trusted until people compare numbers. Messages carry no sender signature, so a malicious server could insert messages under another name.
- This is not an independent cryptographic audit or a claim of constant-time private-scalar arithmetic. No change to the message encryption protocol is claimed.
- An ignored update compares the offered version, and an update dialog without a usable download target is dismissible. Launch failure/retry UX remains follow-up work.
