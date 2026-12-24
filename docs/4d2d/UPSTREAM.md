# Upstream

| | |
|---|---|
| simplex-chat | v7.1.10, `3d1abbbb916dc742f3fec82fe2901d813be73a40` |
| simplexmq | `30d3edf0e272c2da0af64f83dce9b7d53a5f1eb2`, pinned in `cabal.project`, not modified |

The first commit after the initial one is the upstream tree without the files listed in its message: the website, the blog and the proprietary artwork.

## Changes

- Preset servers: 4D2D's own, from `4d2d/servers.conf`, in place of those of SimpleX Chat Ltd and Flux.
- Name, texts, colors, icons, app identifiers.
- About screen with open-source credits.
- Removed from the apps: crowdfunding, the sale of badges, contact with the SimpleX Chat team, upstream's news.
- The desktop updater looks for releases in this repository.
- Invite codes on Android and desktop, see [INVITE_CODES.md](./INVITE_CODES.md): `src/Simplex/Chat/InviteCode.hs`, two commands and the table `invite_codes`.
- Read receipts in direct chats on Android and desktop, see [READ_RECEIPTS.md](./READ_RECEIPTS.md): the preference `readReceipts` and the message `x.msg.read`.
- A shorter sign-up on Android and desktop: a name, and the conditions on the same screen. The passphrase, notifications and server operators are only in the settings.
- Default call relay: 4D2D's own, in place of `turn.simplex.im`.

The protocol and the encryption are not changed: `simplexmq` is used as it is, and the changes in `src/` are limited to the preset servers, the texts, the invite codes and the read receipts. A database of 4D2D has one more table than that of SimpleX Chat.

## Merging a new version

1. `git remote add upstream https://github.com/simplex-chat/simplex-chat` and fetch the tag. The import has no shared history with upstream: apply `git diff <old tag> <new tag>` with `git apply --3way`.
2. Leave out new images: they are not under the AGPL.
3. Run `scripts/4d2d/rebrand-strings.py` and `scripts/4d2d/generate-assets.py`.
4. Search for new links to `simplex.chat`, `simplex.im` and `github.com/simplex-chat`.
5. Run the tests, see [VALIDATION.md](./VALIDATION.md).

Install security updates promptly: the app uses the same code as upstream, so a published vulnerability applies to it too.
