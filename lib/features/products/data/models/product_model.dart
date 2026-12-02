import 'package:freezed_annotation/freezed_annotation.dart';
import '../../domain/entities/product.dart';

part 'product_model.freezed.dart';
part 'product_model.g.dart';

class NullableDateTimeConverter implements JsonConverter<DateTime?, Object?> {
  const NullableDateTimeConverter();

  @override
  DateTime? fromJson(Object? json) {
    if (json == null) return null;
    if (json is String && json.trim().isNotEmpty) {
      return DateTime.tryParse(json.trim());
    }
    return null;
  }

  @override
  Object? toJson(DateTime? object) => object?.toIso8601String();
}

@freezed
abstract class DimensionsModel with _$DimensionsModel {
  const DimensionsModel._();

  const factory DimensionsModel({
    double? width,
    double? height,
    double? depth,
  }) = _DimensionsModel;

  factory DimensionsModel.fromJson(Map<String, dynamic> json) =>
      _$DimensionsModelFromJson(json);

  ProductDimensions toDomain() => ProductDimensions(
        width: width,
        height: height,
        depth: depth,
      );
}

@freezed
abstract class ReviewModel with _$ReviewModel {
  const ReviewModel._();

  const factory ReviewModel({
    @Default(0) int rating,
    @Default('') String comment,
    @NullableDateTimeConverter() DateTime? date,
    @Default('Verified Buyer') String reviewerName,
    String? reviewerEmail,
  }) = _ReviewModel;

  factory ReviewModel.fromJson(Map<String, dynamic> json) =>
      _$ReviewModelFromJson(json);

  ProductReview toDomain() => ProductReview(
        rating: rating,
        comment: comment,
        date: date,
        reviewerName: reviewerName,
        reviewerEmail: reviewerEmail,
      );
}

@freezed
abstract class ProductMetaModel with _$ProductMetaModel {
  const ProductMetaModel._();

  const factory ProductMetaModel({
    @NullableDateTimeConverter() DateTime? createdAt,
    @NullableDateTimeConverter() DateTime? updatedAt,
    String? barcode,
    String? qrCode,
  }) = _ProductMetaModel;

  factory ProductMetaModel.fromJson(Map<String, dynamic> json) =>
      _$ProductMetaModelFromJson(json);

  ProductMeta toDomain() => ProductMeta(
        createdAt: createdAt,
        updatedAt: updatedAt,
        barcode: barcode,
        qrCode: qrCode,
      );
}

@freezed
abstract class ProductModel with _$ProductModel {
  const ProductModel._();

  const factory ProductModel({
    required int id,
    @Default('Untitled Product') String title,
    @Default('') String description,
    @Default('general') String category,
    @Default(0.0) double price,
    @Default(0.0) double discountPercentage,
    @Default(0.0) double rating,
    @Default(0) int stock,
    @Default(<String>[]) List<String> tags,
    String? brand,
    String? sku,
    double? weight,
    DimensionsModel? dimensions,
    String? warrantyInformation,
    String? shippingInformation,
    String? availabilityStatus,
    String? returnPolicy,
    int? minimumOrderQuantity,
    String? thumbnail,
    @Default(<String>[]) List<String> images,
    @Default(<ReviewModel>[]) List<ReviewModel> reviews,
    ProductMetaModel? meta,
  }) = _ProductModel;

  factory ProductModel.fromJson(Map<String, dynamic> json) =>
      _$ProductModelFromJson(json);

  Product toDomain() => Product(
        id: id,
        title: title,
        description: description,
        category: category,
        price: price,
        discountPercentage: discountPercentage,
        rating: rating,
        stock: stock,
        tags: tags,
        brand: brand,
        sku: sku,
        weight: weight,
        dimensions: dimensions?.toDomain(),
        warrantyInformation: warrantyInformation,
        shippingInformation: shippingInformation,
        availabilityStatus: availabilityStatus,
        returnPolicy: returnPolicy,
        minimumOrderQuantity: minimumOrderQuantity,
        thumbnail: thumbnail,
        images: images,
        reviews: reviews.map((r) => r.toDomain()).toList(),
        meta: meta?.toDomain(),
      );
}

@freezed
abstract class ProductsResponseModel with _$ProductsResponseModel {
  const ProductsResponseModel._();

  const factory ProductsResponseModel({
    @Default(<ProductModel>[]) List<ProductModel> products,
    @Default(0) int total,
    @Default(0) int skip,
    @Default(0) int limit,
  }) = _ProductsResponseModel;

  factory ProductsResponseModel.fromJson(Map<String, dynamic> json) =>
      _$ProductsResponseModelFromJson(json);

  PaginatedProducts toDomain({bool isFromCache = false}) => PaginatedProducts(
        products: products.map((p) => p.toDomain()).toList(),
        total: total,
        skip: skip,
        limit: limit,
        isFromCache: isFromCache,
      );
}

@freezed
abstract class CategoryModel with _$CategoryModel {
  const CategoryModel._();

  const factory CategoryModel({
    required String slug,
    required String name,
    String? url,
  }) = _CategoryModel;

  factory CategoryModel.fromJson(Map<String, dynamic> json) =>
      _$CategoryModelFromJson(json);

  factory CategoryModel.fromDynamic(Object? raw) {
    if (raw is Map<String, dynamic>) {
      return CategoryModel.fromJson(raw);
    }
    final slug = raw?.toString() ?? '';
    return CategoryModel(slug: slug, name: slug);
  }

  ProductCategory toDomain() => ProductCategory(
        slug: slug,
        name: name,
        url: url,
      );
}
