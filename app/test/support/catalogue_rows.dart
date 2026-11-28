Map<String, dynamic> productRow(int id, {Object price = 12.5}) => {
  'id': id,
  'boutique_id': 8,
  'categorie_id': 3,
  'nom': 'Clay bowl',
  'description': null,
  'prix': price,
  'stock': 4,
  'image_url': null,
  'created_at': null,
  'actif': true,
  'updated_at': '2026-11-25T12:00:00+01:00',
};

Map<String, dynamic> boutiqueRow(int id) => {
  'id': id,
  'artisan_id': 'aaf24dd6-b7aa-41ff-b143-57c0f3c8d7be',
  'nom': 'Clay studio',
  'description': null,
  'ville': 'Fes',
  'logo_url': null,
  'image_url': null,
  'statut': 'approuvee',
  'created_at': '2026-11-25T11:00:00Z',
  'updated_at': '2026-11-25T11:00:00Z',
};

Map<String, dynamic> categoryRow(int id) => {
  'id': id,
  'nom': 'Ceramics',
  'description': null,
  'image_url': null,
  'created_at': '2026-11-25T11:00:00Z',
};
