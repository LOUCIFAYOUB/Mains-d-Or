import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/domain/model/boutique.dart';
import 'package:main_dor/domain/model/category.dart';
import 'package:main_dor/domain/model/product.dart';

import 'support/catalogue_rows.dart';

void main() {
  test('product reads documented identifiers and accepts numeric prices', () {
    final product = Product.fromJson(productRow(41, price: '19.95'));
    expect(product.id, 41);
    expect(product.boutiqueId, 8);
    expect(product.categoryId, 3);
    expect(product.name, 'Clay bowl');
    expect(product.price, 19.95);
    expect(product.stock, 4);
    expect(product.isActive, isTrue);
    expect(product.updatedAt, DateTime.utc(2026, 11, 25, 11));
    expect(product.createdAt, isNull);
    expect(product.description, isNull);
    expect(product.imageUrl, isNull);
    expect(Product.fromJson(productRow(1, price: 19)).price, 19);
    expect(Product.fromJson(productRow(1, price: 19.95)).price, 19.95);
  });

  test('product rejects invalid and non-finite prices', () {
    for (final value in ['invalid', 'NaN', double.infinity]) {
      expect(
        () => Product.fromJson(productRow(1, price: value)),
        throwsFormatException,
      );
    }
  });

  test('boutique parses status, city, timestamps and nullable images', () {
    final boutique = Boutique.fromJson(boutiqueRow(8));
    expect(boutique.id, 8);
    expect(boutique.city, 'Fes');
    expect(boutique.status, BoutiqueStatus.approved);
    expect(boutique.updatedAt, DateTime.utc(2026, 11, 25, 11));
    expect(boutique.description, isNull);
    expect(boutique.logoUrl, isNull);
    expect(boutique.imageUrl, isNull);
  });

  test('category parses optional text and image', () {
    final category = Category.fromJson(categoryRow(3));
    expect(category.id, 3);
    expect(category.name, 'Ceramics');
    expect(category.createdAt, DateTime.utc(2026, 11, 25, 11));
    expect(category.description, isNull);
    expect(category.imageUrl, isNull);
  });
}
