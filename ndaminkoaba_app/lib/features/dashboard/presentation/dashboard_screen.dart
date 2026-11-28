import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/language/learning_language_provider.dart';
import '../../../core/locale/locale_provider.dart';
import '../../../core/locale/localized_text.dart';
import '../../../core/services/storage_service.dart';
import '../../../design_system/cards/premium_card.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/navigation/learner_shell.dart';
import '../../../design_system/radius/app_radius.dart';
import '../../../design_system/spacing/app_spacing.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/app_header.dart';
import '../../../design_system/widgets/nda_page_background.dart';
import '../../../design_system/widgets/page_width.dart';
import '../../../design_system/widgets/shimmer_list_loader.dart';
import '../../../design_system/widgets/streak_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../../courses/data/course_repository.dart';
import '../../courses/data/enrollment_repository.dart';
import '../../courses/domain/models/enrolled_course.dart';
import '../../practice_session/domain/practice_set.dart';
import '../../progress/data/progress_repository.dart';
import '../../streaks/data/streaks_repository.dart';
import '../../streaks/domain/streak_stats.dart';
import '../../vocabulary/data/vocabulary_repository.dart';
import '../../vocabulary/domain/vocabulary_word.dart';
import '../data/dashboard_repository.dart';
import '../domain/daily_content.dart';
import '../domain/dashboard_stats.dart';
import '../domain/next_lesson.dart';
import 'home_widgets.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final dashboardRepository = DashboardRepository();
  final enrollmentRepository = EnrollmentRepository();
  final streaksRepository = StreaksRepository();
  final courseRepository = CourseRepository();
  final progressRepository = ProgressRepository();
  final vocabularyRepository = VocabularyRepository();

  bool isLoading = true;
  bool hasError = false;
  String fullName = '';
  DashboardStats? stats;
  EnrolledCourse? continueCourse;
  NextLesson? nextLesson;
  List<VocabularyWord> practiceWords = const [];
  DailyWord? dailyWord;
  DailyVerse? dailyVerse;
  StreakStats? streakStats;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    final userId = await StorageService.getUserId();
    final storedFullName = await StorageService.getFullName();

    if (!mounted) return;

    setState(() {
      fullName = storedFullName ?? '';
      hasError = false;
    });

    unawaited(_loadDailyContent());
    unawaited(_loadPracticeWords());

    if (userId == null || userId.isEmpty) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final results = await Future.wait([
        dashboardRepository.getLearnerDashboard(userId),
        enrollmentRepository.getMyEnrollments(userId),
        streaksRepository.getMe(),
      ]);

      if (!mounted) return;

      final enrollments = results[1] as List<EnrolledCourse>;
      final current = EnrolledCourse.pickCurrent(enrollments);
      final upNext = current == null
          ? null
          : await _findNextLesson(userId, current.courseId);

      if (!mounted) return;

      setState(() {
        stats = results[0] as DashboardStats;
        continueCourse = current;
        nextLesson = upNext;
        streakStats = results[2] as StreakStats;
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

  /// Null if it cannot be worked out; the card then opens the course instead.
  Future<NextLesson?> _findNextLesson(String userId, String courseId) async {
    try {
      final course = await courseRepository.getCourseDetail(courseId);
      final completed = await progressRepository.getCompletedLessonIds(userId);
      return NextLesson.find(course, completed);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadPracticeWords() async {
    try {
      final words = await vocabularyRepository.getVocabulary(
        difficulty: 'BEGINNER',
        languageId: ref.read(currentLearningLanguageProvider),
      );
      if (!mounted) return;
      setState(() => practiceWords = words);
    } catch (_) {
      // Without words the practice card is simply not shown.
    }
  }

  /// Opens a page, then refreshes so progress is current on the way back.
  Future<void> _open(String location) async {
    await context.push(location);
    if (mounted) loadDashboard();
  }

  Future<void> _loadDailyContent() async {
    final languageId = ref.read(currentLearningLanguageProvider);
    try {
      final results = await Future.wait([
        dashboardRepository.getDailyWord(languageId: languageId),
        dashboardRepository.getDailyVerse(languageId: languageId),
      ]);
      if (!mounted) return;
      setState(() {
        dailyWord = results[0] as DailyWord?;
        dailyVerse = results[1] as DailyVerse?;
      });
    } catch (_) {
      // Daily content is a nice-to-have on the dashboard — silently skip
      // it rather than blocking the rest of the screen from loading.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFrench = ref.watch(localeProvider).languageCode == 'fr';
    final greetingName = fullName.isNotEmpty
        ? fullName
        : l10n.dashboardFallbackName;
    final todaysWords = PracticeSet.daily(practiceWords, DateTime.now());
    final course = continueCourse;
    final upNext = nextLesson;

    return LearnerShell(
      activeNavKey: 'home',
      child: Scaffold(
        body: SafeArea(
          child: NdaPageBackground(
            decorationSize: 320,
            opacity: MediaQuery.sizeOf(context).width < 600 ? 0.05 : 0.1,
            faintCorners: const [Alignment.topRight, Alignment.bottomLeft],
            child: RefreshIndicator(
              onRefresh: loadDashboard,
              child: PageWidth(
                maxWidth: 760,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.giant,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppHeader(
                        title: l10n.appTitle,
                        subtitle: l10n.appTagline,
                        showAvatar: true,
                        large: true,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Mblo, '),
                            TextSpan(
                              text: greetingName,
                              style: const TextStyle(color: AppColors.primary),
                            ),
                            const TextSpan(text: ' 👋'),
                          ],
                        ),
                        style: AppTypography.h1.copyWith(
                          color: AppColors.deep,
                          fontSize: 28,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        l10n.dashboardSubtitle,
                        style: AppTypography.caption.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      if (hasError) ...[
                        PremiumCard(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_off_outlined,
                                color: AppColors.error,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  l10n.commonSomethingWrong,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],

                      if (isLoading)
                        const ShimmerListLoader(itemCount: 1, itemHeight: 240)
                      else if (course != null)
                        NextStepCard(
                          kicker: l10n.nextLessonKicker,
                          title: upNext != null
                              ? localizedText(
                                  upNext.lesson.title,
                                  upNext.lesson.frenchTitle,
                                  isFrench,
                                )
                              : localizedText(
                                  course.title,
                                  course.frenchTitle,
                                  isFrench,
                                ),
                          details: [
                            if (upNext != null)
                              localizedText(
                                course.title,
                                course.frenchTitle,
                                isFrench,
                              ),
                            upNext != null
                                ? l10n.nextLessonOfTotal(
                                    upNext.number,
                                    upNext.totalLessons,
                                  )
                                : l10n.lessonsOfTotalCompleted(
                                    course.completedLessons,
                                    course.lessons,
                                  ),
                          ],
                          progress: course.progress / 100,
                          progressLabel: l10n.progressPercentLabel(
                            course.progress,
                          ),
                          buttonLabel: upNext != null
                              ? l10n.beginLessonButton
                              : l10n.continueButton,
                          onPressed: () => _open(
                            upNext != null
                                ? '/courses/${course.courseId}/lessons/${upNext.lesson.id}'
                                : '/courses/${course.courseId}',
                          ),
                          streak: streakStats == null
                              ? null
                              : StreakBadge(days: streakStats!.currentStreak),
                        )
                      else
                        NextStepCard(
                          kicker: l10n.startKicker,
                          title: l10n.startFirstLessonTitle,
                          details: [
                            (stats?.completedLessons ?? 0) > 0
                                ? l10n.lessonsCompletedCount(
                                    stats!.completedLessons,
                                  )
                                : l10n.startFirstLessonDetail,
                          ],
                          buttonLabel: l10n.browseCoursesButton,
                          onPressed: () => _open('/courses'),
                        ),

                      if (todaysWords != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        TodaysWordsCard(
                          title: l10n.todaysWordsTitle,
                          words: [for (final w in todaysWords.words) w.word],
                          buttonLabel: l10n.practiseWordsButton,
                          onPressed: () => context.push('/practice-words'),
                        ),
                      ],

                      if (!isLoading && upNext != null) ...[
                        const SizedBox(height: AppSpacing.xl),
                        LearningPath(
                          title: l10n.yourPathTitle,
                          subtitle: localizedText(
                            upNext.module.title,
                            upNext.module.frenchTitle,
                            isFrench,
                          ),
                          countLabel: l10n.pathLessonsCount(
                            upNext.moduleSteps.where((done) => done).length,
                            upNext.moduleSteps.length,
                          ),
                          steps: upNext.moduleSteps,
                          onTap: () =>
                              _open('/courses/${continueCourse!.courseId}'),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.xl),
                      HomeHeading(title: l10n.phraseOfDayTitle),
                      const SizedBox(height: AppSpacing.md),
                      WordOfDayCard(
                        word: dailyWord?.word ?? 'Mbɔ́',
                        meaning: dailyWord == null
                            ? l10n.dailyWordMeaning
                            : (isFrench
                                      ? dailyWord!.frenchMeaning
                                      : dailyWord!.englishMeaning) ??
                                  l10n.bibleTranslationPending,
                      ),

                      const SizedBox(height: AppSpacing.xl),
                      HomeHeading(
                        title: l10n.exploreSectionTitle,
                        subtitle: l10n.exploreSectionSubtitle,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ExploreGrid(
                        items: [
                          ExploreItem(
                            icon: Icons.translate,
                            label: l10n.actionVocabulary,
                            onTap: () => context.push('/vocabulary'),
                          ),
                          ExploreItem(
                            icon: Icons.menu_book_outlined,
                            label: l10n.navLearn,
                            onTap: () => context.push('/learn'),
                          ),
                          ExploreItem(
                            icon: Icons.auto_stories_outlined,
                            label: l10n.actionBible,
                            onTap: () => context.push('/bible'),
                          ),
                          ExploreItem(
                            icon: Icons.local_library_outlined,
                            label: l10n.actionBooks,
                            onTap: () => context.push('/books'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TutorRow(
                        title: l10n.nnangaTitle,
                        subtitle: l10n.nnangaPromoSubtitle,
                        onTap: () => context.push('/nnanga'),
                      ),

                      const SizedBox(height: AppSpacing.xl),
                      HomeHeading(
                        title: l10n.dailyVerseTitle,
                        subtitle: l10n.dailyVerseSubtitle,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PremiumCard(
                        child: dailyVerse == null
                            ? Row(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: AppColors.scripture.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: AppRadius.medium,
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.auto_stories,
                                      color: AppColors.scripture,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.lg),
                                  Expanded(
                                    child: Text(
                                      l10n.dailyContentEmpty,
                                      style: AppTypography.caption,
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: AppColors.scripture.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: AppRadius.medium,
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.auto_stories,
                                      color: AppColors.scripture,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.lg),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          dailyVerse!.text,
                                          style: AppTypography.body.copyWith(
                                            height: 1.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Text(
                                          (isFrench
                                                  ? dailyVerse!.frenchText
                                                  : dailyVerse!.englishText) ??
                                              l10n.bibleTranslationPending,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Text(
                                          dailyVerse!.reference,
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.scripture,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
