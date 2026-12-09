import 'package:flutter/material.dart';
import '/services/api_client.dart';

class DeliveryPartnerWidget extends StatefulWidget {
  const DeliveryPartnerWidget({super.key});
  static const String routeName = 'DeliveryPartner';
  static const String routePath = '/deliveryPartner';
  @override
  State<DeliveryPartnerWidget> createState() => _DeliveryPartnerWidgetState();
}

class _DeliveryPartnerWidgetState extends State<DeliveryPartnerWidget> {
  List<Map<String, dynamic>> jobs = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await ApiClient.get('/delivery/jobs') as List;
      jobs = result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) { error = e.toString(); }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _apply() async {
    final vehicle = TextEditingController();
    try {
      final submit = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Apply as delivery partner'),
          content: TextField(controller: vehicle, decoration: const InputDecoration(labelText: 'Vehicle type (optional)')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Submit')),
          ],
        ),
      );
      if (submit != true) return;
      await ApiClient.post('/delivery-partners/apply', body: {'vehicle_type': vehicle.text.trim().isEmpty ? null : vehicle.text.trim()});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Application submitted. Admin approval is required before taking jobs.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Application failed: $e')));
    } finally { vehicle.dispose(); }
  }

  Future<void> _action(String id, String action) async {
    try {
      if (action == 'complete') {
        final controller = TextEditingController();
        final code = await showDialog<String>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Confirm buyer handover'),
            content: TextField(controller: controller, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'Six-digit buyer code')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text('Verify')),
            ],
          ),
        );
        controller.dispose();
        if (code == null || code.length != 6) return;
        await ApiClient.post('/orders/$id/delivery/complete', body: {'code': code});
      } else {
        await ApiClient.post('/orders/$id/delivery/$action');
      }
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delivery update failed: $e')));
    }
  }

  Widget _actionButton(Map<String, dynamic> job) {
    final status = job['delivery_status']?.toString();
    final id = job['id'].toString();
    if (status == 'assigned') return FilledButton(onPressed: () => _action(id, 'accept'), child: const Text('Accept job'));
    if (status == 'accepted') return FilledButton(onPressed: () => _action(id, 'pickup'), child: const Text('Confirm pickup'));
    if (status == 'picked_up') return FilledButton(onPressed: () => _action(id, 'out-for-delivery'), child: const Text('Start delivery'));
    if (status == 'out_for_delivery') return FilledButton(onPressed: () => _action(id, 'complete'), child: const Text('Complete with buyer code'));
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Delivery partner'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
    body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Apply to become a delivery partner. Admin approval is required before jobs are available. Buyer and seller agree delivery fees directly; ZanNext does not collect money.'),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: _apply, icon: const Icon(Icons.delivery_dining), label: const Text('Apply / update application')),
        const SizedBox(height: 20),
        Text('Assigned jobs', style: Theme.of(context).textTheme.titleLarge),
        if (error != null) Text('Jobs unavailable: $error'),
        if (jobs.isEmpty && error == null) const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('No active assigned jobs.')),
        ...jobs.map((job) => Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(job['product_name']?.toString() ?? 'Order', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(job['address']?.toString() ?? 'Address not provided'),
            Text('Buyer: ${job['buyer_name'] ?? 'Buyer'} • ${job['buyer_phone'] ?? 'No phone'}'),
            Text('Status: ${job['delivery_status']}'),
            Text('Agreed fee: ${job['delivery_fee'] ?? '—'} ${job['delivery_fee_currency'] ?? 'TZS'}'),
            const SizedBox(height: 10),
            _actionButton(job),
          ]),
        ))),
      ]),
    ),
  );
}
