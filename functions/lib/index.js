"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.onChatMessageCreated = exports.updatePointsTableOnMatchCompletion = void 0;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
admin.initializeApp();
const db = admin.firestore();
exports.updatePointsTableOnMatchCompletion = functions.firestore
    .document("matches/{matchId}")
    .onUpdate(async (change, context) => {
    const newData = change.after.data();
    const previousData = change.before.data();
    // Only proceed if the match status changed to 'completed'
    if (newData.status !== "completed" || previousData.status === "completed") {
        return null;
    }
    const leagueId = newData.league_id;
    const sportType = newData.sport_type;
    const teamA = newData.team_a;
    const teamB = newData.team_b;
    const score = newData.score;
    if (!leagueId || !sportType || !score) {
        console.log("Missing data for match calculation.");
        return null;
    }
    if (sportType !== "football") {
        console.log(`Sport type \${sportType} not supported yet for dynamic points.`);
        return null;
    }
    const teamAGoals = score.team_a || 0;
    const teamBGoals = score.team_b || 0;
    let teamAPoints = 0;
    let teamBPoints = 0;
    let teamAWins = 0;
    let teamBWins = 0;
    let teamADraws = 0;
    let teamBDraws = 0;
    let teamALosses = 0;
    let teamBLosses = 0;
    if (teamAGoals > teamBGoals) {
        teamAPoints = 3;
        teamAWins = 1;
        teamBLosses = 1;
    }
    else if (teamBGoals > teamAGoals) {
        teamBPoints = 3;
        teamBWins = 1;
        teamALosses = 1;
    }
    else {
        teamAPoints = 1;
        teamBPoints = 1;
        teamADraws = 1;
        teamBDraws = 1;
    }
    // Run a Firestore Transaction to atomically fetch and update both standings documents
    return db.runTransaction(async (transaction) => {
        const standingsRefA = db.collection("leagues").doc(leagueId).collection("standings").doc(teamA.id);
        const standingsRefB = db.collection("leagues").doc(leagueId).collection("standings").doc(teamB.id);
        const docA = await transaction.get(standingsRefA);
        const docB = await transaction.get(standingsRefB);
        // Current Stats (or defaults if first match)
        const statsA = docA.exists ? docA.data() : { played: 0, wins: 0, draws: 0, losses: 0, goals_scored: 0, goals_conceded: 0, goal_difference: 0, points: 0 };
        const statsB = docB.exists ? docB.data() : { played: 0, wins: 0, draws: 0, losses: 0, goals_scored: 0, goals_conceded: 0, goal_difference: 0, points: 0 };
        // Update Team A
        transaction.set(standingsRefA, {
            team_id: teamA.id,
            team_name: teamA.name,
            logo_url: teamA.logo_url || "",
            played: statsA.played + 1,
            wins: statsA.wins + teamAWins,
            draws: statsA.draws + teamADraws,
            losses: statsA.losses + teamALosses,
            goals_scored: statsA.goals_scored + teamAGoals,
            goals_conceded: statsA.goals_conceded + teamBGoals,
            goal_difference: (statsA.goals_scored + teamAGoals) - (statsA.goals_conceded + teamBGoals),
            points: statsA.points + teamAPoints,
        }, { merge: true });
        // Update Team B
        transaction.set(standingsRefB, {
            team_id: teamB.id,
            team_name: teamB.name,
            logo_url: teamB.logo_url || "",
            played: statsB.played + 1,
            wins: statsB.wins + teamBWins,
            draws: statsB.draws + teamBDraws,
            losses: statsB.losses + teamBLosses,
            goals_scored: statsB.goals_scored + teamBGoals,
            goals_conceded: statsB.goals_conceded + teamAGoals,
            goal_difference: (statsB.goals_scored + teamBGoals) - (statsB.goals_conceded + teamAGoals),
            points: statsB.points + teamBPoints,
        }, { merge: true });
    });
});
exports.onChatMessageCreated = functions.firestore
    .document("chats/{chatId}/messages/{messageId}")
    .onCreate(async (snapshot, context) => {
    const messageData = snapshot.data();
    const chatId = context.params.chatId;
    if (!messageData)
        return null;
    const senderId = messageData.sender_id;
    const senderName = messageData.sender_name || "Someone";
    let notificationBody = messageData.content;
    if (messageData.type === 'image')
        notificationBody = '📷 Sent an image';
    if (messageData.type === 'voice')
        notificationBody = '🎵 Sent a voice message';
    // Get the chat room to find participants
    const chatDoc = await db.collection("chats").doc(chatId).get();
    if (!chatDoc.exists)
        return null;
    const chatData = chatDoc.data();
    const participants = chatData.participants || [];
    // Remove the sender from the receivers list
    const receivers = participants.filter(id => id !== senderId);
    if (receivers.length === 0)
        return null;
    // Fetch the FCM tokens of all receivers
    const tokens = [];
    for (const receiverId of receivers) {
        const userDoc = await db.collection("users").doc(receiverId).get();
        if (userDoc.exists) {
            const userData = userDoc.data();
            if (userData.fcm_tokens && Array.isArray(userData.fcm_tokens)) {
                tokens.push(...userData.fcm_tokens);
            }
        }
    }
    if (tokens.length === 0)
        return null;
    // Send the notification
    const payload = {
        notification: {
            title: chatData.type === 'team' ? chatData.name : senderName,
            body: chatData.type === 'team' ? `\${senderName}: \${notificationBody}` : notificationBody,
        },
        data: {
            chatId: chatId,
            type: "chat_message"
        },
        tokens: tokens,
    };
    try {
        const response = await admin.messaging().sendEachForMulticast(payload);
        console.log(`Successfully sent \${response.successCount} messages. Failed: \${response.failureCount}`);
        return response;
    }
    catch (error) {
        console.error("Error sending notification:", error);
        return null;
    }
});
//# sourceMappingURL=index.js.map