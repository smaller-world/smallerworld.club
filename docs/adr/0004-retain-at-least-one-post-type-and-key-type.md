# 4. Every world retains at least one post type and one key type

Date: 2026-12-17

## Status

Accepted

## Context

Every post needs a post type. Every key and invitation needs a key type. If
owners could delete the last of either kind, they would have to create a
replacement before they could publish a post or invite a friend again.

## Decision

A world starts with at least one post type and one key type. Owners cannot
delete the last of either kind, even if nothing uses it. Deleting the world
itself removes its remaining types.

## Consequences

- The composer and invitation forms can rely on having at least one type to
  offer. Friends can still choose zero subscriptions when accepting a key.
- Owners can rename the last type or create a replacement before deleting it. A
  key type must also have no active keys or pending invitations before an owner
  can delete it.
- Concurrent deletions must preserve both minimums. If two requests try to
  delete the only two types of the same kind, at most one can succeed.
