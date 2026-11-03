import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/app_config.dart';
import '../../../design_system/buttons/primary_button.dart';
import '../../../design_system/cards/premium_card.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/navigation/admin_shell.dart';
import '../../../design_system/radius/app_radius.dart';
import '../../../design_system/spacing/app_spacing.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/gradient_hero_card.dart';
import '../../../design_system/widgets/level_stars.dart';
import '../../../design_system/widgets/shimmer_list_loader.dart';
import '../../../features/certificates/domain/certificate_theme.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';

String _levelName(String level) {
  if (level.isEmpty) return '';
  final lower = level.toLowerCase();
  return lower[0].toUpperCase() + lower.substring(1);
}

class AdminCertificatesScreen extends StatefulWidget {
  const AdminCertificatesScreen({super.key});

  @override
  State<AdminCertificatesScreen> createState() =>
      _AdminCertificatesScreenState();
}

class _AdminCertificatesScreenState extends State<AdminCertificatesScreen> {
  final repository = AdminRepository();

  bool isLoading = true;
  bool hasError = false;
  List<AdminCertificate> certificates = [];
  String query = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });
    try {
      final result = await repository.getCertificates();
      if (!mounted) return;
      setState(() {
        certificates = result;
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

  List<AdminCertificate> get filtered {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return certificates;
    return certificates
        .where((c) =>
            c.learnerName.toLowerCase().contains(q) ||
            c.courseTitle.toLowerCase().contains(q) ||
            c.certificateCode.toLowerCase().contains(q))
        .toList();
  }

  void openPreview(AdminCertificate cert) {
    showDialog<void>(
      context: context,
      builder: (_) => _CertificatePreviewDialog(
        certificate: cert,
        repository: repository,
      ),
    );
  }

  Widget _message(IconData icon, String text, {Widget? action}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppColors.textSecondary),
          const SizedBox(height: AppSpacing.md),
          Text(text, style: AppTypography.caption),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.md),
            action,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = filtered;

    return AdminShell(
      activeNavKey: 'certificates',
      title: 'Issued Certificates',
      subtitle: query.trim().isEmpty
          ? '${certificates.length} total'
          : '${shown.length} of ${certificates.length}',
      child: isLoading
          ? const ShimmerListLoader()
          : hasError
              ? _message(
                  Icons.wifi_off_outlined,
                  'Could not load the certificates.',
                  action: TextButton(onPressed: load, child: const Text('Retry')),
                )
              : certificates.isEmpty
                  ? _message(Icons.workspace_premium_outlined, 'No certificates issued yet.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          onChanged: (value) => setState(() => query = value),
                          decoration: InputDecoration(
                            hintText: 'Search by learner, course or certificate code',
                            prefixIcon: const Icon(Icons.search),
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: AppRadius.large,
                              borderSide: BorderSide(color: AppColors.divider.withValues(alpha: 0.7)),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (shown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                            child: _message(Icons.search_off, 'No certificate matches your search.'),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: shown.length,
                            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                            itemBuilder: (context, index) {
                              final cert = shown[index];
                              final theme = certificateThemeForLevel(cert.level);
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: AppRadius.large,
                                  onTap: () => openPreview(cert),
                                  child: PremiumCard(
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            gradient: theme.gradient,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: const Icon(Icons.workspace_premium, color: Colors.white),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(child: Text(cert.learnerName, style: AppTypography.title)),
                                                  LevelStars(count: theme.starCount, size: 13),
                                                ],
                                              ),
                                              Text(cert.courseTitle, style: AppTypography.caption),
                                              Text(
                                                '${cert.certificateCode} • ${DateFormat.yMMMd().format(cert.issuedAt)}',
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        const Icon(Icons.visibility_outlined, color: AppColors.textSecondary),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
    );
  }
}

/// Read-only preview of one issued certificate, as the learner receives it,
/// with the PDF and verification actions an admin needs.
class _CertificatePreviewDialog extends StatefulWidget {
  const _CertificatePreviewDialog({
    required this.certificate,
    required this.repository,
  });

  final AdminCertificate certificate;
  final AdminRepository repository;

  @override
  State<_CertificatePreviewDialog> createState() => _CertificatePreviewDialogState();
}

class _CertificatePreviewDialogState extends State<_CertificatePreviewDialog> {
  String? pdfUrl;
  bool isGenerating = false;

  @override
  void initState() {
    super.initState();
    pdfUrl = widget.certificate.pdfUrl;
  }

  Future<void> generatePdf() async {
    setState(() => isGenerating = true);
    try {
      final url = await widget.repository.generateCertificatePdf(widget.certificate.id);
      if (!mounted) return;
      setState(() {
        pdfUrl = url;
        isGenerating = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not generate the PDF. Please try again.')),
      );
    }
  }

  Future<void> openPdf() async {
    final url = pdfUrl;
    if (url == null) return;
    await launchUrl(Uri.parse(AppConfig.resolveUrl(url)), mode: LaunchMode.externalApplication);
  }

  Future<void> copyVerificationLink() async {
    final link = '${AppConfig.baseUrl}/certificates/verify/${widget.certificate.certificateCode}';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verification link copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cert = widget.certificate;
    final theme = certificateThemeForLevel(cert.level);

    return Dialog(
      backgroundColor: AppColors.background,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.large),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Certificate preview', style: AppTypography.title)),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              GradientHeroCard(
                gradient: theme.gradient,
                child: Column(
                  children: [
                    const Icon(Icons.workspace_premium, color: Colors.white, size: 56),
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
                      cert.courseTitle,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LevelStars(count: theme.starCount, size: 22),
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
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    _InfoRow(label: 'Certificate code', value: cert.certificateCode),
                    const Divider(height: AppSpacing.lg),
                    _InfoRow(label: 'Issued on', value: DateFormat.yMMMMd().format(cert.issuedAt)),
                    if (cert.learnerEmail.isNotEmpty) ...[
                      const Divider(height: AppSpacing.lg),
                      _InfoRow(label: 'Learner e-mail', value: cert.learnerEmail),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (pdfUrl == null)
                PrimaryButton(
                  label: 'Generate PDF',
                  icon: Icons.picture_as_pdf,
                  isLoading: isGenerating,
                  onPressed: generatePdf,
                )
              else
                PrimaryButton(
                  label: 'Open PDF',
                  icon: Icons.open_in_new,
                  onPressed: openPdf,
                ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: TextButton.icon(
                  onPressed: copyVerificationLink,
                  icon: const Icon(Icons.link),
                  label: const Text('Copy verification link'),
                ),
              ),
            ],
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
