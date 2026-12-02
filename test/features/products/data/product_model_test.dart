import 'package:flutter_test/flutter_test.dart';
import 'package:product_explorer/features/products/data/models/product_model.dart';
import '../../../helpers/test_fixtures.dart';

void main() {
  group('ProductModel JSON parsing', () {
    test('parses complete product JSON and nested models correctly', () {
      final model = ProductModel.fromJson(TestFixtures.fullProductJson);
      final entity = model.toDomain();

      expect(entity.id, 1);
      expect(entity.title, 'Essence Mascara Lash Princess');
      expect(entity.category, 'beauty');
      expect(entity.price, 9.99);
      expect(entity.discountPercentage, 10.48);
      expect(entity.rating, 4.56);
      expect(entity.stock, 99);
      expect(entity.brand, 'Essence');
      expect(entity.sku, 'RCH45Q1A');
      expect(entity.weight, 4.0);
      expect(entity.dimensions?.width, 15.14);
      expect(entity.dimensions?.height, 13.08);
      expect(entity.dimensions?.depth, 22.99);
      expect(entity.dimensions?.formatted, '15.1 W × 13.1 H × 23.0 D cm');
      expect(entity.reviews.length, 2);
      expect(entity.reviews.first.reviewerName, 'Liam Garcia');
      expect(entity.reviews.first.date, isNotNull);
      expect(entity.meta?.barcode, '5784719087687');
      expect(entity.meta?.createdAt, isNotNull);
      expect(entity.galleryImages.length, 1);
    });

    test('safely handles null, missing, and invalid date fields', () {
      final model = ProductModel.fromJson(TestFixtures.minimalProductJson);
      final entity = model.toDomain();

      expect(entity.id, 2);
      expect(entity.title, 'Untitled Product');
      expect(entity.description, '');
      expect(entity.category, 'general');
      expect(entity.price, 25.0);
      expect(entity.discountPercentage, 0.0);
      expect(entity.rating, 0.0);
      expect(entity.stock, 0);
      expect(entity.tags, isEmpty);
      expect(entity.images, isEmpty);
      expect(entity.reviews.length, 1);
      expect(entity.reviews.first.reviewerName, 'Verified Buyer');
      expect(entity.reviews.first.date, isNull);
    });

    test('parses CategoryModel from both Map and String', () {
      final fromMap = CategoryModel.fromDynamic({
        'slug': 'smartphones',
        'name': 'Smartphones',
        'url': 'https://dummyjson.com/products/category/smartphones',
      });
      expect(fromMap.slug, 'smartphones');
      expect(fromMap.name, 'Smartphones');

      final fromString = CategoryModel.fromDynamic('laptops');
      expect(fromString.slug, 'laptops');
      expect(fromString.name, 'laptops');
    });
  });
}
