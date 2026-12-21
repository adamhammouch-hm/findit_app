
import 'dart:convert';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class ItemDetailsScreen extends StatelessWidget {
  final String title;
  final String type;
  final String category;
  final String location;
  final String date;
  final String description;
  final IconData icon;
  final Color typeColor;
  final String? photoBase64;
  final String phone;

  const ItemDetailsScreen({
    super.key,
    required this.title,
    required this.type,
    required this.category,
    required this.location,
    required this.date,
    required this.description,
    required this.icon,
    required this.typeColor,
    this.photoBase64,
    this.phone = '',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Détails de l’annonce',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _buildImage(),
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                type,
                style: TextStyle(
                  color: typeColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 14),

            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),

            const SizedBox(height: 12),

            _buildInfoRow(Icons.category, 'Catégorie', category),
            _buildInfoRow(Icons.location_on, 'Lieu', location),
            _buildInfoRow(Icons.calendar_today, 'Date', date),

            const SizedBox(height: 20),

            const Text(
              'Description',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              description,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.text,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 24),

            const Divider(),

            const SizedBox(height: 12),

            const Text(
              'Contact du propriétaire',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                const Icon(
                  Icons.phone,
                  color: AppColors.secondary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    phone.isNotEmpty
                        ? phone
                        : 'Numéro non renseigné',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (photoBase64 != null && photoBase64!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(photoBase64!),
          width: double.infinity,
          height: 230,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholder();
          },
        );
      } catch (_) {
        return _buildPlaceholder();
      }
    }

    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      width: double.infinity,
      height: 230,
      color: AppColors.border,
      child: Icon(
        icon,
        size: 75,
        color: AppColors.grey,
      ),
    );
  }

  Widget _buildInfoRow(IconData iconData, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            iconData,
            color: AppColors.secondary,
            size: 21,
          ),
          const SizedBox(width: 12),
          Text(
            '$label : ',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
