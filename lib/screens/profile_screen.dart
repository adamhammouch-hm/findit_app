
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_colors.dart';
import 'item_details_screen.dart';
import 'edit_announcement_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  IconData _getIcon(String category) {
    switch (category.toLowerCase()) {
      case 'téléphones':
      case 'telephone':
      case 'téléphone':
        return Icons.phone_android;
      case 'documents':
        return Icons.description;
      case 'clés':
      case 'cles':
        return Icons.key;
      case 'vêtements':
      case 'vetements':
        return Icons.checkroom;
      case 'sacs':
        return Icons.shopping_bag;
      case 'animaux':
        return Icons.pets;
      default:
        return Icons.category;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null || timestamp is! Timestamp) {
      return 'Date inconnue';
    }

    final date = timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _buildPhoto(String? photoBase64, String category) {
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(photoBase64),
          width: 105,
          height: 105,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholder(category);
          },
        );
      } catch (e) {
        return _buildPlaceholder(category);
      }
    }

    return _buildPlaceholder(category);
  }

  Widget _buildPlaceholder(String category) {
    return Container(
      width: 105,
      height: 105,
      color: AppColors.secondary.withValues(alpha: 0.10),
      child: Icon(
        _getIcon(category),
        size: 38,
        color: AppColors.primary,
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Déconnexion'),
          content: const Text(
            'Voulez-vous vraiment vous déconnecter ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Déconnecter'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _deleteAnnouncement(
      BuildContext context,
      String documentId,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Supprimer cette annonce ?'),
          content: const Text(
            'Cette action est définitive. Voulez-vous continuer ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lost,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final reference = FirebaseFirestore.instance
          .collection('announcements')
          .doc(documentId);

      final snapshot = await reference.get();
      final data = snapshot.data();

      if (!snapshot.exists ||
          data == null ||
          data['userId'] != user.uid) {
        throw Exception(
          'Vous ne pouvez pas supprimer cette annonce.',
        );
      }

      await reference.delete();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Annonce supprimée avec succès !'),
          backgroundColor: AppColors.found,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
        ),
      );
    }
  }

  Future<void> _editAnnouncement(
      BuildContext context,
      String documentId,
      Map<String, dynamic> data,
      ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || data['userId'] != user.uid) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditAnnouncementScreen(
          documentId: documentId,
          announcement: data,
        ),
      ),
    );
  }

  Widget _buildProfileHeader(User user) {
    final displayName = user.displayName?.isNotEmpty == true
        ? user.displayName!
        : 'Utilisateur FindIt';

    final initial = displayName.isNotEmpty
        ? displayName[0].toUpperCase()
        : 'U';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: 43,
              backgroundColor: Colors.white,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            displayName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              letterSpacing: -0.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.email_outlined,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  user.email ?? '',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white,
                  size: 17,
                ),
                SizedBox(width: 7),
                Text(
                  'Membre de FindIt',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(int count) {
    return Row(
      children: [
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mes annonces',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Gérez vos publications',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.grey,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count annonce(s)',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 58,
            color: AppColors.grey,
          ),
          SizedBox(height: 15),
          Text(
            'Aucune annonce pour le moment',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Vos annonces publiées apparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard(
      BuildContext context,
      QueryDocumentSnapshot doc,
      ) {
    final data = doc.data() as Map<String, dynamic>;

    final title = data['title']?.toString() ?? 'Sans titre';
    final description = data['description']?.toString() ?? '';
    final category = data['category']?.toString() ?? 'Autres';
    final type = data['type']?.toString() ?? 'Perdu';
    final city = data['city']?.toString() ?? '';
    final location = data['location']?.toString() ?? city;
    final photoBase64 = data['photoBase64']?.toString();
    final phone = data['phone']?.toString() ?? '';

    final typeColor = type.toLowerCase() == 'perdu'
        ? AppColors.lost
        : AppColors.found;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(18),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return ItemDetailsScreen(
                      title: title,
                      type: type,
                      category: category,
                      location: location,
                      date: _formatDate(data['createdAt']),
                      description: description,
                      icon: _getIcon(category),
                      typeColor: typeColor,
                      photoBase64: photoBase64,
                      phone: phone,
                      announcementId: doc.id,
                      ownerId: data['userId']?.toString() ?? '',
                      ownerName: data['userName']?.toString() ?? 'Utilisateur FindIt',
                    );
                  },
                ),
              );
            },
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(17),
                  ),
                  child: _buildPhoto(photoBase64, category),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            type,
                            style: TextStyle(
                              color: typeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          category,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.grey,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: AppColors.grey,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                location.isEmpty ? city : location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    size: 15,
                    color: AppColors.grey,
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            color: AppColors.border,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 5,
            ),
            child: Row(
              children: [
                Text(
                  _formatDate(data['createdAt']),
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    _editAnnouncement(context, doc.id, data);
                  },
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 17,
                  ),
                  label: const Text('Modifier'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.secondary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    _deleteAnnouncement(context, doc.id);
                  },
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 17,
                  ),
                  label: const Text('Supprimer'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.lost,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Utilisateur non connecté'),
        ),
      );
    }

    final announcementsStream = FirebaseFirestore.instance
        .collection('announcements')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Mon profil',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 21,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () => _logout(context),
            icon: const Icon(
              Icons.logout,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: announcementsStream,
        builder: (context, snapshot) {
          final announcements = snapshot.data?.docs ?? [];

          final sortedAnnouncements = [...announcements];

          sortedAnnouncements.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;

            final dateA = dataA['createdAt'];
            final dateB = dataB['createdAt'];

            final timeA = dateA is Timestamp
                ? dateA.millisecondsSinceEpoch
                : 0;

            final timeB = dateB is Timestamp
                ? dateB.millisecondsSinceEpoch
                : 0;

            return timeB.compareTo(timeA);
          });

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileHeader(user),

                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 25, 18, 15),
                  child: _buildSectionHeader(announcements.length),
                ),

                if (snapshot.hasError)
                  const Padding(
                    padding: EdgeInsets.all(25),
                    child: Center(
                      child: Text(
                        'Erreur lors du chargement des annonces.',
                        style: TextStyle(color: AppColors.lost),
                      ),
                    ),
                  )
                else if (snapshot.connectionState ==
                    ConnectionState.waiting &&
                    !snapshot.hasData)
                  const Padding(
                    padding: EdgeInsets.all(35),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (announcements.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: _buildEmptyState(),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        children: sortedAnnouncements.map((doc) {
                          return _buildAnnouncementCard(context, doc);
                        }).toList(),
                      ),
                    ),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}
