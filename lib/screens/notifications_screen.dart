import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'notification_preferences_screen.dart';
import 'item_details_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static IconData _notificationIcon(String category) {
    switch (category) {
      case 'Téléphones': return Icons.phone_android;
      case 'Documents': return Icons.description_outlined;
      case 'Clés': return Icons.key;
      case 'Vêtements': return Icons.checkroom;
      case 'Sacs': return Icons.backpack_outlined;
      case 'Animaux': return Icons.pets;
      default: return Icons.inventory_2_outlined;
    }
  }
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Connectez-vous pour voir vos notifications.')));
    final stream = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('notifications').orderBy('createdAt', descending: true).snapshots();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Notifications'), actions: [
        IconButton(tooltip: 'Préférences', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationPreferencesScreen())), icon: const Icon(Icons.tune_rounded)),
      ]),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: stream, builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Impossible de charger les notifications.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 78, height: 78, decoration: const BoxDecoration(color: AppColors.navySoft, shape: BoxShape.circle), child: const Icon(Icons.notifications_none_rounded, size: 38, color: AppColors.primary)),
          const SizedBox(height: 16),
          const Text('Vous êtes à jour', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 7),
          const Text('Les nouvelles annonces correspondant à vos préférences apparaîtront ici.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.grey, height: 1.5)),
          const SizedBox(height: 14),
          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationPreferencesScreen())), icon: const Icon(Icons.tune_rounded), label: const Text('Configurer mes préférences')),
        ])));
        return ListView.separated(padding: const EdgeInsets.all(16), itemCount: docs.length, separatorBuilder: (_, __) => const SizedBox(height: 9), itemBuilder: (context, index) {
          final doc = docs[index]; final data = doc.data(); final read = data['isRead'] == true;
          final title = data['title']?.toString() ?? 'Nouvelle annonce';
          final city = data['city']?.toString() ?? '';
          final category = data['category']?.toString() ?? 'Autres';
          final type = data['type']?.toString() ?? 'Annonce';
          return Material(color: read ? AppColors.white : AppColors.navySoft, borderRadius: BorderRadius.circular(18), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () async {
            if (!read) await doc.reference.update({'isRead': true});
            if (!context.mounted) return;
            final typeColor = type == 'Trouvé' ? AppColors.found : AppColors.lost;
            final created = data['announcementCreatedAt'];
            final dateLabel = created is Timestamp
                ? created.toDate().day.toString().padLeft(2, '0') + '/' + created.toDate().month.toString().padLeft(2, '0') + '/' + created.toDate().year.toString()
                : 'Date inconnue';
            Navigator.push(context, MaterialPageRoute(builder: (_) => ItemDetailsScreen(
              title: title,
              type: type,
              category: category,
              location: (data['location']?.toString() ?? '') + (city.isEmpty ? '' : ', ' + city),
              date: dateLabel,
              description: data['description']?.toString() ?? '',
              icon: _notificationIcon(category),
              typeColor: typeColor,
              photoBase64: data['photoBase64']?.toString(),
              phone: data['phone']?.toString() ?? '',
              announcementId: data['announcementId']?.toString() ?? doc.id,
              ownerId: data['ownerId']?.toString() ?? '',
              ownerName: data['ownerName']?.toString() ?? 'Utilisateur FindIt',
            )));
          }, child: Padding(padding: const EdgeInsets.all(15), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 43, height: 43, decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.auto_awesome_rounded, color: AppColors.secondary)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))), if (!read) Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle))]),
              const SizedBox(height: 4),
              Text(type + ' • ' + category + (city.isEmpty ? '' : ' • ' + city), style: const TextStyle(fontSize: 12, color: AppColors.grey)),
              const SizedBox(height: 5),
              const Text('Une nouvelle annonce correspond à vos préférences.', style: TextStyle(fontSize: 12, color: AppColors.text, height: 1.4)),
            ])),
          ]))));
        });
      }),
    );
  }
}
