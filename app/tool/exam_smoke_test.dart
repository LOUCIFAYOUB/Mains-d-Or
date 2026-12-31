import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/data/service/product_service.dart';
import 'package:main_dor/data/service/image_service.dart';
import 'package:main_dor/domain/model/marketplace_images.dart';
import 'package:main_dor/data/service/public_catalogue_client.dart';
import 'package:main_dor/domain/model/catalogue_query.dart';

void main() {
  test(
    'local visitor searches, opens a product and downloads a signed image',
    () async {
      const host = 'http://127.0.0.1:54321';
      final client = createPublicCatalogueClient(
        host,
        Platform.environment['EXAM_LOCAL_PUBLIC']!,
      );
      addTearDown(client.dispose);
      final products = ProductService(client);
      final page = await products.getProducts(
        query: const ProductQuery(keyword: 'bleu'),
      );
      final item = page.items.firstWhere((p) => p.imageUrl != null);
      final details = await products.getProductById(item.id);
      expect(details?.product.isActive, true);
      expect(details?.boutique.id, item.boutiqueId);
      final images = ImageService.public(client, localExam: true);
      final uri = (await images.resolve(
        ImageTargetKind.product,
        item.imageUrl!,
      ))!;
      expect(uri.origin == host, true);
      final http = HttpClient();
      addTearDown(() => http.close(force: true));
      final request = await http.getUrl(uri);
      final response = await request.close();
      expect(response.statusCode, 200);
      await response.drain<void>();
    },
  );
}
