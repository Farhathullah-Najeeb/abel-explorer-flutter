class ProductDimensions {
  const ProductDimensions({
    this.width,
    this.height,
    this.depth,
  });

  final double? width;
  final double? height;
  final double? depth;

  String get formatted {
    final parts = <String>[];
    if (width != null) parts.add('${width!.toStringAsFixed(1)} W');
    if (height != null) parts.add('${height!.toStringAsFixed(1)} H');
    if (depth != null) parts.add('${depth!.toStringAsFixed(1)} D');
    if (parts.isEmpty) return '';
    return '${parts.join(' × ')} cm';
  }
}

class ProductReview {
  const ProductReview({
    required this.rating,
    required this.comment,
    required this.reviewerName,
    this.date,
    this.reviewerEmail,
  });

  final int rating;
  final String comment;
  final String reviewerName;
  final DateTime? date;
  final String? reviewerEmail;
}

class ProductMeta {
  const ProductMeta({
    this.createdAt,
    this.updatedAt,
    this.barcode,
    this.qrCode,
  });

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? barcode;
  final String? qrCode;
}

class ProductCategory {
  const ProductCategory({
    required this.slug,
    required this.name,
    this.url,
  });

  final String slug;
  final String name;
  final String? url;
}

enum ProductSortOption {
  defaultSort('Featured', null, null),
  priceAsc('Price: Low to High', 'price', 'asc'),
  priceDesc('Price: High to Low', 'price', 'desc'),
  ratingDesc('Top Rated', 'rating', 'desc');

  const ProductSortOption(this.label, this.sortBy, this.order);

  final String label;
  final String? sortBy;
  final String? order;
}

class Product {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.discountPercentage,
    required this.rating,
    required this.stock,
    required this.tags,
    required this.images,
    required this.reviews,
    this.brand,
    this.sku,
    this.weight,
    this.dimensions,
    this.warrantyInformation,
    this.shippingInformation,
    this.availabilityStatus,
    this.returnPolicy,
    this.minimumOrderQuantity,
    this.thumbnail,
    this.meta,
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double discountPercentage;
  final double rating;
  final int stock;
  final List<String> tags;
  final String? brand;
  final String? sku;
  final double? weight;
  final ProductDimensions? dimensions;
  final String? warrantyInformation;
  final String? shippingInformation;
  final String? availabilityStatus;
  final String? returnPolicy;
  final int? minimumOrderQuantity;
  final String? thumbnail;
  final List<String> images;
  final List<ProductReview> reviews;
  final ProductMeta? meta;

  List<String> get galleryImages {
    final result = <String>[];
    for (final image in images) {
      if (image.trim().isNotEmpty && !result.contains(image)) {
        result.add(image);
      }
    }
    if (result.isEmpty && thumbnail != null && thumbnail!.trim().isNotEmpty) {
      result.add(thumbnail!);
    }
    return result;
  }
}

class PaginatedProducts {
  const PaginatedProducts({
    required this.products,
    required this.total,
    required this.skip,
    required this.limit,
    this.isFromCache = false,
  });

  final List<Product> products;
  final int total;
  final int skip;
  final int limit;
  final bool isFromCache;

  bool get hasMore => skip + products.length < total;
}
