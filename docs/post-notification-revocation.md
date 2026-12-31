# Removing post alerts on iOS

Rails uses the notification UUID as the visible alert's APNs collapse ID. Use
the delivered request identifier to match alerts. Verify this mapping on an
iPhone with remote alerts. Local test notifications can use other IDs.

## Background cleanup

After revocation commits, Rails sends each registered iOS device for the
recipient a background push with priority 5. The JSON body looks like this.

```json
{
  "aps": { "content-available": 1 },
  "revoked_notification_ids": ["ce846dcb-c631-4309-90d7-348dceb66e49"]
}
```

Each batch contains at most 100 UUIDs (under 4096 bytes). It has no alert,
badge, sound or collapse ID. Batches are independent and may arrive more than
once. Remove only matching delivered requests. APNs may coalesce, delay or drop
background updates, and a visible alert may arrive after cleanup.

## Launch and foreground cleanup

The native shell advertises the `delivered-notifications` Hotwire Native bridge
component. It provides two events, both usable on iOS or Android.

| Event    | Web sends               | Native behavior                                                                                                             |
| -------- | ----------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| `list`   | `{}`                    | Reply once with `{"identifiers":["…"]}` containing the device's currently delivered identifiers, or an empty array if none. |
| `remove` | `{"identifiers":["…"]}` | Remove only the matching delivered requests in bulk. Ignore missing identifiers. No reply is required.                      |

On initial display and each foreground resume, the authenticated native page
uses `page-visibility:visible` to request a list. The page filters out non-UUIDs
and skips submission when none remain. The Rails form posts batches of up to 100
identifiers to `POST /account/notifications/reconcile` using the current session
cookie and form authenticity token. The body is multipart FormData with one
`notification_ids[]` field per identifier. The request sets
`Accept: application/json`.

A successful request returns HTTP 200 and a JSON array under
`revoked_notification_ids`, including when the array is empty.

```json
{ "revoked_notification_ids": ["ce846dcb-c631-4309-90d7-348dceb66e49"] }
```

Only submitted revoked post IDs belonging to the signed-in user are returned.
UUIDs are lowercase in responses. Match by UUID and remove using the original
request identifiers in the bridge's `remove` event. Leave all other alerts
alone. The native silent push handler removes the supplied IDs directly even
when no webpage is running. Unknown IDs and non-UUIDs are ignored. Missing or
non-array input and batches over 100 return HTTP 400. An unauthenticated request
returns HTTP 401. On failure leave the alerts in place and retry on the next
activation. Each device reconciles independently. There is no cursor or
acknowledgement.

Revocation survives post deletion and restored access. Muting and withdrawing a
notification selection alone leave delivered alerts in place. Clearing the badge
is a separate operation. Removal cannot undo a snippet already seen.
