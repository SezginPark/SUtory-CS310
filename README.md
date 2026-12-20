# SUtory

A community-driven mobile app for Sabancı University students, built around topic-based boards where students can ask questions, share news, trade items, and find lost belongings.

> 🚧 **Status: Under development.** SUtory is being built as part of a course project. Features, screens, and structure will change as the project progresses.

## Why SUtory?

Sabancı University students currently have no single, dedicated place to connect with each other. Course questions, dorm issues, event announcements, second-hand sales, and lost-and-found requests end up scattered across group chats and social media, where they are easy to miss and hard to search.

SUtory aims to fill this gap with a simple, campus-only space where:

- Access is limited to students with a `@sabanciuniv.edu` email address
- Posts are organized into topic communities instead of getting lost in chat history
- The community itself surfaces the most useful content through voting

## Planned Features

- **Authentication:** sign up and log in with a university email
- **Home feed:** a greeting, quick access to your communities, "Hot this week" and posts sortable by New, Hot or Vote Count
- **Communities:** browse topic boards (e.g. `su/Courses`, `su/Dorms`, `su/Events`, `su/Lost & Found`, `su/Marketplace`), join them or start your own public or private community. Only members can write posts in a community
- **Posts:** create, edit, and delete your own posts, with optional images
- **Comments and replies:** threaded discussions with upvote/downvote
- **Search:** find posts and communities, with filtering
- **Profile:** your posts, comments, and karma
- **Moderation:** swearing is allowed. A post someone does not want to see can be hidden for them (**Hide post**, no report). Users report posts and comments (spam, harassment, inappropriate content) and can block users. Reported content is hidden for the reporter at once and for everyone after 3 reports; the community admins see it under **Reports** on the community page and remove it or keep it. Above them, the app moderators see every report of every community (private ones too, even when an admin kept the content) under Settings -> **Moderation**, and can remove any post or comment

## Project Progress

| Step | Description | Status |
|------|-------------|--------|
| 2.1 | Wireframes and navigation flow | ✅ Done |
| 2.2 | UI implementation | ✅ Done |
| 3 | Authentication and Firebase data | ✅ Done |

The wireframes are available in this repository as `SUtory_Wireframes_Koyu_v2.pdf`.

## Flutter version

Flutter 3.50.0 (stable), Dart 3.14.0

## How to run

```bash
git clone https://github.com/SezginPark/SUtory-CS310.git
cd SUtory-CS310
flutter pub get
flutter run
```

Start an Android emulator first, then run `flutter run`.

Sign up with an email ending in `@sabanciuniv.edu` (or `@alumni.sabanciuniv.edu`) and open the verification link sent to that address (check the spam folder). The app notices the verification by itself and logs you in; "I've verified my email" checks right away.

To run the tests:

```bash
flutter test
```

The tests use fake services, so they do not need Firebase or an internet connection.

## Firebase setup

The app uses the Firebase project `sutory-cs310`:

- **Firebase Authentication** with email and password, for sign up, login and logout.
- The app has no built-in data: everything it shows (communities, posts, comments, events, users) is loaded from Firestore after login.
- **Cloud Firestore** for the data:
  - `users/{uid}`: profile (username, email, join date, karma), the phone's push notification token, the user's saved posts (`savedPostIds`) and the events they are going to (`goingEventIds`).
  - `communities/{id}`: name, description, member count, official and private flags, and the ids of the admins, the members and the users waiting to join. A community a student creates also stores `createdBy`; its creator is the first member and admin.
  - `events/{id}`: club events (community, title, place, start time, `createdBy`) and `goingIds`, the users who are going. Only the club's admins create them.
  - `posts/{id}` and `comments/{id}`: posts and comments, with every user's vote saved under their user id. A photo added to a post is made smaller on the phone and saved inside the post, so no paid Firebase Storage is needed.
  - `notifications/{id}`: notifications for comments, replies and upvotes.
  - `chats/{uid1--uid2}` and `chats/{id}/messages/{id}`: private messages between two users.
  - `reports/{postId or commentId}_{reporterId}`: what was reported and why, for the moderators. Only readable in the Firebase console. The post or comment itself counts its reports in `reports.{userId}`.
  - `config/moderators`: `uids`, an array with the user ids of the app moderators. Only changed in the Firebase console: Firestore Database -> start collection `config` -> document `moderators` -> array field `uids` with the ids from Authentication -> Users (User UID).
  - In `users/{uid}`, `blockedUserIds` lists the users someone blocked (blocked users cannot message them) and `hiddenPostIds` the posts they hid.
- **Cloud Functions** (`functions/`): sends a push notification to the phone when a notification or a private message is saved. Deploying it needs the Blaze plan: `firebase deploy --only functions`.
- **Security rules** (`firestore.rules`): only signed-in users with a verified `@sabanciuniv.edu` (or `@alumni.sabanciuniv.edu`) email can read or write the app's data. Users can only change their own data (their profile, posts, comments and messages, and their own vote, report or membership in shared documents); community admins can manage their community and remove or keep reported posts and comments in it; app moderators read all reports and can remove any post or comment, but cannot edit them, read private messages or change the moderator list. Texts have the same length limits as in the app (post 5000, comment 2000, message 1000 characters, bio 160). `firestore_rules_test/` checks the rules in the Firestore emulator (`npm install && npm test` in that folder, needs Node.js and Java). Deploy them with `firebase deploy --only firestore:rules`.

### Email pages

The links in the verification and password reset emails open SUtory's own page (`hosting/index.html`) instead of Firebase's default one: a ✓ with an "Open SUtory" button, and a form to choose a new password. To turn it on (once, by the owner of the Firebase project):

1. `firebase deploy --only hosting`. The page is then at `https://sutory-cs310.web.app`.
2. In the Firebase console: **Authentication > Templates**, open any template, click the pencil, then **Customize action URL** and enter `https://sutory-cs310.web.app/auth`. This applies to all the email templates.
3. Optional, in the same place: set the **public-facing name** to `SUtory` and the sender name, so the emails come from "SUtory" instead of the project id.

The configuration files needed to run the app are committed on purpose, so the app runs without extra setup: `lib/firebase_options.dart`, `android/app/google-services.json` and `firebase.json`. They only identify the Firebase project and are not secret. Access to the data is protected by the security rules in `firestore.rules`. No private keys or service account files are in this repository.

To use your own Firebase project instead:

1. Create a project in the [Firebase console](https://console.firebase.google.com/), enable **Email/Password** sign-in and create a **Firestore** database.
2. Install the tools: `npm install -g firebase-tools` and `dart pub global activate flutterfire_cli`.
3. Run `firebase login`, then `flutterfire configure` in the project folder and choose your project and Android.
4. Deploy the security rules: `firebase deploy --only firestore:rules`.

## Team

**Group 43**, CS310 Mobile Application Development

- Fatih Onur Geçkil
- Melih Durhasan
- Sezgin Park
