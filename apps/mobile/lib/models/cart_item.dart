class CartItem {
  final String id;
  final String productId;
  final String? productName;
  final String? sellerId;
  final String? sellerName;
  final double price;
  final List<String> images;
  final int quantity;
  final int stock;
  final String? status;

  const CartItem({
    required this.id,
    required this.productId,
    required this.price,
    required this.quantity,
    required this.stock,
    this.productName,
    this.sellerId,
    this.sellerName,
    this.images = const [],
    this.status,
  });

  bool get isAvailable => status == 'active' && stock >= quantity;
  double get lineTotal => price * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: json['id'] as String,
        productId: json['product_id'] as String,
        productName: json['product_name'] as String?,
        sellerId: json['seller_id'] as String?,
        sellerName: json['seller_name'] as String?,
        price: (json['price'] as num?)?.toDouble() ?? 0,
        images:
            (json['images'] as List?)?.whereType<String>().toList() ?? const [],
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        stock: (json['stock'] as num?)?.toInt() ?? 0,
        status: json['status'] as String?,
      );
}
