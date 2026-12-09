import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/services/api_client.dart' as zannext_api;
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/internationalization.dart';
import '/index.dart';
import 'package:flutter/material.dart';

import 'admin_dashboard_model.dart';
export 'admin_dashboard_model.dart';

/// Full Admin Dashboard — visible only to users with isAdmin: true.
class AdminDashboardWidget extends StatefulWidget {
  const AdminDashboardWidget({super.key});

  static String routeName = 'AdminDashboard';
  static String routePath = '/adminDashboard';

  @override
  State<AdminDashboardWidget> createState() => _AdminDashboardWidgetState();
}

class _AdminDashboardWidgetState extends State<AdminDashboardWidget> {
  late AdminDashboardModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  static const Color kGreen = Color(0xFF1B7A4E);
  static const Color kGreenDeep = Color(0xFF0A3A22);
  static const Color kRed = Color(0xFFDC0F0F);
  static const Color kAmber = Color(0xFFFFB300);
  static const Color kBlue = Color(0xFF3B82F6);
  static const Color kPurple = Color(0xFFAB47D0);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _bg     => _isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF5F7F8);
  Color get _card   => _isDark ? const Color(0xFF1C1C1E) : Colors.white;
  Color get _soft   => _isDark ? const Color(0xFF2A2A2C) : const Color(0xFFF0F2F5);
  Color get _text   => _isDark ? Colors.white : const Color(0xFF111827);
  Color get _muted  => _isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  Color get _border => _isDark ? const Color(0xFF2A2A2C) : const Color(0xFFE5E7EB);

  String _imgUrl(String? url) {
    final u = (url ?? '').trim();
    if (u.isEmpty) return '';
    return u.startsWith('http://') ? u.replaceFirst('http://', 'https://') : u;
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => AdminDashboardModel());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  bool get _isAdmin {
    return valueOrDefault<bool>(currentUserDocument?.isAdmin, false) == true;
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) {
      return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: kRed.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_outline_rounded,
                        color: kRed, size: 40),
                  ),
                  const SizedBox(height: 16),
                  Text(FFLocalizations.of(context).getText('ad_access_denied'),
                      style: TextStyle(
                        color: _text,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      )),
                  const SizedBox(height: 8),
                  Text(
                    FFLocalizations.of(context).getText('ad_access_denied_sub'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => context.safePop(),
                    child: Text(FFLocalizations.of(context).getText('ad_go_back'),
                        style: const TextStyle(
                          color: kGreen,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: _bg,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: RefreshIndicator(
                  color: kGreen,
                  onRefresh: () async => safeSetState(() {}),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).padding.bottom + 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatsGrid(),
                        const SizedBox(height: 20),
                        _buildQuickActions(),
                        const SizedBox(height: 24),
                        _buildSectionHeader(FFLocalizations.of(context).getText('ad_section_latest_orders'), trailing: FFLocalizations.of(context).getText('ad_view_all'),
                            onTrailingTap: () {
                          context.pushNamed(AdminOrdersWidget.routeName);
                        }),
                        _buildLatestOrders(),
                        const SizedBox(height: 24),
                        _buildSectionHeader(FFLocalizations.of(context).getText('ad_section_recent_users'), trailing: FFLocalizations.of(context).getText('ad_view_all'),
                            onTrailingTap: () {
                          context.pushNamed(AdminUsersWidget.routeName);
                        }),
                        _buildRecentUsers(),
                        const SizedBox(height: 24),
                        _buildSectionHeader(FFLocalizations.of(context).getText('ad_section_top_products')),
                        _buildTopProducts(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════
  Widget _buildHeader() {
    final topPad = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(8, topPad + 8, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kGreen, kGreenDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          FlutterFlowIconButton(
            borderColor: Colors.transparent,
            borderRadius: 24,
            borderWidth: 1,
            buttonSize: 44,
            fillColor: Colors.white.withOpacity(0.18),
            icon: const Icon(Icons.arrow_back_rounded,
                color: Colors.white, size: 22),
            onPressed: () => context.safePop(),
          ),
          const Spacer(),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(FFLocalizations.of(context).getText('ad_header_title'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  )),
              const SizedBox(height: 2),
              Text(FFLocalizations.of(context).getText('ad_header_sub'),
                  style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
          const Spacer(),
          StreamBuilder<int>(
            stream: Stream<int>.fromFuture(zannext_api.ApiClient
                .get('/admin/reports/pending-count')
                .then((v) => (v is num) ? v.toInt() : 0)
                .catchError((_) => 0)),
            builder: (context, snap) {
              final n = snap.data ?? 0;
              if (n == 0) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shield_rounded,
                          color: Colors.white, size: 12),
                      const SizedBox(width: 4),
                      Text(FFLocalizations.of(context).getText('ad_badge_admin'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          )),
                    ],
                  ),
                );
              }
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: kRed,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flag_rounded,
                        color: Colors.white, size: 12),
                    const SizedBox(width: 4),
                    Text('$n',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        )),
                    const SizedBox(width: 4),
                    Text(FFLocalizations.of(context).getText('ad_reports_label'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // STATS GRID
  // ═══════════════════════════════════════════════════════════
  Widget _buildStatsGrid() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _loadStats(),
        builder: (context, snap) {
          final stats = snap.data ?? const <String, dynamic>{};
          final users = (stats['users'] as int?) ?? 0;
          final products = (stats['products'] as int?) ?? 0;
          final orders = (stats['orders'] as int?) ?? 0;
          final unreadSupport = (stats['unread_support'] as int?) ?? 0;

          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _statCountCardStatic(
                      icon: Icons.people_alt_outlined,
                      color: kBlue,
                      label: FFLocalizations.of(context).getText('ad_total_users'),
                      count: users,
                      onTap: () => context.pushNamed(AdminUsersWidget.routeName),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statCountCardStatic(
                      icon: Icons.inventory_2_outlined,
                      color: kAmber,
                      label: FFLocalizations.of(context).getText('ad_products'),
                      count: products,
                      onTap: () => context.pushNamed(AdminProductsWidget.routeName),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _statCountCardStatic(
                      icon: Icons.shopping_bag_outlined,
                      color: kGreen,
                      label: FFLocalizations.of(context).getText('ad_orders'),
                      count: orders,
                      onTap: () => context.pushNamed(AdminOrdersWidget.routeName),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statCountCardStatic(
                      icon: Icons.support_agent_outlined,
                      color: unreadSupport > 0 ? kRed : kPurple,
                      label: unreadSupport > 0
                          ? '${FFLocalizations.of(context).getText('ad_support_new')} ($unreadSupport${FFLocalizations.of(context).getText('ad_support_new_suffix')})'
                          : FFLocalizations.of(context).getText('ad_support_chats'),
                      count: unreadSupport,
                      onTap: () => context.pushNamed(AdminSupportInboxWidget.routeName),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<Map<String, dynamic>> _loadStats() async {
    try {
      final result = await zannext_api.ApiClient.get('/admin/stats');
      return (result as Map).cast<String, dynamic>();
    } catch (_) {
      return const {};
    }
  }

  Widget _statCountCardStatic({
    required IconData icon,
    required Color color,
    required String label,
    required int count,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text('$count',
                style: TextStyle(
                  color: _text,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                )),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }



  // ═══════════════════════════════════════════════════════════
  // QUICK ACTIONS
  // ═══════════════════════════════════════════════════════════
  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(FFLocalizations.of(context).getText('ad_section_admin_tools')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _adminAction(
                  icon: Icons.support_agent_rounded,
                  color: kGreen,
                  label: FFLocalizations.of(context).getText('ad_action_support_inbox'),
                  onTap: () =>
                      context.pushNamed(AdminSupportInboxWidget.routeName),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _adminAction(
                  icon: Icons.verified_user_outlined,
                  color: kBlue,
                  label: FFLocalizations.of(context).getText('ad_action_sellers'),
                  onTap: () =>
                      context.pushNamed(AdminSellersWidget.routeName),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _adminAction(
                  icon: Icons.delivery_dining,
                  color: kBlue,
                  label: 'Delivery partners',
                  onTap: () =>
                      context.pushNamed(AdminDeliveryPartnersWidget.routeName),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _adminAction(
                  icon: Icons.flag_outlined,
                  color: kRed,
                  label: FFLocalizations.of(context).getText('ad_action_reports'),
                  onTap: () =>
                      context.pushNamed(AdminReportsWidget.routeName),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _adminAction(
                  icon: Icons.campaign_outlined,
                  color: kAmber,
                  label: FFLocalizations.of(context).getText('ad_action_broadcast'),
                  onTap: () =>
                      context.pushNamed(AdminBroadcastWidget.routeName),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature coming soon')),
    );
  }

  Widget _adminAction({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SECTION HEADER
  // ═══════════════════════════════════════════════════════════
  Widget _buildSectionHeader(
    String title, {
    String? trailing,
    VoidCallback? onTrailingTap,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: kGreen,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                color: _text,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              )),
          const Spacer(),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(
                trailing,
                style: const TextStyle(
                  color: kGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DELETE HELPERS
  // ═══════════════════════════════════════════════════════════
  Future<bool> _confirmDeleteOrder(String name) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(FFLocalizations.of(context).getText('ad_delete_order'),
            style: TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 16)),
        content: Text('"$name"${FFLocalizations.of(context).getText('ad_delete_suffix')}',
            style: TextStyle(color: _muted, fontSize: 13, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(FFLocalizations.of(context).getText('ad_cancel'), style: TextStyle(color: _muted, fontWeight: FontWeight.w600))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(FFLocalizations.of(context).getText('ad_delete'), style: const TextStyle(color: kRed, fontWeight: FontWeight.w800))),
        ],
      ),
    ) ?? false;
  }


  Future<bool> _confirmDeleteUser(String name) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(FFLocalizations.of(context).getText('ad_delete_user'),
            style: TextStyle(color: _text, fontWeight: FontWeight.w800, fontSize: 16)),
        content: Text('"$name" will be permanently removed.',
            style: TextStyle(color: _muted, fontSize: 13, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: _muted, fontWeight: FontWeight.w600))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: kRed, fontWeight: FontWeight.w800))),
        ],
      ),
    ) ?? false;
  }

  Future<void> _deleteUserDoc(Map<String, dynamic> user) async {
    final id = (user['id'] ?? '').toString();
    if (id.isEmpty) return;
    try {
      await zannext_api.ApiClient.delete('/admin/users/\$id');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(FFLocalizations.of(context).getText('ad_user_deleted')),
        backgroundColor: kGreen, behavior: SnackBarBehavior.floating,
      ));
      safeSetState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not remove: \$e'),
        backgroundColor: kRed, behavior: SnackBarBehavior.floating,
      ));
    }
  }

  // ═══════════════════════════════════════════════════════════
  // LATEST ORDERS
  // ═══════════════════════════════════════════════════════════
  Widget _buildLatestOrders() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FutureBuilder<List<dynamic>>(
        future: _loadRecentOrders(),
        builder: (context, snap) {
          if (!snap.hasData) return _loadingStrip();
          final docs = snap.data!;
          if (docs.isEmpty) return _emptyStrip(FFLocalizations.of(context).getText('ad_no_orders'));

          return Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: List.generate(docs.length, (i) {
                final data = docs[i] as Map<String, dynamic>;
                final name = (data['product_name'] ?? FFLocalizations.of(context).getText('ad_order_fallback')).toString();
                final status = (data['status'] ?? 'Pending').toString();
                final price = (data['price'] as num?)?.toDouble() ?? 0;
                final images = (data['item_images'] as List?) ?? [];

                return Column(
                  children: [
                    Dismissible(
                      key: ValueKey('dash_order_${data['id']}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 20, 0),
                        color: kRed,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 6),
                            Text(FFLocalizations.of(context).getText('ad_delete'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                          ],
                        ),
                      ),
                      confirmDismiss: (_) => _confirmDeleteOrder(name),
                      onDismissed: (_) => _deleteOrderById(data['id'] as String),
                      child: InkWell(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Order: $name')),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _soft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: images.isNotEmpty
                                  ? Image.network(
                                      _imgUrl(images.first.toString()),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Icon(Icons.image_not_supported_outlined,
                                              color: _muted, size: 18),
                                    )
                                  : Icon(Icons.shopping_bag_outlined,
                                      color: _muted, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: _text,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      )),
                                  const SizedBox(height: 2),
                                  Text(status,
                                      style: TextStyle(
                                        color: _statusColor(status),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      )),
                                ],
                              ),
                            ),
                            Text(
                              formatNumber(price,
                                  formatType: FormatType.decimal,
                                  decimalType: DecimalType.automatic,
                                  currency: 'TZS '),
                              style: const TextStyle(
                                color: kGreen,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ),
                    if (i < docs.length - 1)
                      Divider(height: 1, color: _border, indent: 68),
                  ],
                );
              }),
            ),
          );
        },
      ),
    );
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('deliver')) return kGreen;
    if (s.contains('way') || s.contains('ship')) return kBlue;
    if (s.contains('cancel')) return kRed;
    return kAmber;
  }

  // ═══════════════════════════════════════════════════════════
  // RECENT USERS
  // ═══════════════════════════════════════════════════════════
  Widget _buildRecentUsers() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FutureBuilder<List<dynamic>>(
        future: _loadRecentUsers(),
        builder: (context, snap) {
          if (!snap.hasData) return _loadingStrip();
          final docs = snap.data!;
          if (docs.isEmpty) return _emptyStrip(FFLocalizations.of(context).getText('ad_no_users'));

          return Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: List.generate(docs.length, (i) {
                final data = docs[i] as Map<String, dynamic>;
                final name = (data['display_name'] ?? FFLocalizations.of(context).getText('ad_user_fallback')).toString();
                final email = (data['email'] ?? '').toString();
                final photo = _imgUrl((data['photo_url'] ?? '').toString());
                final isAdminUser = (data['is_admin'] as bool?) ?? false;

                return Column(
                  children: [
                    Dismissible(
                      key: ValueKey('dash_user_${data['id']}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 20, 0),
                        color: kRed,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
                            SizedBox(width: 6),
                            Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                          ],
                        ),
                      ),
                      confirmDismiss: (_) => _confirmDeleteUser(name),
                      onDismissed: (_) => _deleteUserDoc(docs[i] as Map<String, dynamic>),
                      child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _soft,
                              shape: BoxShape.circle,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: photo.isEmpty
                                ? Icon(Icons.person_rounded,
                                    color: _muted, size: 20)
                                : Image.network(photo,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Icon(
                                        Icons.person_rounded,
                                        color: _muted,
                                        size: 20)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _text,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          )),
                                    ),
                                    if (isAdminUser) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: kGreen.withOpacity(0.15),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Text('ADMIN',
                                            style: TextStyle(
                                              color: kGreen,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.4,
                                            )),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: _muted, fontSize: 11.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                    if (i < docs.length - 1)
                      Divider(height: 1, color: _border, indent: 64),
                  ],
                );
              }),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TOP PRODUCTS
  // ═══════════════════════════════════════════════════════════
  Widget _buildTopProducts() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FutureBuilder<List<dynamic>>(
        future: _loadTopProducts(),
        builder: (context, snap) {
          if (!snap.hasData) return _loadingStrip();
          final docs = snap.data!;
          if (docs.isEmpty) return _emptyStrip(FFLocalizations.of(context).getText('ad_no_products'));

          return Column(
            children: docs.map((doc) {
              final data = doc as Map<String, dynamic>;
              final name =
                  (data['name'] ?? FFLocalizations.of(context).getText('ad_product_fallback')).toString();
              final price =
                  (data['price'] as num?)?.toDouble() ?? 0;
              final views = (data['view_count'] as num?)?.toInt() ?? 0;
              final images = (data['images'] as List?) ?? [];

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border),
                ),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _soft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: images.isNotEmpty
                          ? Image.network(
                              _imgUrl(images.first.toString()),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                  Icons.image_not_supported_outlined,
                                  color: _muted,
                                  size: 18),
                            )
                          : Icon(Icons.inventory_2_outlined,
                              color: _muted, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _text,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(Icons.visibility_outlined,
                                  size: 11, color: _muted),
                              const SizedBox(width: 3),
                              Text('$views ${FFLocalizations.of(context).getText('ad_views')}',
                                  style: TextStyle(
                                      color: _muted, fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatNumber(price,
                          formatType: FormatType.decimal,
                          decimalType: DecimalType.automatic,
                          currency: 'TZS '),
                      style: const TextStyle(
                        color: kGreen,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // STRIPS
  // ═══════════════════════════════════════════════════════════
  Widget _loadingStrip() => Container(
        height: 100,
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: const Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(kGreen),
            ),
          ),
        ),
      );

  Widget _emptyStrip(String msg) => Container(
        height: 80,
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Center(
          child: Text(msg,
              style: TextStyle(color: _muted, fontSize: 13)),
        ),
      );

  Future<List<dynamic>> _loadRecentOrders() async {
    try {
      final r = await zannext_api.ApiClient.get('/admin/recent-orders');
      return r as List;
    } catch (_) {
      return const [];
    }
  }

  Future<List<dynamic>> _loadRecentUsers() async {
    try {
      final r = await zannext_api.ApiClient.get('/admin/recent-users');
      return r as List;
    } catch (_) {
      return const [];
    }
  }

  Future<List<dynamic>> _loadTopProducts() async {
    try {
      final r = await zannext_api.ApiClient.get('/admin/top-products');
      return r as List;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _deleteOrderById(String orderId) async {
    try {
      await zannext_api.ApiClient.delete('/orders/$orderId');
    } catch (_) {}
  }

}
