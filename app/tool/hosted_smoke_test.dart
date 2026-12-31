import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/data/service/product_service.dart';
import 'package:main_dor/data/service/image_service.dart';
import 'package:main_dor/domain/model/marketplace_images.dart';
import 'package:main_dor/data/service/public_catalogue_client.dart';
import 'package:main_dor/core/config/supabase_config.dart';

void main() {
  test(
    'hosted visitor browses, opens a product and downloads a signed image',
    () async {
      const host = 'https://cizvigmaxcycxqfdrcoi.supabase.co';
      expect(SupabaseConfig.url == host, true);
      final client = createPublicCatalogueClient(
        host,
        SupabaseConfig.publishableKey,
      );
      addTearDown(client.dispose);
      final products = ProductService(client);
      final page = await products.getProducts();
      final item = page.items.firstWhere((p) => p.imageUrl != null);
      final details = await products.getProductById(item.id);
      expect(details?.product.isActive, true);
      expect(details?.boutique.id, item.boutiqueId);
      final images = ImageService.public(client);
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
