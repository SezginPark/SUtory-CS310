// Sends a push notification to the phone when a SUtory notification is
// saved in Firestore (notifications/{id}). The app saves the notification
// and each user's phone address (users/{uid}.fcmToken); this function
// sends it with Firebase Cloud Messaging.
//
// Deploy: firebase deploy --only functions (needs the Blaze plan).

const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");

initializeApp();

/** Text after the username, the same as on the Notifications page. */
const ACTIONS = {
  comment: "commented on your post",
  reply: "replied to your comment",
  upvote: "upvoted your post",
  event: "added an event in your club",
  pinned: "pinned a post in your club",
};

exports.sendPushNotification = onDocumentCreated(
    "notifications/{notificationId}",
    async (event) => {
      const notification = event.data && event.data.data();
      if (!notification || !notification.recipientId) return;

      const db = getFirestore();
      const [recipient, actor] = await Promise.all([
        db.collection("users").doc(notification.recipientId).get(),
        db.collection("users").doc(notification.actorId || "-").get(),
      ]);
      const token = recipient.get("fcmToken");
      if (!token) return;

      // The user turned this type off in Settings -> Notifications.
      const muted = recipient.get("mutedNotifications") || [];
      if (muted.includes(notification.type)) return;

      const name = actor.exists ? `@${actor.get("username")}` : "Someone";
      let body = `${name} ${ACTIONS[notification.type] || "sent you a notification"}`;
      if (notification.postId) {
        const post = await db.collection("posts").doc(notification.postId).get();
        if (post.exists) body += `: "${post.get("title")}"`;
      }

      try {
        await getMessaging().send({
          token,
          notification: {title: "SUtory", body},
          // The app opens this post when the notification is tapped.
          data: {
            type: notification.type || "",
            postId: notification.postId || "",
            notificationId: event.params.notificationId,
          },
        });
      } catch (error) {
        // The app was removed or the token expired: forget it.
        if (error.code === "messaging/registration-token-not-registered") {
          await recipient.ref.update({fcmToken: FieldValue.delete()});
        } else {
          throw error;
        }
      }
    },
);

// Sends a push notification when someone gets a private message
// (chats/{chatId}/messages/{id}).
exports.sendMessagePush = onDocumentCreated(
    "chats/{chatId}/messages/{messageId}",
    async (event) => {
      const message = event.data && event.data.data();
      if (!message || !message.senderId) return;
      const receiverId = event.params.chatId
          .split("--")
          .find((id) => id !== message.senderId);
      if (!receiverId) return;

      const db = getFirestore();
      const [receiver, sender] = await Promise.all([
        db.collection("users").doc(receiverId).get(),
        db.collection("users").doc(message.senderId).get(),
      ]);
      const token = receiver.get("fcmToken");
      if (!token) return;
      const muted = receiver.get("mutedNotifications") || [];
      if (muted.includes("message")) return;

      const name = sender.exists ? `@${sender.get("username")}` : "Someone";
      const text = String(message.text || "");
      try {
        await getMessaging().send({
          token,
          notification: {
            title: name,
            body: text.length > 120 ? `${text.slice(0, 117)}...` : text,
          },
          data: {type: "message", chatId: event.params.chatId},
        });
      } catch (error) {
        if (error.code === "messaging/registration-token-not-registered") {
          await receiver.ref.update({fcmToken: FieldValue.delete()});
        } else {
          throw error;
        }
      }
    },
);
