import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/data/service/image_service.dart';
import 'package:main_dor/domain/model/marketplace_images.dart';
import 'package:main_dor/domain/model/marketplace_failure.dart';

class _Writer implements ImageWriter {
  @override
  Future<void> removeIfCurrent(ImageTarget target, String expectedPath) async {
    if (bound != expectedPath) throw MarketplaceFailure.conflict;
    bound = '';
  }

  bool fail = true;
  String bound = 'old';
  @override
  Future<String> uploadNew(ImageTarget target, ImageFile file) async {
    if (fail) throw Exception('internal');
    return 'fixture/new.webp';
  }

  @override
  Future<void> bind(ImageTarget target, String relativePath) async {
    bound = relativePath;
  }
}

void main() {
  const product = ImageTargetKind.product;
  test(
    'deletion is gated and stale references cannot remove replacements',
    () async {
      const target = (kind: product, id: 1);
      final gated = ImageService(
        (_, _, _) async => '',
        currentUser: () => 'fixture',
      );
      await expectLater(
        gated.delete(target, 'old'),
        throwsA(MarketplaceFailure.contractRequired),
      );
      final writer = _Writer();
      final service = ImageService(
        (_, _, _) async => '',
        currentUser: () => 'fixture',
        writer: writer,
      );
      await expectLater(
        service.delete(target, 'stale'),
        throwsA(MarketplaceFailure.conflict),
      );
      expect(writer.bound, 'old');
      await service.delete(target, 'old');
      expect(writer.bound, isEmpty);
    },
  );
  test(
    'signed paths are scoped, cached, refreshed and safe on failure',
    () async {
      var clock = DateTime.utc(2026);
      var calls = 0;
      final s = ImageService((bucket, path, seconds) async {
        calls++;
        if (path == 'denied') throw Exception('denied');
        return 'https://example.test/$bucket/$calls';
      }, now: () => clock);
      for (final path in [
        '/root',
        '../path',
        'a//b',
        'a/%2F',
        'https://example.test',
        'a?b',
      ]) {
        expect(await s.resolve(product, path), isNull);
      }
      expect(calls, 0);
      final first = await s.resolve(product, 'a');
      expect(first!.path, '/images-produits/1');
      expect(await s.resolve(product, 'a'), first);
      clock = clock.add(const Duration(seconds: 271));
      expect(await s.resolve(product, 'a'), isNot(first));
      expect(
        (await s.resolve(ImageTargetKind.boutiqueLogo, 'a'))!.path,
        '/images-boutiques/3',
      );
      expect(await s.resolve(product, 'denied'), isNull);
    },
  );
  test(
    'reported limits and replacement recovery preserve previous binding',
    () async {
      const target = (kind: product, id: 1);
      final file = (bytes: Uint8List(5242880), mimeType: 'image/webp');
      catalogueLimits.validate(file);
      expect(
        () => catalogueLimits.validate((
          bytes: Uint8List(5242881),
          mimeType: 'image/png',
        )),
        throwsA(MarketplaceFailure.invalidInput),
      );
      final w = _Writer();
      final s = ImageService(
        (_, _, _) async => '',
        currentUser: () => 'fixture',
        writer: w,
      );
      await expectLater(
        s.replace(target, file),
        throwsA(MarketplaceFailure.unavailable),
      );
      expect(w.bound, 'old');
      w.fail = false;
      await s.replace(target, file);
      expect(w.bound, 'fixture/new.webp');
    },
  );
}
