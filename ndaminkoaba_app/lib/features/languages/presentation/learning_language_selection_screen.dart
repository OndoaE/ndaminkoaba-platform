import 'package:ndaminkoaba_app/design_system/widgets/nda_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/language/learning_language_provider.dart';
import '../../../design_system/cards/premium_card.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/spacing/app_spacing.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/empty_state.dart';
import '../../../design_system/widgets/gradient_app_bar.dart';
import '../../../design_system/widgets/shimmer_list_loader.dart';
import '../../../design_system/buttons/primary_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../courses/data/course_repository.dart';
import '../data/language_repository.dart';
import '../domain/language.dart';
import '../../../design_system/widgets/page_width.dart';

/// Shown both at onboarding (no learning language chosen yet — see
/// `SplashScreen.decideDestination` / `navigateAfterLogin`) and from
/// [ContinueLearningScreen] / Profile as a "Switch language" picker. Only
/// published (`isActive`) languages are offered — a language the admin is
/// still building stays hidden here even though it already has a working,
/// empty admin dashboard. When the learner already has a language selected,
/// it's excluded from the list — this screen only ever offers a *different*
/// language, since re-picking the current one wouldn't be "starting a new"
/// language at all.
class LearningLanguageSelectionScreen extends ConsumerStatefulWidget {
  const LearningLanguageSelectionScreen({super.key});

  @override
  ConsumerState<LearningLanguageSelectionScreen> createState() =>
      _LearningLanguageSelectionScreenState();
}

class _LearningLanguageSelectionScreenState
    extends ConsumerState<LearningLanguageSelectionScreen> {
  final repository = LanguageRepository();
  bool isLoading = true;
  bool isSaving = false;
  bool hasError = false;
  List<Language> languages = [];

  /// Languages that have at least one published course. Null when that could
  /// not be worked out, in which case every language stays selectable.
  Set<String>? _languagesWithCourses;
  bool _onlyLanguageIsCurrent = false;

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
      final result = await repository.getLanguages(isActive: true);
      final withCourses = await _findLanguagesWithCourses();
      final currentLanguageId = ref.read(currentLearningLanguageProvider);
      final others = currentLanguageId == null
          ? result
          : result.where((l) => l.id != currentLanguageId).toList();
      // Languages that can be studied come first.
      final filtered = [
        ...others.where((l) => withCourses?.contains(l.id) ?? true),
        ...others.where((l) => !(withCourses?.contains(l.id) ?? true)),
      ];
      if (!mounted) return;
      setState(() {
        languages = filtered;
        _languagesWithCourses = withCourses;
        _onlyLanguageIsCurrent =
            currentLanguageId != null && result.isNotEmpty && filtered.isEmpty;
        isLoading = false;
      });
    } catch (_) {
      // A failed network call (unreachable backend, wrong API_BASE_URL,
      // etc.) must not look identical to "the admin genuinely hasn't
      // published any languages yet" — those need very different learner
      // reactions, so the two states are tracked separately.
      if (!mounted) return;
      setState(() {
        hasError = true;
        isLoading = false;
      });
    }
  }

  Future<Set<String>?> _findLanguagesWithCourses() async {
    try {
      final courses = await CourseRepository().getCourses();
      final ids = courses
          .map((course) => course.languageId)
          .where((id) => id.isNotEmpty)
          .toSet();
      return ids.isEmpty ? null : ids;
    } catch (_) {
      return null;
    }
  }

  Future<void> select(Language language) async {
    setState(() => isSaving = true);
    await setLearningLanguage(ref, language.id);
    if (!mounted) return;
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return NdaScaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: l10n.chooseLanguageTitle),
      body: SafeArea(
        child: isLoading
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: ShimmerListLoader(itemCount: 4, itemHeight: 88),
              )
            : hasError
            ? Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: EmptyState(
                  icon: Icons.wifi_off_outlined,
                  iconColor: AppColors.error,
                  title: l10n.chooseLanguageLoadError,
                  action: PrimaryButton(
                    label: l10n.commonRetry,
                    onPressed: load,
                  ),
                ),
              )
            : PageWidth(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.chooseLanguageQuestion,
                        style: AppTypography.h2,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.chooseLanguageHint,
                        style: AppTypography.caption,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Expanded(
                        child: languages.isEmpty
                            ? Center(
                                child: Text(
                                  _onlyLanguageIsCurrent
                                      ? l10n.chooseLanguageOnlyCurrentMessage
                                      : l10n.chooseLanguageEmptyTitle,
                                  style: AppTypography.caption,
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.separated(
                                itemCount: languages.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: AppSpacing.md),
                                itemBuilder: (context, index) {
                                  final language = languages[index];
                                  final available =
                                      _languagesWithCourses?.contains(
                                        language.id,
                                      ) ??
                                      true;
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(24),
                                    onTap: isSaving || !available
                                        ? null
                                        : () => select(language),
                                    child: PremiumCard(
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 48,
                                            height: 48,
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                              Icons.language,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.md),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  language.name,
                                                  style: AppTypography.title,
                                                ),
                                                if (language.country != null)
                                                  Text(
                                                    language.country!,
                                                    style:
                                                        AppTypography.caption,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (available)
                                            const Icon(
                                              Icons.chevron_right,
                                              color: AppColors.textSecondary,
                                            )
                                          else
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: AppSpacing.md,
                                                    vertical: AppSpacing.xs,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.secondary
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(100),
                                              ),
                                              child: Text(
                                                l10n.languageComingSoonLabel,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 12,
                                                    ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
