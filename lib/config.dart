/// App-wide settings. Edit these before running the app.
class AppConfig {
  // ---- Cloudinary (harvester photos) ----
  // 1. Create a free account at https://cloudinary.com
  // 2. Settings > Upload > Upload presets > Add preset, set "Signing mode" to Unsigned.
  // 3. Paste your cloud name and the preset name here.
  static const String cloudinaryCloudName = 'xoarkcao';
  static const String cloudinaryUploadPreset = 'goharvest_unsigned';

  // ---- Location list ----
  // GoHarvest covers one province only. Farmers and owners pick their
  // municipality and barangay from this list.
  // SAMPLE DATA: replace with the municipalities and barangays of your province.
  static const String province = 'Davao del Norte';

  static const Map<String, List<String>> locations = {
    'Carmen': [
      'Alejal',
      'Anibongan',
      'Asuncion',
      'Cebulano',
      'Guadalupe',
      'Ising',
      'La Paz',
      'Mabaus',
      'Magsaysay',
      'Minda',
      'New Camiling',
      'Salvacion',
      'San Isidro',
      'Santo Niño',
      'Tuganay',
    ],
    'Panabo City': [
      'Cagangohan',
      'Gredu',
      'J.P. Laurel',
      'Kasilak',
      'New Visayas',
      'Quezon',
      'San Francisco',
      'Santo Niño',
    ],
    'Santo Tomas': [
      'Bobongon',
      'Kinamayan',
      'Lunga-og',
      'Poblacion',
      'Tibal-og',
    ],
  };
}
