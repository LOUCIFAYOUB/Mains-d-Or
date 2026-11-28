import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/profile.dart';

Future<T> marketplaceRequest<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on MarketplaceFailure {
    rethrow;
  } on AuthException {
    throw MarketplaceFailure.unauthenticated;
  } on PostgrestException catch (error) {
    throw switch (error.code) {
      'PGRST301' ||
      'PGRST302' ||
      'PGRST303' => MarketplaceFailure.unauthenticated,
      '42501' => MarketplaceFailure.forbidden,
      '23505' || '23503' => MarketplaceFailure.conflict,
      '23502' ||
      '23514' ||
      '22P02' ||
      '22003' => MarketplaceFailure.invalidInput,
      'P0001' => _businessFailure(error.message.toLowerCase()),
      _ => MarketplaceFailure.unavailable,
    };
  } on FormatException {
    throw MarketplaceFailure.invalidResponse;
  } on TypeError {
    throw MarketplaceFailure.invalidResponse;
  } on Exception {
    throw MarketplaceFailure.unavailable;
  }
}

MarketplaceFailure _businessFailure(String message) {
  if (message.contains('panier introuvable')) {
    return MarketplaceFailure.missingCart;
  }
  if (message.contains('panier est vide')) return MarketplaceFailure.emptyCart;
  if (message.contains('stock insuffisant')) {
    return MarketplaceFailure.insufficientStock;
  }
  if (message.contains('produit indisponible') ||
      message.contains('boutique indisponible')) {
    return MarketplaceFailure.unavailableProduct;
  }
  if (message.contains('transition de statut')) {
    return MarketplaceFailure.invalidTransition;
  }
  if (message.contains('déjà traitée')) return MarketplaceFailure.conflict;
  if (message.contains('réservé') || message.contains('non autorisée')) {
    return MarketplaceFailure.forbidden;
  }
  if (message.contains('non connecté')) {
    return MarketplaceFailure.unauthenticated;
  }
  if (message.contains('invalide')) return MarketplaceFailure.invalidInput;
  if (message.contains('absent')) return MarketplaceFailure.missing;
  return MarketplaceFailure.unavailable;
}

Future<T> userRequest<T>(
  SupabaseClient client,
  Future<T> Function(String userId) action, {
  UserRole? role,
}) => marketplaceRequest(() async {
  final userId = client.auth.currentUser?.id;
  if (userId == null) throw MarketplaceFailure.unauthenticated;

  void ensureSameUser() {
    if (client.auth.currentUser?.id != userId) {
      throw MarketplaceFailure.unauthenticated;
    }
  }

  if (role != null) {
    final profile = await client
        .from('profile')
        .select('role')
        .eq('id', userId)
        .maybeSingle();
    ensureSameUser();
    if (profile?['role'] != role.name) throw MarketplaceFailure.forbidden;
  }
  final result = await action(userId);
  ensureSameUser();
  return result;
});

void requirePositive(int value) {
  if (value <= 0) throw MarketplaceFailure.invalidInput;
}

T requireRow<T>(T? value) => value ?? (throw MarketplaceFailure.missing);
