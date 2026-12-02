abstract final class Formatters {
  /// Formats a price value into USD currency string, e.g. `$29.99`.
  static String formatPrice(double price) {
    final normalized = price < 0 ? 0.0 : price;
    return '\$${normalized.toStringAsFixed(2)}';
  }

  /// Calculates original price before discount given discounted [price] and
  /// [discountPercentage]. Returns null if discount is <= 0 or >= 100.
  static double? calculateOriginalPrice({
    required double price,
    required double discountPercentage,
  }) {
    if (discountPercentage <= 0 || discountPercentage >= 100) {
      return null;
    }
    final original = price / (1 - (discountPercentage / 100));
    return double.parse(original.toStringAsFixed(2));
  }

  /// Formats discount percentage as a compact badge label, e.g. `-12%`.
  static String formatDiscountBadge(double discountPercentage) {
    return '-${discountPercentage.round()}%';
  }

  /// Formats discount percentage as an OFF pill label, e.g. `30% OFF`.
  static String formatDiscountOff(double discountPercentage) {
    return '${discountPercentage.round()}% OFF';
  }

  /// Formats category slug into readable title case, e.g. `mens-shirts` -> `Mens Shirts`.
  static String formatCategoryName(String slug) {
    if (slug.trim().isEmpty) return '';
    return slug
        .split(RegExp(r'[-_\s]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (word) =>
              '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  /// Formats a DateTime into a clean readable date, e.g. `May 23, 2024`.
  static String formatDate(DateTime? date) {
    if (date == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = date.toLocal();
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }
}
