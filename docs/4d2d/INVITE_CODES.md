# Invite codes

A code of 8 letters and digits, such as `K7QF-2MXD`, in place of a one-time link. Users see it as "Invite someone" and "I have a code", see the [user guide](../guide/making-connections.md#invite-codes).

## How it works

1. The app of the person who invites creates a usual one-time link. It is not changed: it has the keys for the end-to-end encryption, and only one person can use it.
2. The app generates a random code: 8 of 32 symbols, 40 bits. It derives a key from the code with scrypt (N = 65536, r = 8, p = 1), and stores the link on the message server, encrypted with this key. For the server it is one more contact address with a short link; the server is not modified and does not know that it is a code.
3. The app of the friend derives the same key and the ID of the data from the code, gets the data from the server, decrypts the link and connects with it as with any one-time link.
4. The data is deleted when the invitation is used or deleted, or after 3 days. The app does it when it runs, at its next cleanup.

All apps use one server for the codes, `fourD2DInviteCodeServer` in `src/Simplex/Chat/Operators/FourD2D.hs`: the first message server of `4d2d/servers.conf`. When it is replaced, the codes stop working between old and new versions of the app, so keep it first in the list. While it is down, the app offers the link and the QR code.

The code is in `src/Simplex/Chat/InviteCode.hs`. API commands: `/_invite code :<connection ID>` and `/_invite link <user ID> <code>`.

## Threat model

What did not change: the messages, their keys, and the security code to verify a contact.

| Who | Can | Cannot |
|---|---|---|
| A person who sees the code before the friend uses it | connect in place of the friend, as with a one-time link. The friend then gets an error | read the messages of a contact who already connected |
| A person on the internet who guesses codes | try codes one by one: each try costs scrypt with 64 MB of memory and a request to the server. With 1,000 codes in use, one in 10<sup>9</sup> tries finds a code | find out whose code it is before trying, or try codes without the server |
| The operator of the message server, or a person who broke into it | see that an address was created and read, when, and from what IP address; try all 2<sup>40</sup> codes offline: about 0.2 seconds of one processor core each, so about 7,000 core years for all codes. **This work finds all codes on this server, as they share one salt, so it is possible for an organization with a large budget**, which can then use a link before the friend, or put itself between two people who connect | read the messages of contacts connected with a link or QR code passed in another way |
| The operator of the server, by replacing the data | delete a code. Replacing the link needs the code | |

A one-time link has a 256-bit key and does not have the limit in the third row. Users who need protection from the operator can use the link or the QR code, or compare the security codes after connecting. The user guide says so.
