
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_colors.dart';
import 'item_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  String _selectedType = 'Tous';
  String _selectedCategory = 'Toutes';
  String _selectedCity = 'Toutes';

  final List<String> _types = ['Tous', 'Perdu', 'Trouvé'];

  final List<String> _categories = [
    'Toutes',
    'Téléphones',
    'Documents',
    'Clés',
    'Vêtements',
    'Sacs',
    'Animaux',
    'Autres',
  ];

  final List<String> _cities = [
    'Toutes',
    'Fès',
    'Meknès',
    'Rabat',
    'Casablanca',
    'Marrakech',
    'Tanger',
    'Agadir',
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

  Widget _buildPhoto(String? photoBase64, String category) {
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(photoBase64),
          width: 120,
          height: 132,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            return _buildPlaceholder(category);
          },
        );
      } catch (_) {
        return _buildPlaceholder(category);
      }
    }

    return _buildPlaceholder(category);
  }

  Widget _buildPlaceholder(String category) {
    return Icon(
      _getIcon(category),
      size: 38,
      color: AppColors.secondary,
    );
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _selectedType = 'Tous';
      _selectedCategory = 'Toutes';
      _selectedCity = 'Toutes';
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Explorer les annonces',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
            color: AppColors.primary,
          ),
        ),
      ),
      body: Column(
        children: [
          // Zone de recherche et filtres
          Container(
            width: double.infinity,
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.035), blurRadius: 14, offset: const Offset(0, 5))],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Quel objet recherchez-vous ?',
                      hintStyle: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.secondary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.grey,
                        ),
                      )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 17,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    const Icon(
                      Icons.filter_list,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Filtrer les annonces',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _resetFilters,
                      child: const Text(
                        'Réinitialiser',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                const Text(
                  'Type d’annonce',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppColors.grey,
                  ),
                ),

                const SizedBox(height: 9),

                Wrap(
                  spacing: 9,
                  children: _types.map((type) {
                    final selected = _selectedType == type;

                    return ChoiceChip(
                      avatar: Icon(
                        type == 'Perdu'
                            ? Icons.search_off
                            : type == 'Trouvé'
                            ? Icons.check_circle_outline
                            : Icons.grid_view,
                        size: 16,
                        color: selected
                            ? Colors.white
                            : AppColors.secondary,
                      ),
                      label: Text(type),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.background,
                      side: BorderSide(
                        color: selected
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedType = type;
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _buildDropdown(
                        label: 'Catégorie',
                        value: _selectedCategory,
                        items: _categories,
                        icon: Icons.category_outlined,
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdown(
                        label: 'Ville',
                        value: _selectedCity,
                        items: _cities,
                        icon: Icons.location_on_outlined,
                        onChanged: (value) {
                          setState(() {
                            _selectedCity = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Résultats
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('announcements')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(25),
                      child: Text(
                        'Erreur lors du chargement des annonces.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.grey),
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  );
                }

                final documents = snapshot.data?.docs ?? [];
                final searchText =
                _searchController.text.trim().toLowerCase();

                final results = documents.where((doc) {
                  final data = doc.data();

                  final title =
                  (data['title']?.toString() ?? '').toLowerCase();
                  final description =
                  (data['description']?.toString() ?? '')
                      .toLowerCase();
                  final city = data['city']?.toString() ?? '';
                  final category =
                      data['category']?.toString() ?? '';
                  final type = data['type']?.toString() ?? '';
                  final location =
                  (data['location']?.toString() ?? '')
                      .toLowerCase();

                  final matchesText = searchText.isEmpty ||
                      title.contains(searchText) ||
                      description.contains(searchText) ||
                      location.contains(searchText) ||
                      city.toLowerCase().contains(searchText);

                  final matchesType = _selectedType == 'Tous' ||
                      type == _selectedType;

                  final matchesCategory =
                      _selectedCategory == 'Toutes' ||
                          category == _selectedCategory;

                  final matchesCity = _selectedCity == 'Toutes' ||
                      city == _selectedCity ||
                      (_selectedCity == 'Autres' &&
                          !_cities.contains(city));

                  return matchesText &&
                      matchesType &&
                      matchesCategory &&
                      matchesCity;
                }).toList();

                if (results.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.search_off,
                              size: 55,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(height: 17),
                          const Text(
                            'Aucune annonce trouvée',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Essayez de modifier votre recherche ou vos filtres.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.grey,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 15),
                          TextButton.icon(
                            onPressed: _resetFilters,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Effacer les filtres'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Résultats de recherche',
                            style: TextStyle(
                              fontSize: 17,
                              letterSpacing: -0.25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${results.length} annonce(s)',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    ...results.map((doc) {
                      final data = doc.data();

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
                                announcementId: results[index].id,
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
                            border: Border.all(
                              color: AppColors.border,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: 0.025,
                                ),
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
                                  width: 120,
                                  height: 132,
                                  color: AppColors.background,
                                  child: _buildPhoto(
                                    photoBase64,
                                    category,
                                  ),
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
                                                fontWeight:
                                                FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          Flexible(
                                            child: Text(
                                              date,
                                              maxLines: 1,
                                              overflow:
                                              TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 9,
                                                color: AppColors.grey,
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
                                          fontSize: 15,
                                          letterSpacing: -0.2,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.text,
                                        ),
                                      ),

                                      const SizedBox(height: 8),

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
                                              overflow:
                                              TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.grey,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 6),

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
                                              overflow:
                                              TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: AppColors.grey,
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
                    }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.grey,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: AppColors.secondary,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(
              icon,
              size: 17,
              color: AppColors.secondary,
            ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: AppColors.secondary,
              ),
            ),
          ),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(
                item,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
