/// Liste commune des villes proposées dans FindIt.
class FindItCities {
  FindItCities._();

  static const List<String> all = [
    'Agadir', 'Al Hoceïma', 'Azilal', 'Béni Mellal', 'Berkane',
    'Berrechid', 'Boujdour', 'Casablanca', 'Chefchaouen', 'Dakhla',
    'El Jadida', 'Errachidia', 'Essaouira', 'Fès', 'Figuig',
    'Guelmim', 'Ifrane', 'Kénitra', 'Khémisset', 'Khénifra',
    'Khouribga', 'Laâyoune', 'Larache', 'Marrakech', 'Meknès',
    'Midelt', 'Mohammédia', 'Nador', 'Ouarzazate', 'Oujda',
    'Rabat', 'Safi', 'Salé', 'Sefrou', 'Settat', 'Sidi Kacem',
    'Tanger', 'Tan-Tan', 'Taourirt', 'Taroudant', 'Taza',
    'Tétouan', 'Tiznit', 'Youssoufia',
  ];

  /// Uniformise les accents, la casse et les espaces pour comparer les villes.
  static String normalize(String value) {
    var result = value.trim().toLowerCase();
    const replacements = {
      'à': 'a', 'â': 'a', 'ä': 'a',
      'ç': 'c',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'î': 'i', 'ï': 'i',
      'ô': 'o', 'ö': 'o',
      'ù': 'u', 'û': 'u', 'ü': 'u',
      'ÿ': 'y',
    };
    replacements.forEach((from, to) {
      result = result.replaceAll(from, to);
    });
    return result.replaceAll(RegExp(r'\\s+'), ' ');
  }
}
