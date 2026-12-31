import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/marketplace_images.dart';
import 'address_service.dart';
import 'artisan_service.dart';
import 'conversion_service.dart';
import 'marketplace_access.dart';
import 'notification_service.dart';

enum Capability {
  edits,
  conversion,
  name,
  cancellation,
  catalogueMedia,
  avatar,
}

/// Instantiate once per session, enabling only independently verified operations.
class ReviewedContract {
  ReviewedContract(this.client, [Set<Capability> verified = const {}])
    : enabled = Set.unmodifiable(verified),
      account = client.auth.currentUser?.id;
  factory ReviewedContract.hosted(SupabaseClient client, String? verifiedId) {
    final authorized =
        verifiedId != null &&
        verifiedId == client.auth.currentUser?.id &&
        Uri.parse(client.rest.url).origin ==
            'https://cizvigmaxcycxqfdrcoi.supabase.co';
    return ReviewedContract(
      client,
      authorized ? Capability.values.toSet() : const {},
    );
  }

  final SupabaseClient client;
  final String? account;
  final Set<Capability> enabled;
  bool get _edits => enabled.contains(Capability.edits);
  AddressService get addresses => AddressService(client, canEdit: _edits);
  NotificationService get notifications =>
      NotificationService(client, canMarkRead: _edits);
  ArtisanService get artisan => ArtisanService(
    client,
    canEditBoutique: _edits,
    canEditProducts: _edits,
    canChangeAvailability: _edits,
    canChangeStock: _edits,
  );

  void _check(Capability feature) {
    if (!enabled.contains(feature)) throw MarketplaceFailure.contractRequired;
    if (account == null || client.auth.currentUser?.id != account) {
      throw MarketplaceFailure.unauthenticated;
    }
  }

  Future<void> _rpc(
    Capability feature,
    String name, [
    Map<String, dynamic>? params,
  ]) => userRequest(client, (uid) async {
    _check(feature);
    await client.rpc(name, params: params);
  });
  ConversionService get conversion => ConversionService(
    submitConversion: () => _rpc(Capability.conversion, 'devenir_artisan'),
  );
  Future<void> rename(String name) async {
    if (name.trim().isEmpty) throw MarketplaceFailure.invalidInput;
    await _rpc(Capability.name, 'modifier_mon_nom', {'p_nom': name.trim()});
  }

  Future<void> cancel(int orderId) async {
    requirePositive(orderId);
    await _rpc(Capability.cancellation, 'annuler_ma_commande', {
      'p_commande_id': orderId,
    });
  }

  Future<Uri?> avatar() => userRequest(client, (uid) async {
    _check(Capability.avatar);
    final row = await client
        .from('profile')
        .select('avatar_path')
        .eq('id', uid)
        .single();
    final path = row['avatar_path'] as String?;
    if (path == null) return null;
    if (!relativeImagePath(path).startsWith('$uid/')) {
      throw MarketplaceFailure.invalidResponse;
    }
    _check(Capability.avatar);
    return Uri.parse(
      await client.storage.from('avatars').createSignedUrl(path, 300),
    );
  });

  /// Null file clears the current binding. Never remove a blob on an ambiguous PATCH.
  Future<String?> changeAvatar(ImageFile? file) => _change(null, file);
  Future<String?> changeCatalogueImage(ImageTarget target, ImageFile? file) =>
      _change(target, file);
  Future<String?> _change(ImageTarget? target, ImageFile? file) =>
      userRequest(client, (uid) async {
        final feature = target == null
            ? Capability.avatar
            : Capability.catalogueMedia;
        _check(feature);
        if (file != null) catalogueLimits.validate(file);
        if (target != null) requirePositive(target.id);
        final product = target?.kind == ImageTargetKind.product;
        final logo = target?.kind == ImageTargetKind.boutiqueLogo;
        final table = target == null
            ? 'profile'
            : product
            ? 'produit'
            : 'boutique';
        final col = target == null
            ? 'avatar_path'
            : logo
            ? 'logo_url'
            : 'image_url';
        final Object id = target?.id ?? uid;
        final row = await client
            .from(table)
            .select(product ? 'image_url,boutique_id' : col)
            .eq('id', id)
            .single();
        final old = row[col] as String?;
        final prefix = target == null
            ? uid
            : product
            ? '${row['boutique_id']}/$id'
            : '$id/${logo ? 'logo' : 'couverture'}';
        final store = client.storage.from(
          target == null ? 'avatars' : imageBucket(target.kind),
        );
        String? next;
        if (file != null) {
          final ext = file.mimeType == 'image/jpeg'
              ? 'jpg'
              : file.mimeType.split('/').last;
          next = '$prefix/${_uuid()}.$ext';
          _check(feature);
          await store.uploadBinary(
            next,
            file.bytes,
            fileOptions: FileOptions(contentType: file.mimeType),
          );
        }
        _check(feature);
        final patch = client.from(table).update({col: next}).eq('id', id);
        final changed =
            await (old == null ? patch.isFilter(col, null) : patch.eq(col, old))
                .select('id')
                .maybeSingle();
        if (changed == null) throw MarketplaceFailure.conflict;
        if (old != null &&
            old.startsWith('$prefix/') &&
            old.split('/').length == prefix.split('/').length + 1) {
          _check(feature);
          await store.remove([relativeImagePath(old)]);
        }
        return next;
      });
}

String _uuid() {
  final r = Random.secure();
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replaceAllMapped(
    RegExp('[xy]'),
    (m) => (m[0] == 'x' ? r.nextInt(16) : 8 + r.nextInt(4)).toRadixString(16),
  );
}
