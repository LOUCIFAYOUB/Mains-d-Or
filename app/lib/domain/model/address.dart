import 'marketplace_failure.dart';

class AddressInput {
  const AddressInput({
    required this.label,
    required this.recipient,
    required this.street,
    required this.city,
    required this.phone,
    this.postalCode,
    this.country = 'Maroc',
  });

  factory AddressInput.fromJson(Map<String, dynamic> json) => AddressInput(
    label: json['libelle'] as String,
    recipient: json['nom_destinataire'] as String,
    street: json['rue'] as String,
    city: json['ville'] as String,
    phone: json['telephone'] as String,
    postalCode: json['code_postal'] as String?,
    country: json['pays'] as String,
  );

  final String label;
  final String recipient;
  final String street;
  final String city;
  final String phone;
  final String? postalCode;
  final String country;

  Map<String, dynamic> toPayload() {
    final payload = {
      'libelle': label.trim(),
      'nom_destinataire': recipient.trim(),
      'rue': street.trim(),
      'ville': city.trim(),
      'telephone': phone.trim(),
      'pays': country.trim(),
    };
    if (payload.values.any((value) => value.isEmpty)) {
      throw MarketplaceFailure.invalidInput;
    }
    final postal = postalCode?.trim();
    return {...payload, 'code_postal': postal == '' ? null : postal};
  }
}

class Address {
  Address.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      clientId = json['client_id'] as String,
      details = AddressInput.fromJson(json),
      createdAt = DateTime.parse(json['created_at'] as String),
      updatedAt = DateTime.parse(json['updated_at'] as String);

  final int id;
  final String clientId;
  final AddressInput details;
  final DateTime createdAt;
  final DateTime updatedAt;
}
