# Product Explorer

A production-quality Flutter e-commerce product discovery application built with feature-first Clean Architecture, Riverpod state management, Dio networking, GoRouter navigation, Freezed immutable models, and Hive CE offline caching.

---

## 1. Project Overview

**Product Explorer** enables users to browse, search, filter, sort, and inspect a live product catalog powered by the [DummyJSON Products API](https://dummyjson.com/docs/products). Designed with a minimalist commercial retail aesthetic, the app delivers responsive layouts, skeleton loading states, graceful error recovery, and seamless offline access to previously fetched products.

---

## 2. Features

- **Product Discovery Grid**: Responsive multi-column product catalog with consistent card heights, `BoxFit.contain` image framing, discount badges, low/out-of-stock indicators, ratings, and pricing hierarchy.
- **Debounced Search**: Real-time debounced search (`400ms`) with loading indicator, clear action, and empty-result state.
- **Dynamic Category Filtering**: Horizontal scrollable category chips and a dedicated **Explore Categories** screen fetched dynamically from `/products/categories`, plus an `All` filter.
- **Multi-Criteria Sorting**: Sort by Default, Price (Low to High), Price (High to Low), and Top Rated.
- **Infinite Scroll Pagination**: Automatic `limit`/`skip` pagination with duplicate-request prevention, ID deduplication, bottom loading indicator, retry on pagination error, and end-of-catalog indicator.
- **Pull-to-Refresh**: Refresh catalog data at any time.
- **Rich Product Details**: Interactive `PageView` image gallery with thumbnail strip, brand/SKU/availability metadata, calculated pre-discount pricing, expandable description, full specifications, and customer reviews.
- **Shopping Bag & Wishlist**: Saved wishlist tab with live count badge and Hive CE persistence, plus a full Shopping Bag screen with stock-aware quantity controls, dynamic subtotal/discount calculations, Hive CE persistence, and demo checkout notice.
- **Profile Overview**: Displays live online/offline status, wishlist & bag statistics, quick navigation, and storefront refresh.
- **Offline Support (Hive CE)**: Caches paginated product lists, individual product details, categories, and cart items locally. Automatically falls back to cached data when offline, displays a clear offline indicator banner, and auto-refreshes when connectivity returns.

---

## 3. Technology Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (3.41.x, Material 3, Null Safety) |
| **State Management** | `flutter_riverpod` (`AsyncNotifier`, `FutureProvider`, `StreamProvider`) |
| **Networking** | `dio` (interceptors, timeouts, centralized `ApiException` mapping) |
| **Navigation** | `go_router` (declarative, deep-link-friendly `/products/:id`) |
| **Offline Persistence** | `hive_ce` & `hive_ce_flutter` |
| **Models & Serialization** | `freezed`, `json_serializable`, `json_annotation` |
| **Image Caching** | `cached_network_image` |
| **Typography** | `google_fonts` (`Inter` with system fallback) |
| **Connectivity** | `connectivity_plus` |
| **Testing** | `flutter_test`, `mocktail` |

---

## 4. Architecture Overview

The application follows **Feature-First Clean Architecture** with strict separation of concerns:

- **Presentation Layer**: Screens, reusable UI components, and Riverpod notifiers/providers. Widgets contain zero business or networking logic.
- **Domain Layer**: Pure Dart entities (`Product`, `ProductDimensions`, `ProductReview`, `ProductMeta`, `ProductCategory`, `PaginatedProducts`, `ProductSortOption`), repository contracts (`ProductRepository`), and single-responsibility use cases (`GetProducts`, `GetProductDetails`, `SearchProducts`, `GetCategories`).
- **Data Layer**: Freezed/JSON DTOs with defensive null/date parsing, `ProductRemoteDataSource` (Dio), `ProductLocalDataSource` (Hive CE), and `ProductRepositoryImpl` coordinating network, cache fallback, and `Failure` mapping.
- **Core & App Layer**: Design tokens (`AppColors`, `AppTypography`, `AppSpacing`, `AppTheme`), `DioClient`, `NetworkInfo`, `LocalStorageService`, `Formatters`, `GoRouter` configuration, and shared loading/empty/error widgets.

---

## 5. Folder Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router/
│   │   └── app_router.dart
│   └── theme/
│       ├── app_colors.dart
│       ├── app_spacing.dart
│       ├── app_theme.dart
│       └── app_typography.dart
├── core/
│   ├── constants/
│   │   └── api_constants.dart
│   ├── error/
│   │   └── failures.dart
│   ├── network/
│   │   ├── api_exception.dart
│   │   ├── dio_client.dart
│   │   └── network_info.dart
│   ├── storage/
│   │   └── local_storage_service.dart
│   ├── utils/
│   │   ├── app_logger.dart
│   │   └── formatters.dart
│   └── widgets/
│       ├── app_empty_widget.dart
│       ├── app_error_widget.dart
│       └── app_loader.dart
└── features/
    └── products/
        ├── data/
        │   ├── datasources/
        │   │   ├── product_local_datasource.dart
        │   │   └── product_remote_datasource.dart
        │   ├── models/
        │   │   ├── product_model.dart
        │   │   ├── product_model.freezed.dart
        │   │   └── product_model.g.dart
        │   └── repositories/
        │       └── product_repository_impl.dart
        ├── domain/
        │   ├── entities/
        │   │   └── product.dart
        │   ├── repositories/
        │   │   └── product_repository.dart
        │   └── usecases/
        │       ├── get_categories.dart
        │       ├── get_product_details.dart
        │       ├── get_products.dart
        │       └── search_products.dart
        └── presentation/
            ├── providers/
            │   └── product_providers.dart
            ├── screens/
            │   ├── cart_screen.dart
            │   ├── categories_screen.dart
            │   ├── product_details_screen.dart
            │   ├── product_list_screen.dart
            │   ├── profile_screen.dart
            │   └── splash_screen.dart
            └── widgets/
                ├── category_filter.dart
                ├── floating_nav_bar.dart
                ├── product_card.dart
                ├── product_grid.dart
                ├── product_image_gallery.dart
                ├── product_price.dart
                ├── product_rating.dart
                └── product_search_bar.dart
```

---

## 6. API Integration Details

Base URL: `https://dummyjson.com`

| Feature | Endpoint |
|---|---|
| Product list & pagination | `GET /products?limit=10&skip=0` |
| Sorting | `GET /products?sortBy=price&order=asc` |
| Product details | `GET /products/{id}` |
| Search | `GET /products/search?q={query}` |
| Categories | `GET /products/categories` |
| Filter by category | `GET /products/category/{category}` |

`DioClient` configures `15s` connect/receive timeouts, JSON headers, request/response/error logging, and centralized `ApiException.fromDioException` mapping.

---

## 7. State Management Approach

- **`productListProvider` (`AsyncNotifierProvider`)**: Manages immutable `ProductListState` (products, `total`, `hasMore`, `isLoadingMore`, `paginationError`, `isFromCache`, `selectedCategory`, `searchQuery`, `sortOption`). Uses a monotonic `_requestToken` to discard stale concurrent responses and deduplicates paginated items by product `id`.
- **`categoriesProvider` (`FutureProvider`)**: Fetches and caches category metadata independently.
- **`productDetailsProvider` (`FutureProvider.autoDispose.family`)**: Fetches product details by `id` and disposes cleanly when leaving the screen.

---

## 8. Offline Caching Explanation

1. `LocalStorageService` initializes Hive CE boxes (`products_cache_box` and `metadata_cache_box`) at startup with graceful error handling.
2. Every successful remote page fetch caches the paginated response keyed by `(category, searchQuery, sortOption, skip)` and also caches each individual product by `product_{id}`.
3. When `NetworkInfo.isConnected` is `false` or a network/timeout `ApiException` occurs, `ProductRepositoryImpl` transparently serves cached data with `isFromCache = true`.
4. The UI displays a clear offline banner and automatically refreshes when `connectivityStatusProvider` emits an online transition.

---

## 9. Setup Instructions

### Prerequisites
- Flutter SDK `>= 3.41.0` (Dart `>= 3.11.0`)
- Xcode (for iOS/macOS) or Android Studio (for Android)

### 10. Dependency Installation

```bash
flutter pub get
```

### 11. Code Generation Commands

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 12. Run Commands

```bash
flutter run
```

### 13. Testing & Static Analysis Commands

```bash
flutter analyze
flutter test
```

All unit, repository, provider, and widget tests run completely offline using mocked `Dio` adapters, mocked data sources, and deterministic fixtures.

---

## 14. Screenshots & App Icon

| App Icon | Splash Screen | Product Listing | Product Details |
| :---: | :---: | :---: | :---: |
| <img src="assets/images/app_logo.png" width="120" /> | <img src="docs/screenshots/splash.jpg" width="180" /> | <img src="docs/screenshots/product_list.jpg" width="180" /> | <img src="docs/screenshots/product_details.jpg" width="180" /> |

| Categories | Saved Wishlist | Profile | Shopping Bag |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/categories.jpg" width="180" /> | <img src="docs/screenshots/saved.jpg" width="180" /> | <img src="docs/screenshots/profile.jpg" width="180" /> | <img src="docs/screenshots/cart.jpg" width="180" /> |

---

## 15. Design Decisions

- **Deep-Link-First Navigation**: `/products/:id` passes only the product ID rather than serialized objects, ensuring deep links work reliably and details are always fresh or fetched from Hive cache.
- **Defensive JSON Parsing**: Custom `NullableDateTimeConverter` and `@Default` annotations prevent malformed or missing API fields from crashing deserialization.
- **Responsive Without ScreenUtil**: Uses Flutter's native `MediaQuery` breakpoints (2 columns on mobile, 3 on tablet, 4 on desktop) and `SliverGrid` for smooth scrolling without extra scaling dependencies.
