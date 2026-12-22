
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/app_colors.dart';
import '../utils/findit_cities.dart';
import '../widgets/bottom_nav_bar.dart';
import 'search_screen.dart';
import 'publish_screen.dart';
import 'item_details_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'conversations_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  int selectedCategory = 0;

  final List<String> categories = [
    'Tout',
    'Téléphones',
    'Documents',
    'Clés',
    'Vêtements',
    'Sacs',
    'Animaux',
    'Autres',
  ];

  IconData _getIcon(String category) {
    switch (category) {
      case 'Téléphones':
        return Icons.phone_android;
      case 'Documents':
        return Icons.description_outlined;
      case 'Clés':
        return Icons.key;
      case 'Vêtements':
        return Icons.checkroom;
      case 'Sacs':
        return Icons.backpack_outlined;
      case 'Animaux':
        return Icons.pets;
      default:
        return Icons.inventory_2_outlined;
    }
  }

  String _formatDate(dynamic value) {
    if (value == null || value is! Timestamp) {
      return 'Date inconnue';
    }

    final difference = DateTime.now().difference(value.toDate());

    if (difference.inMinutes < 1) return 'À l’instant';
    if (difference.inHours < 1) {
      return 'Il y a ${difference.inMinutes} min';
    }
    if (difference.inDays == 0) return 'Aujourd’hui';
    if (difference.inDays == 1) return 'Hier';

    return 'Il y a ${difference.inDays} jours';
  }

  void _onNavigationTap(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _checkSmartNotifications();
  }

  Future<void> _checkSmartNotifications() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final firestore = FirebaseFirestore.instance;
    final preferences = firestore.collection('users').doc(user.uid)
        .collection('notificationPreferences').doc('current');
    try {
      final now = DateTime.now();
      final preferenceSnapshot = await preferences.get();
      if (!preferenceSnapshot.exists) {
        await preferences.set({
          'categories': categories.sublist(1),
          'city': '',
          'lastCheckedAt': Timestamp.fromDate(now),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      }

      final preferenceData = preferenceSnapshot.data() ?? {};
      final rawCategories = preferenceData['categories'];
      final selectedCategories = rawCategories is List
          ? rawCategories.map((value) => value.toString()).toSet()
          : categories.sublist(1).toSet();
      final selectedCity = preferenceData['city']?.toString().trim() ?? '';
      final lastChecked = preferenceData['lastCheckedAt'];
      final since = lastChecked is Timestamp ? lastChecked : Timestamp.fromDate(now);

      final announcements = await firestore.collection('announcements')
          .where('createdAt', isGreaterThan: since)
          .orderBy('createdAt')
          .limit(100)
          .get();

      final notifications = firestore.collection('users').doc(user.uid).collection('notifications');
      for (final announcement in announcements.docs) {
        final data = announcement.data();
        if (data['userId'] == user.uid) continue;
        final category = data['category']?.toString() ?? '';
        final city = data['city']?.toString().trim() ?? '';
        if (!selectedCategories.contains(category)) continue;
        if (selectedCity.isNotEmpty && FindItCities.normalize(selectedCity) != FindItCities.normalize(city)) continue;

        final notification = notifications.doc(announcement.id);
        final existing = await notification.get();
        if (existing.exists) continue;
        await notification.set({
          'announcementId': announcement.id,
          'title': data['title']?.toString() ?? 'Nouvelle annonce',
          'type': data['type']?.toString() ?? 'Annonce',
          'category': category,
          'city': city,
          'location': data['location']?.toString() ?? '',
          'description': data['description']?.toString() ?? '',
          'phone': data['phone']?.toString() ?? '',
          'photoBase64': data['photoBase64']?.toString() ?? '',
          'ownerId': data['userId']?.toString() ?? '',
          'ownerName': data['userName']?.toString() ?? 'Utilisateur FindIt',
          'announcementCreatedAt': data['createdAt'],
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await preferences.set({
        'lastCheckedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('Smart notifications check failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: selectedIndex == 0
            ? _buildHome()
            : selectedIndex == 1
            ? const SearchScreen()
            : selectedIndex == 2
            ? const PublishScreen()
            : const ProfileScreen(),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: selectedIndex,
        onTap: _onNavigationTap,
      ),
    );
  }

  Widget _buildHome() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.travel_explore_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 11),
                    const Text(
                      'FindIt',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseAuth.instance.currentUser == null
                          ? null
                          : FirebaseFirestore.instance
                              .collection('users')
                              .doc(FirebaseAuth.instance.currentUser!.uid)
                              .collection('notifications')
                              .where('isRead', isEqualTo: false)
                              .snapshots(),
                      builder: (context, snapshot) {
                        final unread = snapshot.data?.docs.length ?? 0;
                        return IconButton(
                          tooltip: 'Notifications',
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                          style: IconButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.all(11)),
                          icon: Stack(clipBehavior: Clip.none, children: [
                            const Icon(Icons.notifications_none_rounded, color: AppColors.primary, size: 25),
                            if (unread > 0) Positioned(right: -5, top: -5, child: Container(
                              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                              child: Center(child: Text(unread > 9 ? '9+' : unread.toString(), style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800))),
                            )),
                          ]),
                        );
                      },
                    ),
                    const SizedBox(width: 3),
                    IconButton(
                      tooltip: 'Messages',
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConversationsScreen())),
                      style: IconButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.all(11)),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary, size: 23),
                    ),
                    const SizedBox(width: 3),
                    IconButton(
                      tooltip: 'Profil',
                      onPressed: () => setState(() => selectedIndex = 3),
                      style: IconButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.all(11)),
                      icon: const Icon(Icons.person_outline, color: AppColors.primary, size: 25),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.coralMist,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome_rounded, size: 13, color: AppColors.accentDeep),
                      SizedBox(width: 6),
                      Text(
                        'LA COMMUNAUTÉ QUI RETROUVE',
                        style: TextStyle(
                          color: AppColors.accentDeep,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),

                const Text(
                  'Retrouvons ce qui compte.',
                  style: TextStyle(
                    fontSize: 29,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.95,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Un objet perdu ou trouvé ? La communauté FindIt peut vous aider à le retrouver.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: AppColors.grey,
                  ),
                ),

                const SizedBox(height: 20),

                // Barre de recherche
                GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedIndex = 1;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.035),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.search, color: AppColors.secondary),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Rechercher un objet...',
                            style: TextStyle(
                              color: AppColors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.tune,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Bannière de publication
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary,
                        AppColors.secondary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        blurRadius: 15,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Vous avez trouvé un objet ?',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Publiez une annonce et aidez son propriétaire à le retrouver.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 15),
                            ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  selectedIndex = 2;
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text(
                                'Publier',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.volunteer_activism_outlined,
                          color: Colors.white,
                          size: 42,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // Catégories
                const Text(
                  'Catégories',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.35,
                    color: AppColors.text,
                  ),
                ),

                const SizedBox(height: 13),

                SizedBox(
                  height: 94,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(width: 11),
                    itemBuilder: (context, index) {
                      final isSelected = selectedCategory == index;
                      final category = categories[index];

                      final icon = category == 'Tout'
                          ? Icons.grid_view_rounded
                          : _getIcon(category);

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedCategory = index;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 84,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(19),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.16),
                                      blurRadius: 13,
                                      offset: const Offset(0, 5),
                                    ),
                                  ]
                                : [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.025),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.13)
                                      : AppColors.blueMist,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  icon,
                                  size: 20,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.secondary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 31),

                // Titre des annonces
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Annonces récentes',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.35,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          selectedIndex = 1;
                        });
                      },
                      child: const Text(
                        'Voir tout',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const Text(
                  'Découvrez les derniers objets signalés.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.grey,
                  ),
                ),

                const SizedBox(height: 14),
              ],
            ),
          ),
        ),

        // Annonces Firestore
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('announcements')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Center(
                    child: Text(
                      'Impossible de charger les annonces.',
                      style: TextStyle(color: AppColors.grey),
                    ),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(35),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              );
            }

            final documents = snapshot.data?.docs ?? [];

            final filteredDocuments = documents.where((doc) {
              if (selectedCategory == 0) return true;

              final data = doc.data();

              return (data['category']?.toString() ?? '') ==
                  categories[selectedCategory];
            }).toList();

            if (filteredDocuments.isEmpty) {
              return SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 10, 20, 25),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: const BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          size: 38,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 13),
                      const Text(
                        'Aucune annonce pour le moment',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Soyez le premier à publier une annonce !',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final data = filteredDocuments[index].data();

                    final title =
                        data['title']?.toString() ?? 'Sans titre';
                    final description =
                        data['description']?.toString() ?? '';
                    final type =
                        data['type']?.toString() ?? 'Perdu';
                    final category =
                        data['category']?.toString() ?? 'Autres';
                    final city =
                        data['city']?.toString() ?? 'Ville inconnue';
                    final location =
                        data['location']?.toString() ?? '';
                    final photoBase64 =
                    data['photoBase64']?.toString();
                    final phone =
                        data['phone']?.toString() ?? '';
                    final date = _formatDate(data['createdAt']);

                    final typeColor = type == 'Trouvé'
                        ? AppColors.found
                        : AppColors.lost;

                    Widget itemImage;

                    if (photoBase64 != null &&
                        photoBase64.isNotEmpty) {
                      try {
                        itemImage = Image.memory(
                          base64Decode(photoBase64),
                          width: 128,
                          height: 138,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return Icon(
                              _getIcon(category),
                              size: 35,
                              color: AppColors.secondary,
                            );
                          },
                        );
                      } catch (_) {
                        itemImage = Icon(
                          _getIcon(category),
                          size: 35,
                          color: AppColors.secondary,
                        );
                      }
                    } else {
                      itemImage = Icon(
                        _getIcon(category),
                        size: 35,
                        color: AppColors.secondary,
                      );
                    }

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ItemDetailsScreen(
                              title: title,
                              type: type,
                              category: category,
                              location: '$location, $city',
                              date: date,
                              description: description,
                              icon: _getIcon(category),
                              typeColor: typeColor,
                              photoBase64: photoBase64,
                              phone: phone,
                              announcementId: filteredDocuments[index].id,
                              ownerId: data['userId']?.toString() ?? '',
                              ownerName: data['userName']?.toString() ?? 'Utilisateur FindIt',
                            ),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.025),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(23),
                                bottomLeft: Radius.circular(23),
                              ),
                              child: Container(
                                width: 128,
                                height: 138,
                                color: AppColors.background,
                                child: itemImage,
                              ),
                            ),

                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 12,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: typeColor.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius:
                                            BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            type,
                                            style: TextStyle(
                                              color: typeColor,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Flexible(
                                          child: Text(
                                            date,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.grey,
                                              fontSize: 9,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        letterSpacing: -0.2,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 14,
                                          color: AppColors.secondary,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            city,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.grey,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Icon(
                                          _getIcon(category),
                                          size: 13,
                                          color: AppColors.grey,
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            category,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.grey,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_forward_ios,
                                          size: 12,
                                          color: AppColors.secondary,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: filteredDocuments.length,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
