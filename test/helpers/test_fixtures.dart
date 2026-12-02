import 'package:product_explorer/features/products/data/models/product_model.dart';
import 'package:product_explorer/features/products/domain/entities/product.dart';

abstract final class TestFixtures {
  static Map<String, dynamic> get fullProductJson => {
        'id': 1,
        'title': 'Essence Mascara Lash Princess',
        'description':
            'The Essence Mascara Lash Princess is a popular mascara known for its volumizing and lengthening effects. Achieve dramatic lashes with this long-lasting and cruelty-free formula.',
        'category': 'beauty',
        'price': 9.99,
        'discountPercentage': 10.48,
        'rating': 4.56,
        'stock': 99,
        'tags': ['beauty', 'mascara'],
        'brand': 'Essence',
        'sku': 'RCH45Q1A',
        'weight': 4,
        'dimensions': {
          'width': 15.14,
          'height': 13.08,
          'depth': 22.99,
        },
        'warrantyInformation': '1 week warranty',
        'shippingInformation': 'Ships in 3-5 business days',
        'availabilityStatus': 'In Stock',
        'reviews': [
          {
            'rating': 5,
            'comment': 'Very satisfied!',
            'date': '2025-04-30T09:41:02.053Z',
            'reviewerName': 'Liam Garcia',
            'reviewerEmail': 'liam.garcia@x.dummyjson.com',
          },
          {
            'rating': 4,
            'comment': 'Great quality for the price.',
            'date': '2025-04-28T11:20:00.000Z',
            'reviewerName': 'Ava Patel',
          },
        ],
        'returnPolicy': 'No return policy',
        'minimumOrderQuantity': 48,
        'meta': {
          'createdAt': '2025-04-30T09:41:02.053Z',
          'updatedAt': '2025-04-30T09:41:02.053Z',
          'barcode': '5784719087687',
          'qrCode': 'https://cdn.dummyjson.com/public/qr-code.png',
        },
        'images': [
          'https://cdn.dummyjson.com/product-images/beauty/essence-mascara-lash-princess/1.webp',
        ],
        'thumbnail':
            'https://cdn.dummyjson.com/product-images/beauty/essence-mascara-lash-princess/thumbnail.webp',
      };

  static Map<String, dynamic> get minimalProductJson => {
        'id': 2,
        'title': null,
        'description': null,
        'category': null,
        'price': 25,
        'discountPercentage': null,
        'rating': null,
        'stock': null,
        'tags': null,
        'images': null,
        'reviews': [
          {
            'rating': 3,
            'comment': 'Okay',
            'date': 'not-a-valid-date',
            'reviewerName': null,
          },
        ],
      };

  static Map<String, dynamic> get productsResponseJson => {
        'products': [
          fullProductJson,
          {
            ...fullProductJson,
            'id': 2,
            'title': 'Eyeshadow Palette with Mirror',
            'price': 19.99,
            'stock': 3,
            'availabilityStatus': 'Low Stock',
          },
        ],
        'total': 20,
        'skip': 0,
        'limit': 10,
      };

  static Product get sampleProduct =>
      ProductModel.fromJson(fullProductJson).toDomain();

  static Product get lowStockProduct => ProductModel.fromJson({
        ...fullProductJson,
        'id': 2,
        'title': 'Eyeshadow Palette with Mirror',
        'price': 19.99,
        'stock': 3,
        'availabilityStatus': 'Low Stock',
      }).toDomain();

  static List<ProductCategory> get sampleCategories => const [
        ProductCategory(slug: 'beauty', name: 'Beauty'),
        ProductCategory(slug: 'fragrances', name: 'Fragrances'),
        ProductCategory(slug: 'smartphones', name: 'Smartphones'),
      ];
}
