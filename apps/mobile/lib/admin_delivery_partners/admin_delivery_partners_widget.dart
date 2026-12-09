import 'package:flutter/material.dart';
import '/services/api_client.dart' as api;

class AdminDeliveryPartnersWidget extends StatefulWidget {
  const AdminDeliveryPartnersWidget({super.key});
  static const routeName = 'AdminDeliveryPartners';
  static const routePath = '/adminDeliveryPartners';

  @override
  State<AdminDeliveryPartnersWidget> createState() =>
      _AdminDeliveryPartnersWidgetState();
}

class _AdminDeliveryPartnersWidgetState
    extends State<AdminDeliveryPartnersWidget> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _partners = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await api.ApiClient.get('/admin/delivery-partners');
      if (!mounted) return;
      setState(() {
        _partners = (result as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _setStatus(String id, String status) async {
    try {
      await api.ApiClient.patch(
          '/admin/delivery-partners/${Uri.encodeComponent(id)}/status',
          body: {'status': status});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Courier status updated: $status')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update courier: $e')));
    }
  }

  String _value(dynamic value) =>
      value == null || '$value'.trim().isEmpty ? '—' : '$value';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery partners'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh))
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                            onPressed: _load, child: const Text('Retry'))
                      ])))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _partners.isEmpty
                      ? ListView(children: const [
                          SizedBox(height: 180),
                          Center(child: Text('No courier applications yet.'))
                        ])
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _partners.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final p = _partners[index];
                            final id = _value(p['user_id']);
                            final status = _value(p['status']);
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Expanded(
                                            child: Text(
                                                _value(p['display_name']),
                                                style: theme
                                                    .textTheme.titleMedium)),
                                        Chip(label: Text(status))
                                      ]),
                                      Text(
                                          'Phone: ${_value(p['phone_number'])}'),
                                      Text(
                                          'Vehicle: ${_value(p['vehicle_type'])}'),
                                      Text(
                                          'Applied: ${_value(p['created_at'])}',
                                          style: theme.textTheme.bodySmall),
                                      const SizedBox(height: 12),
                                      Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            if (status == 'pending' ||
                                                status == 'rejected')
                                              FilledButton.icon(
                                                  onPressed: () => _setStatus(
                                                      id, 'approved'),
                                                  icon: const Icon(Icons.check),
                                                  label: const Text('Approve')),
                                            if (status == 'pending' ||
                                                status == 'approved')
                                              OutlinedButton(
                                                  onPressed: () => _setStatus(
                                                      id, 'rejected'),
                                                  child: const Text('Reject')),
                                            if (status == 'approved')
                                              OutlinedButton(
                                                  onPressed: () => _setStatus(
                                                      id, 'suspended'),
                                                  child: const Text('Suspend')),
                                            if (status == 'suspended')
                                              FilledButton(
                                                  onPressed: () => _setStatus(
                                                      id, 'approved'),
                                                  child:
                                                      const Text('Reinstate')),
                                          ]),
                                    ]),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
