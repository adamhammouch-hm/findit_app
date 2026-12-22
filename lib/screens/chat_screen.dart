import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class ChatScreen extends StatefulWidget {
  final String conversationId;
  final String otherUserName;
  final String announcementTitle;
  const ChatScreen({super.key, required this.conversationId, required this.otherUserName, required this.announcementTitle});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  bool _sending = false;
  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _send() async {
    final user = FirebaseAuth.instance.currentUser;
    final message = _controller.text.trim();
    if (user == null || message.isEmpty || _sending) return;
    setState(() => _sending = true);
    _controller.clear();
    final ref = FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId);
    try {
      await ref.collection('messages').add({'text': message, 'senderId': user.uid, 'createdAt': FieldValue.serverTimestamp()});
      await ref.update({'lastMessage': message, 'lastMessageAt': FieldValue.serverTimestamp(), 'lastSenderId': user.uid});
    } catch (e) {
      _controller.text = message;
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Envoi impossible : ' + e.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _time(dynamic value) {
    if (value is! Timestamp) return '';
    final d = value.toDate().toLocal();
    return d.hour.toString().padLeft(2, '0') + ':' + d.minute.toString().padLeft(2, '0');
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Connectez-vous pour accéder à la messagerie.')));
    final stream = FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId).collection('messages').orderBy('createdAt', descending: true).snapshots();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.otherUserName, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(widget.announcementTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.grey, fontWeight: FontWeight.w500)),
      ])),
      body: Column(children: [
        Container(margin: const EdgeInsets.fromLTRB(16, 8, 16, 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.navySoft, borderRadius: BorderRadius.circular(15)), child: Row(children: [
          const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 19), const SizedBox(width: 9),
          Expanded(child: Text('Conversation à propos de : ' + widget.announcementTitle, style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600))),
        ])),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('Impossible de charger les messages.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('Commencez la conversation en envoyant un message.', style: TextStyle(color: AppColors.grey)));
            return ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final data = docs[index].data();
                final mine = data['senderId'] == user.uid;
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(14, 11, 14, 8),
                    decoration: BoxDecoration(color: mine ? AppColors.primary : AppColors.white, borderRadius: BorderRadius.circular(17), border: mine ? null : Border.all(color: AppColors.border)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(data['text']?.toString() ?? '', style: TextStyle(color: mine ? Colors.white : AppColors.text, fontSize: 14, height: 1.4)),
                      const SizedBox(height: 4),
                      Text(_time(data['createdAt']), style: TextStyle(color: mine ? Colors.white70 : AppColors.grey, fontSize: 10)),
                    ]),
                  ),
                );
              },
            );
          },
        )),
        SafeArea(top: false, child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: const BoxDecoration(color: AppColors.white, border: Border(top: BorderSide(color: AppColors.border))),
          child: Row(children: [
            Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 4, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(hintText: 'Écrire un message...', filled: true, fillColor: AppColors.background, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)), onSubmitted: (_) => _send())),
            const SizedBox(width: 9),
            IconButton.filled(onPressed: _sending ? null : _send, style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, fixedSize: const Size(48, 48)), icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded)),
          ]),
        )),
      ]),
    );
  }
}
