# Read receipts

The two ticks of a sent message turn blue when the contact has read it. Read receipts are only in direct chats, off by default, and on only while both contacts allow them, see the [user guide](../guide/send-messages.md#how-to-see-when-messages-are-read).

## How it works

- `readReceipts` is one more chat preference, `{"allow": "no"}` by default. It is sent in the profile, as the other preferences are, and the offer and "Accept" are those of disappearing messages. `always` has the same effect as `yes`: receipts are never sent in one direction only.
- When messages are marked as read and the preference is on for both, the app sends `x.msg.read` with the IDs of these messages, `{"msgIds": [...]}`, up to 200 in one message. It is encrypted as any other message, has no notification and creates no item in the chat.
- The app that receives it changes the status of its sent messages to `snd_read`. In the JSON API it is `sndRcvd` with the optional field `itemRead`, so that a linked device with an older version shows it as delivered.
- "Mark all as read" of a whole profile sends no receipts.

Other apps of the SimpleX network ignore the preference, so in chats with them it stays off, and `x.msg.read` is never sent.

## Threat model

| Who | Can | Cannot |
|---|---|---|
| The contact, after you accepted | see when you read each message while you are connected, and so when you use the app | get receipts without your consent, or for messages read before it |
| A contact with a modified app | report messages as read that were not read, or not report those that were | change the status of messages in other chats, or of messages that failed to send or failed the integrity check |
| The operator of the message server | see one more message from you to the contact soon after you read, and guess that it is a receipt from its time: messages have the same size | read it, or see which messages it is about |

The receipt has no time of reading. The time when it arrives shows it.
