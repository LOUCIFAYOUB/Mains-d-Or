import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/marketplace_notification.dart';
import 'marketplace_access.dart';

class NotificationService {
  NotificationService(this._client, {this.canMarkRead = false});

  final SupabaseClient _client;
  final bool canMarkRead;

  Future<List<MarketplaceNotification>> list({
    bool unreadOnly = false,
    int? afterId,
  }) => userRequest(_client, (userId) async {
    var query = _client
        .from('notification')
        .select()
        .eq('utilisateur_id', userId);
    if (unreadOnly) query = query.eq('est_lue', false);
    if (afterId != null) query = query.lt('id', afterId);
    final rows = await query.order('id', ascending: false).limit(20);
    return List.unmodifiable(rows.map(MarketplaceNotification.fromJson));
  });

  Future<int> unreadCount() => userRequest(_client, (userId) async {
    final response = await _client
        .from('notification')
        .select('id')
        .eq('utilisateur_id', userId)
        .eq('est_lue', false)
        .limit(1)
        .count();
    return response.count;
  });

  Future<void> markRead(int id) => userRequest(_client, (userId) async {
    if (!canMarkRead) throw MarketplaceFailure.contractRequired;
    requirePositive(id);
    final row = await _client
        .from('notification')
        .update({'est_lue': true})
        .eq('utilisateur_id', userId)
        .eq('id', id)
        .select('id');
    requireRow(row.singleOrNull);
  });
}
