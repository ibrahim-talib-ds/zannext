import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/cart_item.dart';
import '../repositories/cart_repository.dart';
import '../services/api_client.dart';
import '../flutter_flow/internationalization.dart';

class CartWidget extends StatefulWidget {
  const CartWidget({super.key, this.onContinueShopping});

  final VoidCallback? onContinueShopping;
  static const String routeName = 'Cart';

  @override
  State<CartWidget> createState() => _CartWidgetState();
}

class _CartWidgetState extends State<CartWidget> {
  late Future<List<CartItem>> _cartFuture;
  final _money = NumberFormat('#,##0', 'en_US');

  @override
  void initState() {
    super.initState();
    _cartFuture = CartRepository.list();
  }

  void _reload() {
    setState(() => _cartFuture = CartRepository.list());
  }

  String _price(double value) => 'TZS ${_money.format(value)}';

  void _showError(Object error) {
    final message = error is ApiException
        ? error.message
        : 'Something went wrong. Please try again.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changeQuantity(CartItem item, int quantity) async {
    try {
      await CartRepository.updateQuantity(item.id, quantity);
      _reload();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _remove(CartItem item) async {
    try {
      await CartRepository.remove(item.id);
      _reload();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _clearCart() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear your cart?'),
        content: const Text('All items will be removed from your cart.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep items')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Clear cart')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await CartRepository.clear();
      _reload();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _checkout() async {
    final formKey = GlobalKey<FormState>();
    final phone = TextEditingController();
    final address = TextEditingController();
    final notes = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(FFLocalizations.of(context).getText('cart_delivery_arrangement')),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'Phone number', hintText: '+255...'),
                    validator: (value) =>
                        (value == null || value.trim().length < 7)
                            ? 'Enter a valid phone number'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: address,
                    minLines: 2,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Delivery address'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Enter your delivery address'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notes,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Delivery notes (optional)'),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      FFLocalizations.of(context).getText('cart_payment_notice'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Place orders'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await CartRepository.checkout(
          buyerPhone: phone.text.trim(),
          address: address.text.trim(),
          buyerNotes: notes.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(FFLocalizations.of(context).getText('cart_request_success'))),
        );
        _reload();
      } catch (error) {
        _showError(error);
      }
    }
    phone.dispose();
    address.dispose();
    notes.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Your cart'),
        actions: [
          IconButton(
            tooltip: 'Clear cart',
            onPressed: _clearCart,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<List<CartItem>>(
        future: _cartFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is ApiException && error.statusCode == 401
                ? 'Sign in to view and manage your cart.'
                : 'Your cart could not be loaded.';
            return _messageState(message,
                action: TextButton(
                    onPressed: _reload, child: const Text('Try again')));
          }
          final items = snapshot.data ?? const <CartItem>[];
          if (items.isEmpty) {
            return _messageState(
              'Your cart is empty',
              subtitle:
                  'Add products you want to buy and they will appear here.',
              action: OutlinedButton.icon(
                onPressed: widget.onContinueShopping,
                icon: const Icon(Icons.storefront_outlined),
                label: const Text('Continue shopping'),
              ),
            );
          }

          final total =
              items.fold<double>(0, (sum, item) => sum + item.lineTotal);
          final canCheckout = items.every((item) => item.isAvailable);
          final width = MediaQuery.sizeOf(context).width;
          final desktop = width >= 900;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: desktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 7,
                              child: _itemsList(items),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 3,
                              child: _summary(total, items.length, canCheckout),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Expanded(child: _itemsList(items)),
                            const SizedBox(height: 12),
                            _summary(total, items.length, canCheckout),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _itemsList(List<CartItem> items) => ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _itemCard(items[index]),
      );

  Widget _itemCard(CartItem item) {
    final theme = Theme.of(context);
    final image = item.images.isNotEmpty ? item.images.first : null;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withOpacity(0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 92,
                height: 92,
                child: image == null
                    ? Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.image_outlined, size: 30))
                    : Image.network(image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: const Icon(Icons.broken_image_outlined,
                                  size: 30),
                            )),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.productName ?? 'Product unavailable',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  if (item.sellerName != null) ...[
                    const SizedBox(height: 3),
                    Text('Seller: ${item.sellerName}',
                        style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 6),
                  Text(_price(item.price),
                      style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (!item.isAvailable)
                    Text(
                        item.status != 'active'
                            ? 'No longer available'
                            : 'Only ${item.stock} left in stock',
                        style: TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600))
                  else
                    Row(
                      children: [
                        _quantityButton(
                            Icons.remove,
                            item.quantity > 1
                                ? () => _changeQuantity(item, item.quantity - 1)
                                : null),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('${item.quantity}',
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        _quantityButton(
                            Icons.add,
                            item.quantity < item.stock
                                ? () => _changeQuantity(item, item.quantity + 1)
                                : null),
                        const Spacer(),
                        Text(_price(item.lineTotal),
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                      ],
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove item',
              onPressed: () => _remove(item),
              icon: Icon(Icons.close_rounded, color: theme.colorScheme.error),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quantityButton(IconData icon, VoidCallback? onPressed) => SizedBox(
        width: 32,
        height: 32,
        child: IconButton.filledTonal(
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          icon: Icon(icon, size: 17),
        ),
      );

  Widget _summary(double total, int itemCount, bool canCheckout) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.dividerColor.withOpacity(0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Order summary',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(children: [
              const Text('Items'),
              const Spacer(),
              Text('$itemCount')
            ]),
            const SizedBox(height: 10),
            Row(children: [
              const Text('Subtotal'),
              const Spacer(),
              Text(_price(total),
                  style: const TextStyle(fontWeight: FontWeight.w700))
            ]),
            const SizedBox(height: 8),
            Text(FFLocalizations.of(context).getText('cart_delivery_fee_notice'),
                style: theme.textTheme.bodySmall),
            const Divider(height: 24),
            Row(children: [
              Text('Total',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(_price(total),
                  style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: canCheckout ? _checkout : null,
              icon: const Icon(Icons.lock_outline_rounded),
              label: Text(FFLocalizations.of(context).getText('cart_request_button')),
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
            ),
            if (!canCheckout) ...[
              const SizedBox(height: 8),
              Text('Remove unavailable items or reduce quantities to continue.',
                  style:
                      TextStyle(color: theme.colorScheme.error, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _messageState(String title, {String? subtitle, Widget? action}) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shopping_bag_outlined, size: 52),
              const SizedBox(height: 14),
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(subtitle, textAlign: TextAlign.center),
              ],
              if (action != null) ...[const SizedBox(height: 18), action],
            ],
          ),
        ),
      );
}
