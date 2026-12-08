import 'package:flutter/material.dart';

import '/flutter_flow/flutter_flow_theme.dart';

class SettingPaymentWidget extends StatelessWidget {
  const SettingPaymentWidget({super.key});

  static String routeName = 'Setting_payment';
  static String routePath = '/settingPayment';

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final isSwahili = Localizations.localeOf(context).languageCode == 'sw';

    return Scaffold(
      backgroundColor: theme.primaryBackground,
      appBar: AppBar(
        backgroundColor: theme.secondaryBackground,
        foregroundColor: theme.primaryText,
        elevation: 0,
        title: Text(isSwahili ? 'Njia za malipo' : 'Payment methods'),
        leading: IconButton(
          tooltip: isSwahili ? 'Rudi' : 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                color: theme.secondaryBackground,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(20),
                  leading: Icon(Icons.local_shipping_outlined,
                      color: theme.primary, size: 30),
                  title: Text(
                    isSwahili ? 'Pesa taslimu wakati wa kupokea' : 'Cash on delivery',
                    style: theme.titleMedium,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(isSwahili
                        ? 'Lipa muuzaji bidhaa inapowasili.'
                        : 'Pay the seller when your order arrives.'),
                  ),
                  trailing: Icon(Icons.check_circle, color: theme.primary),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: theme.secondaryBackground,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(20),
                  leading: Icon(Icons.credit_card_off_outlined,
                      color: theme.secondaryText, size: 30),
                  title: Text(
                    isSwahili ? 'Malipo ya kadi hayajapatikana' : 'Card payments are not available yet',
                    style: theme.titleMedium,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(isSwahili
                        ? 'ZanNext haiombi wala kuhifadhi namba ya kadi au CVV.'
                        : 'ZanNext does not collect or store card numbers or CVV.'),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isSwahili
                    ? 'Kwa sasa, agizo lako litalipiwa wakati wa kupokea bidhaa. Njia nyingine za malipo zitaongezwa baada ya kuunganishwa kwa mfumo salama wa malipo.'
                    : 'For now, orders are paid when the item is delivered. Other payment methods will be added after a secure payment provider is integrated.',
                style: theme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
