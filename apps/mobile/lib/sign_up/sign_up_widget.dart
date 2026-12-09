import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/auth_method_options_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/internationalization.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'sign_up_model.dart';
export 'sign_up_model.dart';

class SignUpWidget extends StatefulWidget {
  const SignUpWidget({super.key});

  static String routeName = 'SignUp';
  static String routePath = '/signUp';

  @override
  State<SignUpWidget> createState() => _SignUpWidgetState();
}

class _SignUpWidgetState extends State<SignUpWidget>
    with TickerProviderStateMixin {
  late SignUpModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  static const double _tabletBreakpoint = 650.0;
  static const double _desktopBreakpoint = 1100.0;
  // Fixed ZanNext authentication palette (independent of the app's light theme).
  static const Color _bgObsidian = Color(0xFF060B09);
  static const Color _cardDark = Color(0xFF0C1411);
  static const Color _inputDark = Color(0xFF15201C);
  static const Color _borderDark = Color(0xFF22332D);
  static const Color _emeraldBright = Color(0xFF19B87A);
  static const Color _emeraldDeep = Color(0xFF062E20);
  static const Color _textPrimary = Color(0xFFF3F7F5);
  static const Color _textMuted = Color(0xFF8EA199);

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SignUpModel());

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'SignUp'});

    _model.txtnameTextController ??= TextEditingController();
    _model.txtnameFocusNode ??= FocusNode();

    _model.txtphoneTextController ??= TextEditingController();
    _model.txtphoneFocusNode ??= FocusNode();

    _model.txtemailTextController ??= TextEditingController();
    _model.txtemailFocusNode ??= FocusNode();

    _model.textPassortTextController ??= TextEditingController();
    _model.textPassortFocusNode ??= FocusNode();

    _model.txtnameTextController?.addListener(_onFormFieldChanged);
    _model.txtemailTextController?.addListener(_onFormFieldChanged);
    _model.textPassortTextController?.addListener(_onFormFieldChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  void _onFormFieldChanged() {
    if (mounted) safeSetState(() {});
  }

  bool get _canSubmit {
    return !_model.isSubmitting &&
        _model.checkboxValue == true &&
        (_model.txtnameTextController?.text.trim().isNotEmpty ?? false) &&
        (_model.txtemailTextController?.text.trim().isNotEmpty ?? false) &&
        ((_model.textPassortTextController?.text.length ?? 0) >= 8);
  }

  Future<void> _submitSignUp(BuildContext context) async {
    if (!_canSubmit) return;

    if (_model.formKey.currentState != null &&
        !_model.formKey.currentState!.validate()) {
      return;
    }

    logFirebaseEvent('SIGN_UP_PAGE_SIGN_UP_BTN_ON_TAP');
    GoRouter.of(context).prepareAuthEvent();

    safeSetState(() => _model.isSubmitting = true);
    try {
      final user = await authManager.signUpWithDetails(
        context,
        email: _model.txtemailTextController!.text.trim(),
        password: _model.textPassortTextController!.text,
        displayName: _model.txtnameTextController!.text.trim(),
        phoneNumber: _model.txtphoneTextController!.text.trim(),
      );
      if (user == null) return;

      if (mounted) {
        context.goNamedAuth(HomeWidget.routeName, context.mounted);
      }
    } finally {
      if (mounted) safeSetState(() => _model.isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _model.txtnameTextController?.removeListener(_onFormFieldChanged);
    _model.txtemailTextController?.removeListener(_onFormFieldChanged);
    _model.textPassortTextController?.removeListener(_onFormFieldChanged);
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: _bgObsidian,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            if (width >= _desktopBreakpoint) {
              return _buildDesktopLayout(context, theme);
            } else if (width >= _tabletBreakpoint) {
              return _buildTabletLayout(context, theme);
            } else {
              return _buildMobileLayout(context, theme);
            }
          },
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, FlutterFlowTheme theme) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: _buildBrandShowcasePanel(context, theme),
        ),
        Expanded(
          flex: 6,
          child: Container(
            height: double.infinity,
            color: _bgObsidian,
            child: Stack(
              children: [
                Positioned(
                  top: 24,
                  left: 28,
                  child: _buildBackButton(context, theme, darkSurface: true),
                ),
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 44,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Container(
                        padding: const EdgeInsets.all(34),
                        decoration: BoxDecoration(
                          color: _cardDark,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _borderDark.withOpacity(0.7),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 36,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDesktopFormHeader(context, theme),
                            const SizedBox(height: 24),
                            _buildFormBody(context, theme),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabletLayout(BuildContext context, FlutterFlowTheme theme) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _bgObsidian,
            const Color(0xFF062519),
            _bgObsidian,
          ],
          stops: const [0.0, 0.5, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  _buildBackButton(context, theme, darkSurface: true),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Container(
                      padding: const EdgeInsets.all(34),
                      decoration: BoxDecoration(
                        color: _cardDark,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: _borderDark.withOpacity(0.7),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 34,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTitleHeader(
                            context,
                            theme,
                            showLogo: true,
                            logoSize: 72,
                            titleColor: _textPrimary,
                            subtitleColor: _textMuted,
                          ),
                          const SizedBox(height: 24),
                          _buildFormBody(context, theme),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context, FlutterFlowTheme theme) {
    final topPad = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        Container(
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_emeraldDeep, _bgObsidian],
              stops: const [0, 1],
              begin: AlignmentDirectional(-1, -1),
              end: AlignmentDirectional(1, 1),
            ),
          ),
        ),
        Positioned(
          top: -80,
          right: -60,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          top: 120,
          left: -100,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              shape: BoxShape.circle,
            ),
          ),
        ),
        SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(12, topPad + 8, 16, 0),
                child: Row(
                  children: [
                    _buildBackButton(context, theme, darkSurface: false),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _buildTitleHeader(
                context,
                theme,
                showLogo: false,
                logoSize: 72,
                titleColor: Colors.white,
                subtitleColor: Colors.white70,
              ).animate().fadeIn(duration: 450.ms).moveY(begin: 18, end: 0),
              const SizedBox(height: 18),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _cardDark,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 30,
                        offset: const Offset(0, -8),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      24,
                      26,
                      24,
                      32 + MediaQuery.of(context).padding.bottom,
                    ),
                    child: _buildFormBody(context, theme),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 450.ms)
                    .moveY(begin: 30, end: 0),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBrandShowcasePanel(
    BuildContext context,
    FlutterFlowTheme theme,
  ) {
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF062B1D),
            _emeraldDeep,
            const Color(0xFF031911),
          ],
          stops: const [0.0, 0.55, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            left: -70,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -110,
            right: -80,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/zannext_logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'ZanNext',
                      style: theme.headlineSmall.override(
                        font: GoogleFonts.interTight(
                          fontWeight: FontWeight.w800,
                        ),
                        color: Colors.white,
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Join ZanNext',
                      style: theme.displaySmall.override(
                        font: GoogleFonts.interTight(
                          fontWeight: FontWeight.w800,
                        ),
                        color: Colors.white,
                        fontSize: 36,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'The next generation of smart shopping and commerce.',
                      style: theme.bodyLarge.override(
                        font: GoogleFonts.inter(
                          fontWeight: FontWeight.w400,
                        ),
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _buildFeatureRow(
                      icon: Icons.rocket_launch_rounded,
                      text: 'Create your account in seconds',
                    ),
                    const SizedBox(height: 14),
                    _buildFeatureRow(
                      icon: Icons.verified_user_outlined,
                      text: 'Protected profile & order history',
                    ),
                    const SizedBox(height: 14),
                    _buildFeatureRow(
                      icon: Icons.devices_rounded,
                      text: 'Access anywhere on phone, tablet & web',
                    ),
                  ],
                ),
                Text(
                  'Fast. Secure. Seamless.',
                  style: theme.bodyMedium.override(
                    font: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                    ),
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 13,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow({
    required IconData icon,
    required String text,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackButton(
    BuildContext context,
    FlutterFlowTheme theme, {
    required bool darkSurface,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => context.safePop(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: darkSurface ? _cardDark : Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(24),
          border: darkSurface
              ? Border.all(color: _borderDark.withOpacity(0.7))
              : null,
        ),
        child: Icon(
          Icons.arrow_back_rounded,
          color: darkSurface ? _textPrimary : Colors.white,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildDesktopFormHeader(
    BuildContext context,
    FlutterFlowTheme theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          FFLocalizations.of(context).getText('signup_title'),
          style: theme.headlineMedium.override(
            font: GoogleFonts.interTight(
              fontWeight: FontWeight.w800,
              fontStyle: theme.headlineMedium.fontStyle,
            ),
            color: _textPrimary,
            fontSize: 28,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          FFLocalizations.of(context).getText('signup_subtitle'),
          style: theme.bodyMedium.override(
            font: GoogleFonts.inter(
              fontWeight: FontWeight.w400,
              fontStyle: theme.bodyMedium.fontStyle,
            ),
            color: _textMuted,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildTitleHeader(
    BuildContext context,
    FlutterFlowTheme theme, {
    required bool showLogo,
    required double logoSize,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Column(
      children: [
        if (showLogo) ...[
          Container(
            width: logoSize,
            height: logoSize,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.16),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/zannext_logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          FFLocalizations.of(context).getText('signup_title'),
          textAlign: TextAlign.center,
          style: theme.headlineMedium.override(
            font: GoogleFonts.interTight(
              fontWeight: FontWeight.w800,
              fontStyle: theme.headlineMedium.fontStyle,
            ),
            color: titleColor,
            fontSize: 28,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          FFLocalizations.of(context).getText('signup_subtitle'),
          textAlign: TextAlign.center,
          style: theme.bodyMedium.override(
            font: GoogleFonts.inter(
              fontWeight: FontWeight.w400,
              fontStyle: theme.bodyMedium.fontStyle,
            ),
            color: subtitleColor,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildFormBody(BuildContext context, FlutterFlowTheme theme) {
    return Form(
      key: _model.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel(
            context,
            FFLocalizations.of(context).getText('signup_label_full_name'),
          ),
          const SizedBox(height: 8),
          _textField(
            context,
            controller: _model.txtnameTextController!,
            focusNode: _model.txtnameFocusNode!,
            hint: FFLocalizations.of(context).getText('signup_hint_name'),
            icon: Icons.person_outline_rounded,
            textCapitalization: TextCapitalization.words,
            validator:
                _model.txtnameTextControllerValidator?.asValidator(context),
          ),
          const SizedBox(height: 16),
          _fieldLabel(
            context,
            FFLocalizations.of(context).getVariableText(
              enText: 'Phone number (optional)',
              swText: 'Namba ya simu (si lazima)',
            ),
          ),
          const SizedBox(height: 8),
          _textField(
            context,
            controller: _model.txtphoneTextController!,
            focusNode: _model.txtphoneFocusNode!,
            hint: FFLocalizations.of(context).getText('signup_hint_phone'),
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            validator:
                _model.txtphoneTextControllerValidator?.asValidator(context),
          ),
          const SizedBox(height: 16),
          _fieldLabel(
            context,
            FFLocalizations.of(context).getText('signup_label_email'),
          ),
          const SizedBox(height: 8),
          _textField(
            context,
            controller: _model.txtemailTextController!,
            focusNode: _model.txtemailFocusNode!,
            hint: FFLocalizations.of(context).getText('signup_hint_email'),
            icon: Icons.alternate_email_rounded,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator:
                _model.txtemailTextControllerValidator?.asValidator(context),
          ),
          const SizedBox(height: 16),
          _fieldLabel(
            context,
            FFLocalizations.of(context).getText('signup_label_password'),
          ),
          const SizedBox(height: 8),
          _passwordField(context),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Switch.adaptive(
                value: _model.checkboxValue ?? false,
                onChanged: (value) =>
                    safeSetState(() => _model.checkboxValue = value),
                activeTrackColor: _emeraldBright,
                activeColor: Colors.white,
                inactiveTrackColor: _borderDark,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: RichText(
                  textScaler: MediaQuery.of(context).textScaler,
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: FFLocalizations.of(context)
                            .getText('signup_agree_prefix'),
                        style: theme.bodySmall.override(
                          font: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontStyle: theme.bodySmall.fontStyle,
                          ),
                          color: _textMuted,
                          fontSize: 12,
                          lineHeight: 1.5,
                        ),
                      ),
                      TextSpan(
                        text:
                            FFLocalizations.of(context).getText('signup_terms'),
                        style: theme.bodySmall.override(
                          font: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontStyle: theme.bodySmall.fontStyle,
                          ),
                          color: _emeraldBright,
                          fontSize: 12,
                          lineHeight: 1.5,
                        ),
                      ),
                      TextSpan(
                        text: FFLocalizations.of(context).getText('signup_and'),
                        style: theme.bodySmall.override(
                          font: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontStyle: theme.bodySmall.fontStyle,
                          ),
                          color: _textMuted,
                          fontSize: 12,
                          lineHeight: 1.5,
                        ),
                      ),
                      TextSpan(
                        text: FFLocalizations.of(context)
                            .getText('signup_privacy'),
                        style: theme.bodySmall.override(
                          font: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontStyle: theme.bodySmall.fontStyle,
                          ),
                          color: _emeraldBright,
                          fontSize: 12,
                          lineHeight: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _signUpButton(context),
          const SizedBox(height: 24),
          AuthMethodOptions(
            onGoogleTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    FFLocalizations.of(context).getVariableText(
                      enText:
                          'Google sign-up is not connected yet. Please use email for now.',
                      swText:
                          'Usajili kwa Google bado haujaunganishwa. Tafadhali tumia barua pepe kwa sasa.',
                    ),
                  ),
                ),
              );
            },
            onPhoneTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    FFLocalizations.of(context).getVariableText(
                      enText:
                          'SMS verification is not connected yet. Please use email for now.',
                      swText:
                          'Uthibitishaji wa SMS bado haujaunganishwa. Tafadhali tumia barua pepe kwa sasa.',
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: _borderDark,
                  height: 1,
                ),
              ),
              Expanded(
                child: Divider(
                  color: _borderDark,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              onTap: () {
                context.pushNamed(
                  LogInWidget.routeName,
                );
              },
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: FFLocalizations.of(context)
                          .getText('signup_have_account'),
                      style: theme.bodyMedium.override(
                        font: GoogleFonts.inter(
                          fontWeight: FontWeight.w400,
                          fontStyle: theme.bodyMedium.fontStyle,
                        ),
                        color: _textMuted,
                        fontSize: 13,
                      ),
                    ),
                    TextSpan(
                      text: FFLocalizations.of(context)
                          .getText('signup_sign_in_link'),
                      style: theme.bodyMedium.override(
                        font: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontStyle: theme.bodyMedium.fontStyle,
                        ),
                        color: _emeraldBright,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    final theme = FlutterFlowTheme.of(context);
    return Text(
      text,
      style: theme.bodySmall.override(
        font: GoogleFonts.inter(
          fontWeight: FontWeight.w700,
          fontStyle: theme.bodySmall.fontStyle,
        ),
        color: _textPrimary,
        fontSize: 12,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _textField(
    BuildContext context, {
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    Iterable<String>? autofillHints,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      textCapitalization: textCapitalization,
      validator: validator,
      style: theme.bodyMedium.override(
        font: GoogleFonts.inter(
          fontWeight: FontWeight.w500,
          fontStyle: theme.bodyMedium.fontStyle,
        ),
        color: _textPrimary,
        fontSize: 15,
      ),
      cursorColor: _emeraldBright,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: theme.bodyMedium.override(
          font: GoogleFonts.inter(
            fontWeight: FontWeight.w400,
            fontStyle: theme.bodyMedium.fontStyle,
          ),
          color: _textMuted,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: _textMuted, size: 20),
        filled: true,
        fillColor: _inputDark,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 18, 12, 18),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: _borderDark, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: _emeraldBright, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: theme.error, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: theme.error, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget _passwordField(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return TextFormField(
      controller: _model.textPassortTextController,
      focusNode: _model.textPassortFocusNode,
      obscureText: !_model.textPassortVisibility,
      autofillHints: const [AutofillHints.newPassword],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submitSignUp(context),
      validator:
          _model.textPassortTextControllerValidator?.asValidator(context),
      style: theme.bodyMedium.override(
        font: GoogleFonts.inter(
          fontWeight: FontWeight.w500,
          fontStyle: theme.bodyMedium.fontStyle,
        ),
        color: _textPrimary,
        fontSize: 15,
      ),
      cursorColor: _emeraldBright,
      decoration: InputDecoration(
        hintText: '••••••••',
        helperText: 'Use at least 8 characters',
        helperStyle: theme.bodySmall.copyWith(color: _textMuted),
        hintStyle: theme.bodyMedium.override(
          font: GoogleFonts.inter(
            fontWeight: FontWeight.w400,
            fontStyle: theme.bodyMedium.fontStyle,
          ),
          color: _textMuted,
          fontSize: 14,
        ),
        prefixIcon: Icon(
          Icons.lock_outline_rounded,
          color: _textMuted,
          size: 20,
        ),
        suffixIcon: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => safeSetState(() =>
              _model.textPassortVisibility = !_model.textPassortVisibility),
          child: Icon(
            _model.textPassortVisibility
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: _textMuted,
            size: 20,
          ),
        ),
        filled: true,
        fillColor: _inputDark,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 18, 12, 18),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: _borderDark, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: _emeraldBright, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: theme.error, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: theme.error, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget _signUpButton(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return FFButtonWidget(
      onPressed: _canSubmit ? () => _submitSignUp(context) : null,
      text: _model.isSubmitting
          ? 'Creating account…'
          : FFLocalizations.of(context).getText('signup_button'),
      options: FFButtonOptions(
        width: double.infinity,
        height: 52,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
        iconPadding: EdgeInsets.zero,
        color: _emeraldBright,
        textStyle: theme.titleSmall.override(
          font: GoogleFonts.interTight(
            fontWeight: FontWeight.w700,
            fontStyle: theme.titleSmall.fontStyle,
          ),
          color: Colors.white,
          fontSize: 16,
        ),
        elevation: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(14),
        disabledColor: _textMuted,
      ),
    );
  }
}
