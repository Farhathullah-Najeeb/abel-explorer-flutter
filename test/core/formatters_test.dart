import 'package:flutter_test/flutter_test.dart';
import 'package:product_explorer/core/utils/formatters.dart';

void main() {
  group('Formatters', () {
    test('formatPrice formats positive, zero, and negative values', () {
      expect(Formatters.formatPrice(9.99), '\$9.99');
      expect(Formatters.formatPrice(100), '\$100.00');
      expect(Formatters.formatPrice(0), '\$0.00');
      expect(Formatters.formatPrice(-5), '\$0.00');
    });

    test('calculateOriginalPrice computes pre-discount price accurately', () {
      expect(
        Formatters.calculateOriginalPrice(price: 80, discountPercentage: 20),
        100.0,
      );
      expect(
        Formatters.calculateOriginalPrice(price: 9.99, discountPercentage: 0),
        isNull,
      );
      expect(
        Formatters.calculateOriginalPrice(price: 9.99, discountPercentage: 100),
        isNull,
      );
      expect(
        Formatters.calculateOriginalPrice(price: 9.99, discountPercentage: -5),
        isNull,
      );
    });

    test('formatDiscountBadge rounds percentage', () {
      expect(Formatters.formatDiscountBadge(10.48), '-10%');
      expect(Formatters.formatDiscountBadge(15.6), '-16%');
    });

    test('formatCategoryName converts slug to title case', () {
      expect(Formatters.formatCategoryName('mens-shirts'), 'Mens Shirts');
      expect(Formatters.formatCategoryName('beauty'), 'Beauty');
      expect(Formatters.formatCategoryName(''), '');
    });

    test('formatDate formats DateTime and handles null', () {
      expect(Formatters.formatDate(null), '');
      expect(
        Formatters.formatDate(DateTime.utc(2025, 4, 30)),
        'Apr 30, 2025',
      );
    });
  });
}
