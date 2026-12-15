# 3. Preserve historical post audiences by default

Date: 2026-11-20

## Status

Accepted

## Decision

At cutover, assign existing keys to their world’s `existing friends` type. For
each historical post, add current key holders with the matching legacy post-type
grant to the individual inclusion list. Leave its key type selection empty and
preserve its individual exclusions. This preserves access for current friends.
People who first receive a key after cutover gain historical access when the
owner adds them individually or selects their key type.

Pending and accepted invitations carry over with their world’s
`existing friends` type. Pending invitations remain redeemable through their
invitation page. Accepted invitations keep their existing keys. Old signed key
links expire independently.

On the owner's first visit to each affected world after cutover, an introductory
dialog opens and keeps opening on later visits until they save it. Owners can
reclassify friends' keys there while preserving their access. Past audiences
stay in place by default. The owner can opt to share posts created before
cutover with every key type the world has at confirmation. Preserve existing
individual exclusions and add an exclusion for each current key holder outside
the post's audience before the review reclassifies keys. Clear individual
inclusions since the selected types now grant access to those current friends.
Future holders of the selected types get access subject to the exclusions. Key
types created later need to be added separately. Owners must save the review for
a world before publishing or editing posts, reclassifying friends' keys outside
the walkthrough, generating new key links, or sending or editing invitations.
During review, friends can still read posts their keys grant and redeem existing
invitations. Owners can still manage the world's key types from the walkthrough.

When reclassifying a friend's key, the owner can retain access to already
published posts via person-specific inclusions. A friend must hold a current key
for individual access to apply. Revoking a key leaves both lists intact. A later
edit that saves the post removes individual exceptions for anyone without a
current key, even if the edit only changes the post body. If a friend rejoins
before the edit, their saved exceptions apply again. Account deletion clears
both lists. Exclusions take precedence over inclusions.
