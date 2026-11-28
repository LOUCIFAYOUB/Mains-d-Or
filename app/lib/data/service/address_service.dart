import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/address.dart';
import '../../domain/model/marketplace_failure.dart';
import 'marketplace_access.dart';

class AddressService {
  AddressService(this._client, {this.canEdit = false});

  final SupabaseClient _client;
  final bool canEdit;

  Future<List<Address>> list() => userRequest(_client, (userId) async {
    final rows = await _client
        .from('adresse')
        .select()
        .eq('client_id', userId)
        .order('id', ascending: true);
    return List.unmodifiable(rows.map(Address.fromJson));
  });

  Future<Address> add(AddressInput input) =>
      userRequest(_client, (userId) async {
        final row = await _client
            .from('adresse')
            .insert({...input.toPayload(), 'client_id': userId})
            .select()
            .single();
        return Address.fromJson(row);
      });

  Future<Address> edit(int id, AddressInput input) =>
      userRequest(_client, (userId) async {
        if (!canEdit) throw MarketplaceFailure.contractRequired;
        requirePositive(id);
        final row = await _client
            .from('adresse')
            .update(input.toPayload())
            .eq('id', id)
            .eq('client_id', userId)
            .select();
        return Address.fromJson(requireRow(row.singleOrNull));
      });

  Future<void> delete(int id) => userRequest(_client, (userId) async {
    requirePositive(id);
    final row = await _client
        .from('adresse')
        .delete()
        .eq('id', id)
        .eq('client_id', userId)
        .select('id');
    requireRow(row.singleOrNull);
  });
}
