
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_colors.dart';
import '../utils/findit_cities.dart';

class EditAnnouncementScreen extends StatefulWidget {
  final String documentId;
  final Map<String, dynamic> announcement;

  const EditAnnouncementScreen({
    super.key,
    required this.documentId,
    required this.announcement,
  });

  @override
  State<EditAnnouncementScreen> createState() =>
      _EditAnnouncementScreenState();
}

class _EditAnnouncementScreenState extends State<EditAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late String _city;
  late TextEditingController _locationController;
  late TextEditingController _phoneController;

  late String _type;
  late String _category;

  String? _photoBase64;
  bool _isSaving = false;

  final List<String> _categories = [
    'Téléphones',
    'Documents',
    'Clés',
    'Vêtements',
    'Sacs',
    'Animaux',
    'Autres',
  ];

  @override
  void initState() {
    super.initState();

    final data = widget.announcement;

    _titleController = TextEditingController(
      text: data['title']?.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: data['description']?.toString() ?? '',
    );

    _city = data['city']?.toString() ?? '';

    _locationController = TextEditingController(
      text: data['location']?.toString() ?? '',
    );

    _phoneController = TextEditingController(
      text: data['phone']?.toString() ?? '',
    );

    _type = data['type']?.toString() ?? 'Perdu';
    _category = data['category']?.toString() ?? 'Autres';
    _photoBase64 = data['photoBase64']?.toString();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 40,
        maxWidth: 600,
        maxHeight: 600,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();
      final encoded = base64Encode(bytes);

      if (encoded.length > 700000) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cette image est trop volumineuse.'),
          ),
        );
        return;
      }

      setState(() {
        _photoBase64 = encoded;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du choix de la photo : $e')),
      );
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final reference = FirebaseFirestore.instance
          .collection('announcements')
          .doc(widget.documentId);

      final snapshot = await reference.get();

      if (!snapshot.exists) {
        throw Exception('Cette annonce n’existe plus.');
      }

      final data = snapshot.data();

      if (data == null || data['userId'] != user.uid) {
        throw Exception('Vous ne pouvez pas modifier cette annonce.');
      }

      await reference.update({
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'city': _city,
        'location': _locationController.text.trim(),
        'phone': _phoneController.text.trim(),
        'type': _type,
        'category': _category,
        'photoBase64': _photoBase64 ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Annonce modifiée avec succès !'),
          backgroundColor: AppColors.found,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Modifier mon annonce',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 34),
          children: [
            const Text(
              'Informations de l’annonce',
              style: TextStyle(
                fontSize: 21,
                letterSpacing: -0.4,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Titre',
                prefixIcon: Icon(Icons.title),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez saisir un titre.';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(
                labelText: 'Type d’annonce',
                prefixIcon: Icon(Icons.category_outlined),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Perdu',
                  child: Text('Objet perdu'),
                ),
                DropdownMenuItem(
                  value: 'Trouvé',
                  child: Text('Objet trouvé'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _type = value;
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _categories.contains(_category)
                  ? _category
                  : 'Autres',
              decoration: const InputDecoration(
                labelText: 'Catégorie',
                prefixIcon: Icon(Icons.inventory_2_outlined),
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _category = value;
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description_outlined),
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez saisir une description.';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _city.isNotEmpty ? _city : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Ville',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: [
                ...FindItCities.all.map(
                  (city) => DropdownMenuItem(value: city, child: Text(city)),
                ),
                if (_city.isNotEmpty && !FindItCities.all.contains(_city))
                  DropdownMenuItem(value: _city, child: Text(_city)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _city = value);
              },
              validator: (value) => value == null || value.isEmpty
                  ? 'Veuillez choisir une ville.'
                  : null,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Lieu précis',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Numéro de téléphone',
                hintText: 'Exemple : 0612345678',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez saisir votre numéro.';
                }

                final digits = value.replaceAll(RegExp(r'\D'), '');

                if (digits.length < 9 || digits.length > 15) {
                  return 'Veuillez saisir un numéro valide.';
                }

                return null;
              },
            ),

            const SizedBox(height: 22),

            const Text(
              'Photo de l’annonce',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (_photoBase64 != null && _photoBase64!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.memory(
                  base64Decode(_photoBase64!),
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox(
                      height: 120,
                      child: Center(
                        child: Text('Photo indisponible'),
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                height: 130,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Center(
                  child: Icon(
                    Icons.image_outlined,
                    size: 45,
                    color: AppColors.grey,
                  ),
                ),
              ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Changer la photo'),
            ),

            const SizedBox(height: 30),

            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text(
                  'Enregistrer les modifications',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
