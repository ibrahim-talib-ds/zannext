import 'package:flutter/material.dart';

import '/flutter_flow/flutter_flow_theme.dart';

class SettingAddPymentWidget extends StatelessWidget {
  const SettingAddPymentWidget({super.key});

  static String routeName = 'settingAddPyment';
  static String routePath = '/settingAddPyment';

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
        title: Text(isSwahili ? 'Malipo ya kadi' : 'Card payments'),
        leading: IconButton(
          tooltip: isSwahili ? 'Rudi' : 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              color: theme.secondaryBackground,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        color: theme.primary, size: 52),
                    const SizedBox(height: 20),
                    Text(
                      isSwahili
                          ? 'Malipo ya kadi hayajawashwa bado'
                          : 'Card payments are not enabled yet',
                      style: theme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isSwahili
                          ? 'Usiingize namba ya kadi, tarehe ya mwisho au CVV hapa. ZanNext haitakusanya wala kuhifadhi taarifa za kadi.'
                          : 'Do not enter a card number, expiry date or CVV here. ZanNext will not collect or store payment-card details.',
                      style: theme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: Text(isSwahili ? 'Rudi' : 'Go back'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
