import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/findit_cities.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});
  @override
  State<NotificationPreferencesScreen> createState() => _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState extends State<NotificationPreferencesScreen> {
  static const categories = ['Téléphones', 'Documents', 'Clés', 'Vêtements', 'Sacs', 'Animaux', 'Autres'];
  static const allCitiesOption = 'Toutes les villes';
  List<String> get cities => [allCitiesOption, ...FindItCities.all];
  final selected = <String>{};
  String city = allCitiesOption;
  bool loading = true;
  bool saving = false;

  DocumentReference<Map<String, dynamic>>? get reference {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('notificationPreferences').doc('current');
  }

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final ref = reference;
      if (ref == null) return;
      final snap = await ref.get();
      if (snap.exists) {
        final data = snap.data()!;
        selected.addAll(List<String>.from(data['categories'] ?? const []));
        final saved = data['city']?.toString() ?? '';
        city = saved.isEmpty ? allCitiesOption : saved;
      } else { selected.addAll(categories); }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Chargement impossible : ' + e.toString())));
    } finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> _save() async {
    final ref = reference; if (ref == null) return;
    setState(() => saving = true);
    try {
      await ref.set({'categories': selected.toList(), 'city': city == allCitiesOption ? '' : city, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Préférences enregistrées.')));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enregistrement impossible : ' + e.toString())));
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background, appBar: AppBar(title: const Text('Mes préférences')),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 30), children: [
        const Text('Les annonces qui vous intéressent', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: -.5)),
        const SizedBox(height: 8),
        const Text('Choisissez les catégories et la ville pour recevoir des alertes dans FindIt.', style: TextStyle(color: AppColors.grey, height: 1.5)),
        const SizedBox(height: 20),
        Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Catégories', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: categories.map((item) {
            final active = selected.contains(item);
            return FilterChip(label: Text(item), selected: active, onSelected: (value) => setState(() { if (value) { selected.add(item); } else { selected.remove(item); } }), selectedColor: AppColors.navySoft, checkmarkColor: AppColors.primary, labelStyle: TextStyle(color: active ? AppColors.primary : AppColors.grey, fontWeight: FontWeight.w600), side: BorderSide(color: active ? AppColors.secondary : AppColors.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)));
          }).toList()),
          TextButton(onPressed: () => setState(() { if (selected.length == categories.length) { selected.clear(); } else { selected.addAll(categories); } }), child: Text(selected.length == categories.length ? 'Tout désélectionner' : 'Toutes les catégories')),
        ])),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Ville', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(value: cities.contains(city) ? city : allCitiesOption, decoration: const InputDecoration(prefixIcon: Icon(Icons.location_city_outlined), border: OutlineInputBorder()), items: cities.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(), onChanged: (value) { if (value != null) setState(() => city = value); }),
          const SizedBox(height: 8),
          const Text('« Toutes les villes » permet de recevoir les annonces de toutes les régions.', style: TextStyle(color: AppColors.grey, fontSize: 12, height: 1.4)),
        ])),
        const SizedBox(height: 24),
        SizedBox(height: 54, child: ElevatedButton(onPressed: saving ? null : _save, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white), child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Enregistrer mes préférences'))),
      ]),
    );
  }
}
