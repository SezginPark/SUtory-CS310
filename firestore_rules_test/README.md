# Firestore rules test

Checks `../firestore.rules` in the Firestore emulator: who can read and
change posts, comments, votes, communities, notifications, reports, chats
and profiles.

Needs Node.js and Java. From this folder:

```
npm install
npm test
```

It prints `passed N, failed 0` when every rule works as expected. Run it
before `firebase deploy --only firestore:rules`.
