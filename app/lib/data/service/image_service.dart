import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/marketplace_images.dart';
import '../../domain/model/marketplace_failure.dart';
import 'marketplace_access.dart';

class ImageService implements MarketplaceImages {
  ImageService(
    this.sign, {
    this.writer,
    this.localExam = false,
    this.currentUser,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  factory ImageService.public(
    SupabaseClient client, {
    bool localExam = false,
  }) => ImageService(
    (bucket, path, seconds) =>
        client.storage.from(bucket).createSignedUrl(path, seconds),
    localExam: localExam,
  );
  final bool localExam;
  final Future<String> Function(String, String, int) sign;
  final DateTime Function() now;
  final ImageWriter? writer;
  final String? Function()? currentUser;
  final _pending = <ImageTarget>{};
  final _cache = <String, ({Uri url, DateTime refresh})>{};

  @override
  Future<Uri?> resolve(
    ImageTargetKind kind,
    String path, {
    bool force = false,
  }) async {
    try {
      final bucket = imageBucket(kind);
      final key = '$bucket/${relativeImagePath(path)}';
      final start = now();
      final cached = _cache[key];
      if (!force && cached != null && start.isBefore(cached.refresh)) {
        return cached.url;
      }
      _cache.remove(key);
      final uri = Uri.parse(await sign(bucket, path, 300));
      final refresh = start.add(const Duration(seconds: 270));
      final local =
          localExam &&
          uri.scheme == 'http' &&
          uri.host == '127.0.0.1' &&
          uri.port == 54321;
      if ((!local && uri.scheme != 'https') ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          !now().isBefore(refresh)) {
        return null;
      }
      if (_cache.length >= 128) _cache.remove(_cache.keys.first);
      _cache[key] = (url: uri, refresh: refresh);
      return uri;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(ImageTarget target, String expectedPath) =>
      marketplaceRequest(() async {
        if (currentUser?.call() == null) {
          throw MarketplaceFailure.unauthenticated;
        }
        requirePositive(target.id);
        final path = relativeImagePath(expectedPath);
        final adapter = writer;
        if (adapter == null) throw MarketplaceFailure.contractRequired;
        if (!_pending.add(target)) throw MarketplaceFailure.requestInProgress;
        try {
          await adapter.removeIfCurrent(target, path);
          _cache.remove('${imageBucket(target.kind)}/$path');
        } finally {
          _pending.remove(target);
        }
      });

  @override
  Future<void> replace(ImageTarget target, ImageFile file) =>
      marketplaceRequest(() async {
        final account = currentUser?.call();
        if (account == null) throw MarketplaceFailure.unauthenticated;
        requirePositive(target.id);
        catalogueLimits.validate(file);
        final adapter = writer;
        if (adapter == null) throw MarketplaceFailure.contractRequired;
        if (!_pending.add(target)) throw MarketplaceFailure.requestInProgress;
        try {
          final path = relativeImagePath(await adapter.uploadNew(target, file));
          if (currentUser?.call() != account) {
            throw MarketplaceFailure.unauthenticated;
          }
          await adapter.bind(target, path);
        } finally {
          _pending.remove(target);
        }
      });
}
