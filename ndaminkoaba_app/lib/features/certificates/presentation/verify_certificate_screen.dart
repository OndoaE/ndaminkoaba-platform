import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../design_system/buttons/primary_button.dart';
import '../../../design_system/cards/premium_card.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/spacing/app_spacing.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/gradient_hero_card.dart';
import '../../../design_system/widgets/level_stars.dart';
import '../../../design_system/widgets/nda_page_background.dart';
import '../../../design_system/widgets/page_width.dart';
import '../domain/certificate_theme.dart';

/// What the public verification endpoint says about one certificate code.
class _Verification {
  const _Verification({
    required this.code,
    required this.learnerName,
    required this.courseName,
    required this.level,
    required this.language,
    required this.issuedAt,
  });

  final String code;
  final String learnerName;
  final String courseName;
  final String level;
  final String language;
  final DateTime issuedAt;

  factory _Verification.fromJson(Map<String, dynamic> json) {
    return _Verification(
      code: json['certificateCode'] ?? '',
      learnerName: json['learnerName'] ?? '',
      courseName: json['courseName'] ?? '',
      level: (json['level'] ?? '').toString(),
      language: json['language'] ?? '',
      issuedAt: DateTime.tryParse(json['issuedAt'] ?? '') ?? DateTime.now(),
    );
  }
}

/// Public page that a certificate's QR code and verification link lead to. It
/// needs no sign-in: anyone holding the code can confirm the certificate is
/// genuine and see who it was issued to.
class VerifyCertificateScreen extends StatefulWidget {
  const VerifyCertificateScreen({super.key, required this.code});

  final String code;

  @override
  State<VerifyCertificateScreen> createState() => _VerifyCertificateScreenState();
}

class _VerifyCertificateScreenState extends State<VerifyCertificateScreen> {
  bool isLoading = true;
  bool isInvalid = false;
  bool hasError = false;
  _Verification? result;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      isLoading = true;
      isInvalid = false;
      hasError = false;
    });
    try {
      final response = await ApiClient.dio.get(
        '/certificates/verify/${Uri.encodeComponent(widget.code)}',
      );
      final data = response.data as Map<String, dynamic>;
      final body = (data['data'] ?? data) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        result = _Verification.fromJson(body);
        isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        isInvalid = e.response?.statusCode == 404;
        hasError = e.response?.statusCode != 404;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        hasError = true;
        isLoading = false;
      });
    }
  }

  Future<void> openPdf() async {
    await launchUrl(
      Uri.parse(AppConfig.certificatePdfUrl(widget.code)),
      mode: LaunchMode.externalApplication,
    );
  }

  String _levelName(String level) {
    if (level.isEmpty) return '';
    final lower = level.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  Widget _status(IconData icon, Color color, String title, String message, {Widget? action}) {
    return PremiumCard(
      child: Column(
        children: [
          Icon(icon, color: color, size: 56),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: AppTypography.h2, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(message, style: AppTypography.caption, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action,
          ],
        ],
      ),
    );
  }

  Widget _content() {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (isInvalid) {
      return _status(
        Icons.cancel_outlined,
        AppColors.error,
        'Certificate not found',
        'No certificate matches the code ${widget.code}. Check the code and try again.',
      );
    }

    if (hasError || result == null) {
      return _status(
        Icons.wifi_off_outlined,
        AppColors.textSecondary,
        'Could not check this certificate',
        'The verification service did not answer. Please try again.',
        action: TextButton(onPressed: load, child: const Text('Retry')),
      );
    }

    final cert = result!;
    final theme = certificateThemeForLevel(cert.level);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified, color: AppColors.success),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Valid certificate issued by NdaMinkoaba',
                style: AppTypography.title.copyWith(color: AppColors.success, fontSize: 16),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        GradientHeroCard(
          gradient: theme.gradient,
          child: Column(
            children: [
              const Icon(Icons.workspace_premium, color: Colors.white, size: 64),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Certificate of Completion',
                style: AppTypography.h2.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('This certifies that', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                cert.learnerName,
                style: AppTypography.h2.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text('has completed', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                cert.courseName,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              LevelStars(count: theme.starCount, size: 24),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  _levelName(cert.level),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumCard(
          child: Column(
            children: [
              _InfoRow(label: 'Certificate code', value: cert.code),
              const Divider(height: AppSpacing.xl),
              _InfoRow(label: 'Language', value: cert.language),
              const Divider(height: AppSpacing.xl),
              _InfoRow(label: 'Issued on', value: DateFormat.yMMMMd().format(cert.issuedAt)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(label: 'View certificate PDF', icon: Icons.picture_as_pdf, onPressed: openPdf),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: NdaPageBackground(
        child: SafeArea(
          child: PageWidth(
            maxWidth: 640,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'NdaMinkoaba',
                    style: AppTypography.h2.copyWith(color: AppColors.primary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Certificate verification',
                    style: AppTypography.caption,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _content(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            style: AppTypography.title.copyWith(fontSize: 15),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
