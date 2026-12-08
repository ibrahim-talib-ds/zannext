import '../models/cart_item.dart';
import '../services/api_client.dart';

class CartRepository {
  static Future<List<CartItem>> list() async {
    final result = await ApiClient.get('/cart') as List;
    return result
        .map((row) => CartItem.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  static Future<void> add(String productId, {int quantity = 1}) async {
    await ApiClient.post('/cart/items', body: {
      'product_id': productId,
      'quantity': quantity,
    });
  }

  static Future<void> updateQuantity(String itemId, int quantity) async {
    await ApiClient.patch('/cart/items/$itemId', body: {'quantity': quantity});
  }

  static Future<void> remove(String itemId) async {
    await ApiClient.delete('/cart/items/$itemId');
  }

  static Future<void> clear() async {
    await ApiClient.delete('/cart');
  }

  static Future<Map<String, dynamic>> checkout({
    required String buyerPhone,
    required String address,
    String? buyerNotes,
  }) async {
    final result = await ApiClient.post('/cart/checkout', body: {
      'buyer_phone': buyerPhone,
      'address': address,
      if (buyerNotes != null && buyerNotes.trim().isNotEmpty)
        'buyer_notes': buyerNotes.trim(),
    });
    return result as Map<String, dynamic>;
  }
}
