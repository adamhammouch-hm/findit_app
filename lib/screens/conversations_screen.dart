import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'chat_screen.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});
  String _time(dynamic value) {
    if (value is! Timestamp) return '';
    final d = value.toDate();
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) return d.hour.toString().padLeft(2, '0') + ':' + d.minute.toString().padLeft(2, '0');
    return d.day.toString().padLeft(2, '0') + '/' + d.month.toString().padLeft(2, '0');
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Connectez-vous pour voir vos conversations.')));
    final stream = FirebaseFirestore.instance.collection('conversations').where('participants', arrayContains: user.uid).snapshots();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Messages')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Impossible de charger vos conversations.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = [...snapshot.data!.docs];
          docs.sort((a, b) {
            final av = a.data()['lastMessageAt']; final bv = b.data()['lastMessageAt'];
            final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
            final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
            return bt.compareTo(at);
          });
          if (docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(28), child: Text('Aucun message pour le moment. Contactez le propriétaire d’une annonce pour démarrer une conversation.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.grey, height: 1.5))));
          return ListView.separated(
            padding: const EdgeInsets.all(16), itemCount: docs.length, separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              final doc = docs[index]; final data = doc.data();
              final people = List<String>.from(data['participants'] ?? const []);
              final otherId = people.firstWhere((id) => id != user.uid, orElse: () => '');
              final names = Map<String, dynamic>.from(data['participantNames'] ?? const {});
              final name = names[otherId]?.toString() ?? 'Utilisateur FindIt';
              final title = data['announcementTitle']?.toString() ?? 'Annonce';
              final last = data['lastMessage']?.toString() ?? 'Conversation créée';
              return Material(
                color: AppColors.white, borderRadius: BorderRadius.circular(18),
                child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: doc.id, otherUserName: name, announcementTitle: title))),
                  child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
                    Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.navySoft, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.person_outline_rounded, color: AppColors.primary)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))), Text(_time(data['lastMessageAt']), style: const TextStyle(fontSize: 10, color: AppColors.grey))]),
                      const SizedBox(height: 3),
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text((data['lastSenderId'] == user.uid ? 'Vous : ' : '') + last, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.grey)),
                    ])),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.grey),
                  ])),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
