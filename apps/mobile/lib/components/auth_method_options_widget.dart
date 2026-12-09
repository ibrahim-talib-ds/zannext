import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/internationalization.dart';

/// Secondary social/phone entry points shown below the email form action.
/// The actions remain informational until their provider-backed auth flows
/// are configured in the API and platform projects.
class AuthMethodOptions extends StatelessWidget {
  const AuthMethodOptions({
    super.key,
    required this.onGoogleTap,
    required this.onPhoneTap,
  });

  final VoidCallback onGoogleTap;
  final VoidCallback onPhoneTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final strings = FFLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(child: Divider(color: theme.alternate, height: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  strings.getVariableText(
                    enText: 'MORE WAYS TO CONTINUE',
                    swText: 'NJIA NYINGINE ZA KUENDELEA',
                  ),
                  style: theme.bodySmall.override(
                    font: GoogleFonts.inter(fontWeight: FontWeight.w700),
                    color: theme.secondaryText,
                    fontSize: 10,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(child: Divider(color: theme.alternate, height: 1)),
            ],
          ),
        ),
        _methodButton(
          context,
          label: strings.getVariableText(
            enText: 'Continue with Google',
            swText: 'Endelea na Google',
          ),
          icon: Image.asset(
            'assets/images/google_logo.png',
            width: 20,
            height: 20,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.account_circle_outlined),
          ),
          onTap: onGoogleTap,
        ),
        const SizedBox(height: 10),
        _methodButton(
          context,
          label: strings.getVariableText(
            enText: 'Continue with phone number',
            swText: 'Endelea na namba ya simu',
          ),
          icon:
              Icon(Icons.phone_iphone_rounded, color: theme.primary, size: 21),
          onTap: onPhoneTap,
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _methodButton(
    BuildContext context, {
    required String label,
    required Widget icon,
    required VoidCallback onTap,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return Material(
      color: theme.secondaryBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: theme.alternate.withOpacity(0.8), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.035),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(width: 24, height: 24, child: Center(child: icon)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.bodyMedium.override(
                    font: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontStyle: theme.bodyMedium.fontStyle,
                    ),
                    color: theme.primaryText,
                    fontSize: 13,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w600,
                    fontStyle: theme.bodyMedium.fontStyle,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: theme.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  FFLocalizations.of(context).getVariableText(
                    enText: 'Soon',
                    swText: 'Hivi karibuni',
                  ),
                  style: theme.bodySmall.override(
                    font: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontStyle: theme.bodySmall.fontStyle,
                    ),
                    color: theme.secondaryText,
                    fontSize: 10,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w600,
                    fontStyle: theme.bodySmall.fontStyle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
