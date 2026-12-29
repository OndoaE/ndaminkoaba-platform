import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../config/app_config.dart';
import '../../../core/locale/locale_provider.dart';
import '../../../core/locale/localized_text.dart';
import '../../../core/network/api_error.dart';
import '../../../core/services/storage_service.dart';
import '../../../design_system/buttons/primary_button.dart';
import '../../../design_system/cards/premium_card.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/learning/lesson_hero.dart';
import '../../../design_system/learning/lesson_step_bar.dart';
import '../../../design_system/markdown/lesson_text_format.dart';
import '../../../design_system/navigation/learner_shell.dart';
import '../../../design_system/radius/app_radius.dart';
import '../../../design_system/spacing/app_spacing.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/app_header.dart';
import '../../../design_system/widgets/badge_earned_dialog.dart';
import '../../../design_system/widgets/empty_state.dart';
import '../../../design_system/widgets/nda_page_background.dart';
import '../../../design_system/widgets/page_width.dart';
import '../../../design_system/widgets/shimmer_list_loader.dart';
import '../../../l10n/app_localizations.dart';
import '../../badges/domain/badge_entry.dart';
import '../../bookmarks/data/bookmarks_repository.dart';
import '../../courses/data/course_repository.dart';
import '../../courses/domain/models/course_detail.dart';
import '../../history/data/lesson_history_repository.dart';
import '../../offline/data/offline_course_repository.dart';
import '../../offline/domain/course_download_manifest.dart';
import '../../practice_session/domain/practice_set.dart';
import '../../progress/data/progress_repository.dart';
import '../../pronunciation/presentation/pronunciation_recorder.dart';
import '../../quiz/data/quiz_repository.dart';
import '../../quiz/domain/quiz.dart';
import '../../vocabulary/data/vocabulary_repository.dart';
import '../../vocabulary/domain/vocabulary_word.dart';
import '../data/lesson_progress_service.dart';
import '../data/lesson_repository.dart';
import '../domain/lesson.dart';
import '../domain/lesson_pairs.dart';
import '../domain/models/lesson_image.dart';
import 'widgets/lesson_cards_view.dart';
import 'widgets/lesson_outline.dart';
import 'widgets/lesson_reading_view.dart';
import 'widgets/lesson_workspace.dart';

String _levelLabel(AppLocalizations l10n, String level) {
  switch (level) {
    case 'BEGINNER':
      return l10n.levelBeginner;
    case 'INTERMEDIATE':
      return l10n.levelIntermediate;
    case 'ADVANCED':
      return l10n.levelAdvanced;
    default:
      return level;
  }
}

class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
  });

  final String courseId;
  final String lessonId;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  final repository = LessonRepository();
  final progressService = LessonProgressService();
  final progressRepository = ProgressRepository();
  final quizRepository = QuizRepository();
  final vocabularyRepository = VocabularyRepository();
  final bookmarksRepository = BookmarksRepository();
  final lessonHistoryRepository = LessonHistoryRepository();
  final courseRepository = CourseRepository();
  final offlineCourseRepository = OfflineCourseRepository();
  final audioPlayer = AudioPlayer();

  bool isLoading = true;
  bool hasError = false;
  bool isOfflineFallback = false;
  Lesson? lesson;
  List<Lesson> siblingLessons = [];
  Quiz? quiz;
  List<LessonImage> lessonImages = [];
  List<VocabularyWord> vocabulary = [];
  CourseDetail? courseDetail;
  String? parentModuleTitle;
  String? parentModuleFrenchTitle;

  String? offlineLessonAudioPath;
  Map<String, String> offlineImagePaths = {};
  Map<String, String> offlineVocabAudioPaths = {};

  String? userId;
  String? bookmarkId;

  /// Finished lessons, or null when they could not be read.
  Set<String>? completedLessonIds;

  // Quick Check (non-scored preview of the quiz's first question).
  String? quickCheckSelectedChoiceId;

  @override
  void initState() {
    super.initState();
    loadLesson();
  }

  @override
  void dispose() {
    audioPlayer.dispose();
    super.dispose();
  }

  /// A request the lesson page can open without.
  Future<T> _optional<T>(Future<T> request, T fallback) async {
    try {
      return await request;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> loadLesson() async {
    setState(() {
      isLoading = true;
      hasError = false;
      isOfflineFallback = false;
      quickCheckSelectedChoiceId = null;
    });

    try {
      final fetchedUserId = await StorageService.getUserId();

      // Everything below is asked for at once. Only the neighbouring lessons
      // wait for the lesson, which says which module to list.
      final lessonRequest = repository.getLessonById(widget.lessonId);
      final siblingsRequest = _optional<List<Lesson>?>(
        lessonRequest.then(
          (value) => repository.getLessonsByModule(value.moduleId),
        ),
        null,
      );
      final quizRequest = _optional<Quiz?>(
        quizRepository.getQuizForLesson(widget.lessonId),
        null,
      );
      final imagesRequest = _optional<List<LessonImage>>(
        repository.getLessonImages(widget.lessonId),
        [],
      );
      final vocabularyRequest = _optional<List<VocabularyWord>>(
        vocabularyRepository.getVocabulary(lessonId: widget.lessonId),
        [],
      );
      final courseRequest = _optional<CourseDetail?>(
        courseRepository.getCourseDetail(widget.courseId),
        null,
      );
      final bookmarkRequest = fetchedUserId == null
          ? Future<String?>.value()
          : _optional<String?>(
              bookmarksRepository.findBookmarkId(
                userId: fetchedUserId,
                lessonId: widget.lessonId,
              ),
              null,
            );
      final completedRequest = fetchedUserId == null
          ? Future<Set<String>?>.value()
          : _optional<Set<String>?>(
              progressRepository.getCompletedLessonIds(fetchedUserId),
              null,
            );

      // Awaited first, so that a lesson that cannot be read reaches the
      // offline copy without waiting for the other requests.
      final fetchedLesson = await lessonRequest;

      final siblings = await siblingsRequest ?? [fetchedLesson];
      siblings.sort((a, b) => a.orderNumber.compareTo(b.orderNumber));

      final fetchedQuiz = await quizRequest;
      final fetchedImages = await imagesRequest;
      final fetchedVocabulary = await vocabularyRequest;
      final fetchedCourseDetail = await courseRequest;
      final fetchedBookmarkId = await bookmarkRequest;
      final fetchedCompleted = await completedRequest;

      String? moduleTitle;
      String? moduleFrenchTitle;
      for (final module in fetchedCourseDetail?.modules ?? const []) {
        if (module.lessons.any((l) => l.id == widget.lessonId)) {
          moduleTitle = module.title;
          moduleFrenchTitle = module.frenchTitle;
          break;
        }
      }

      if (!mounted) return;

      setState(() {
        completedLessonIds = fetchedCompleted;
        lesson = fetchedLesson;
        siblingLessons = siblings;
        quiz = fetchedQuiz;
        lessonImages = fetchedImages;
        vocabulary = fetchedVocabulary;
        courseDetail = fetchedCourseDetail;
        parentModuleTitle = moduleTitle;
        parentModuleFrenchTitle = moduleFrenchTitle;
        userId = fetchedUserId;
        bookmarkId = fetchedBookmarkId;
        isLoading = false;
      });

      if (fetchedUserId != null) {
        // Best-effort — Historique is a nice-to-have, never block lesson
        // rendering on it (mirrors the bookmark-lookup catch above).
        lessonHistoryRepository
            .recordView(userId: fetchedUserId, lessonId: widget.lessonId)
            .catchError((_) {});
      }
    } catch (e) {
      final isConnectivityIssue =
          !kIsWeb && e is DioException && isConnectivityFailure(e);
      if (isConnectivityIssue && await _loadFromOfflineCache()) return;

      if (!mounted) return;

      setState(() {
        hasError = true;
        isLoading = false;
      });
    }
  }

  /// Falls back to the downloaded copy (if any) when the live fetch fails
  /// for connectivity reasons. Returns whether a cached lesson was found
  /// and rendered. Sibling navigation is scoped to the lesson's own module
  /// within the manifest, matching `getLessonsByModule`'s live behavior.
  /// Bookmarks aren't cached (toggling them needs connectivity anyway), so
  /// they're left unset offline.
  Future<bool> _loadFromOfflineCache() async {
    final manifest = await offlineCourseRepository.loadManifest(
      widget.courseId,
    );
    if (manifest == null) return false;

    final offlineLesson = manifest.findLesson(widget.lessonId);
    if (offlineLesson == null) return false;

    final module = manifest.modules.firstWhere(
      (m) => m.id == offlineLesson.lesson.moduleId,
      orElse: () => OfflineModule(
        id: '',
        title: '',
        description: '',
        orderNumber: 0,
        lessons: [offlineLesson],
      ),
    );
    final siblingOfflineLessons = [...module.lessons]
      ..sort((a, b) => a.lesson.orderNumber.compareTo(b.lesson.orderNumber));

    final fetchedUserId = await StorageService.getUserId();

    if (!mounted) return true;

    setState(() {
      lesson = offlineLesson.lesson;
      siblingLessons = siblingOfflineLessons.map((l) => l.lesson).toList();
      quiz = offlineLesson.quiz;
      lessonImages = offlineLesson.images.map((i) => i.image).toList();
      vocabulary = offlineLesson.vocabulary.map((v) => v.word).toList();
      courseDetail = CourseDetail.fromManifest(manifest);
      parentModuleTitle = module.title;
      parentModuleFrenchTitle = module.frenchTitle;
      userId = fetchedUserId;
      bookmarkId = null;
      completedLessonIds = null;
      offlineLessonAudioPath = offlineLesson.localAudioPath;
      offlineImagePaths = {
        for (final image in offlineLesson.images)
          if (image.localPath != null) image.image.id: image.localPath!,
      };
      offlineVocabAudioPaths = {
        for (final word in offlineLesson.vocabulary)
          if (word.localAudioPath != null) word.word.id: word.localAudioPath!,
      };
      isOfflineFallback = true;
      isLoading = false;
    });
    return true;
  }

  Future<void> _toggleBookmark() async {
    final currentUserId = userId;
    if (currentUserId == null) return;

    final existingId = bookmarkId;
    try {
      if (existingId != null) {
        await bookmarksRepository.remove(existingId);
        if (!mounted) return;
        setState(() => bookmarkId = null);
      } else {
        final newId = await bookmarksRepository.create(
          userId: currentUserId,
          lessonId: widget.lessonId,
        );
        if (!mounted) return;
        setState(() => bookmarkId = newId);
      }
    } catch (_) {
      // Bookmarking is a nice-to-have — a failed toggle just leaves the
      // icon state unchanged rather than surfacing an error.
    }
  }

  Future<void> _playAudio(String url, {String? localPath}) async {
    try {
      if (localPath != null && await File(localPath).exists()) {
        await audioPlayer.setFilePath(localPath);
      } else {
        await audioPlayer.setUrl(AppConfig.resolveUrl(url));
      }
      await audioPlayer.play();
    } catch (_) {
      // Playback failures are silently ignored — no audio for this word is
      // a content gap, not something the learner needs an error dialog for.
    }
  }

  /// Marks the current lesson complete (local cache + server) and advances
  /// to the next lesson in the module, or exits the lesson flow if this was
  /// the last one. Shared by the no-quiz "Finish/Next Lesson" button and by
  /// the "Take Quiz" flow once the quiz is passed — passing a quiz is a way
  /// of finishing the lesson, not a separate dead end.
  Future<void> _completeAndAdvance() async {
    final currentLesson = lesson;
    if (currentLesson == null) return;

    final currentUserId = await StorageService.getUserId();

    await progressService.markCompleted(
      courseId: widget.courseId,
      lessonId: currentLesson.id,
    );

    if (currentUserId != null) {
      try {
        await progressRepository.markLessonComplete(
          userId: currentUserId,
          lessonId: currentLesson.id,
        );
      } catch (_) {
        // Local cache above still lets the learner keep moving even if
        // the server call fails.
      }
    }

    if (!mounted) return;

    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.lessonCompletedMessage)));

    final currentIndex = siblingLessons.indexWhere(
      (item) => item.id == currentLesson.id,
    );
    final hasNextLesson =
        currentIndex != -1 && currentIndex < siblingLessons.length - 1;

    if (hasNextLesson) {
      _goToLesson(siblingLessons[currentIndex + 1].id);
    } else {
      _leave();
    }
  }

  /// Moving between lessons goes through the router, so the address bar and a
  /// page refresh stay on the lesson that is on screen.
  void _goToLesson(String lessonId) =>
      context.go('/courses/${widget.courseId}/lessons/$lessonId');

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/courses/${widget.courseId}');
    }
  }

  Future<void> _onBadgesEarned(List<BadgeEntry> badges) async {
    if (!mounted || badges.isEmpty) return;
    await BadgeEarnedDialog.show(context, badges);
  }

  Widget _picture(LessonImage image) {
    Widget broken(BuildContext context, Object error, StackTrace? stack) =>
        Container(
          color: AppColors.surface,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image_outlined),
        );
    final local = offlineImagePaths[image.id];
    return local != null
        ? Image.file(File(local), fit: BoxFit.cover, errorBuilder: broken)
        : Image.network(
            AppConfig.resolveUrl(image.imageUrl),
            fit: BoxFit.cover,
            errorBuilder: broken,
            semanticLabel: image.word,
          );
  }

  Widget _framed(Widget child) => LearnerShell(
    activeNavKey: 'courses',
    child: NdaPageBackground(child: child),
  );

  @override
  Widget build(BuildContext context) {
    final isFrench = ref.watch(localeProvider).languageCode == 'fr';
    final l10n = AppLocalizations.of(context);

    if (isLoading) {
      return _framed(
        const PageWidth(
          maxWidth: LessonWorkspace.readingWidth,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: ShimmerListLoader(itemCount: 3, itemHeight: 140),
          ),
        ),
      );
    }

    if (hasError || lesson == null) {
      return _framed(_LessonNotFound(onRetry: loadLesson, onBack: _leave));
    }

    final currentLesson = lesson!;
    final currentIndex = siblingLessons.indexWhere(
      (item) => item.id == currentLesson.id,
    );
    final total = siblingLessons.length;
    final hasPreviousLesson = currentIndex > 0;
    final hasNextLesson = currentIndex != -1 && currentIndex < total - 1;
    final content = localizedText(
      currentLesson.content,
      currentLesson.frenchContent,
      isFrench,
    );
    final course = courseDetail;
    final position = currentIndex == -1
        ? l10n.lessonNumberLabel(currentLesson.orderNumber)
        : l10n.lessonPositionLabel(currentIndex + 1, total);
    final completed = completedLessonIds;
    final done = completed == null
        ? null
        : siblingLessons.where((l) => completed.contains(l.id)).length;
    final cards = LessonCards.parse(formatLessonText(content));
    // A quiz that cannot be taken is announced, not offered, and does not hold
    // the learner back. Nothing is recorded as passed, so a certificate still
    // waits for it.
    final readyQuiz = (quiz?.isReady ?? false) ? quiz : null;
    final quizPreparing = quiz != null && readyQuiz == null;
    final hasPractice = vocabulary.isNotEmpty || readyQuiz != null;

    final breadcrumb = [
      if (course != null)
        localizedText(course.title, course.frenchTitle, isFrench),
      if (parentModuleTitle != null)
        localizedText(parentModuleTitle!, parentModuleFrenchTitle, isFrench),
    ];

    return _framed(
      LessonWorkspace(
        heading: [
          AppHeader(onBack: _leave, title: position),
          const SizedBox(height: AppSpacing.md),
          if (breadcrumb.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => context.go('/courses/${widget.courseId}'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
                child: Text(
                  breadcrumb.join('  \u203a  '),
                  style: AppTypography.caption,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (isOfflineFallback) ...[
            _offlineNotice(l10n),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        heroBuilder: (openOutline) => LessonHero(
          title: localizedText(
            currentLesson.title,
            currentLesson.frenchTitle,
            isFrench,
          ),
          eyebrow: course != null ? _levelLabel(l10n, course.level) : null,
          summary: localizedText(
            currentLesson.summary,
            currentLesson.frenchSummary,
            isFrench,
          ),
          progress: done == null || total == 0 ? null : done / total,
          progressLabel: done == null
              ? null
              : l10n.lessonModuleProgressLabel(done, total),
          bookmarked: bookmarkId != null,
          onBookmark: userId != null && !isOfflineFallback
              ? _toggleBookmark
              : null,
          bookmarkTooltip: bookmarkId != null
              ? l10n.bookmarkRemoveTooltip
              : l10n.bookmarkAddTooltip,
          outlineLabel: l10n.lessonOutlineTitle,
          onOutline: openOutline,
        ),
        outlineBuilder: course == null
            ? null
            : (beforeSelect) => LessonOutline(
                course: course,
                currentLessonId: currentLesson.id,
                completed: completed,
                isFrench: isFrench,
                onSelect: (id) {
                  beforeSelect?.call();
                  _goToLesson(id);
                },
              ),
        lessonView: LessonReadingView(
          content: content,
          isFrench: isFrench,
          onPlayAudio: currentLesson.audioUrl.isEmpty
              ? null
              : () => _playAudio(
                  currentLesson.audioUrl,
                  localPath: offlineLessonAudioPath,
                ),
          images: [
            for (final image in lessonImages) (_picture(image), image.word),
          ],
          conversation: currentLesson.conversation,
        ),
        cardsView: cards == null
            ? null
            : LessonCardsView(
                key: ValueKey('${currentLesson.id}-$isFrench'),
                cards: cards,
              ),
        practiceView: hasPractice
            ? _practice(l10n, isFrench, currentLesson)
            : null,
        footer: LessonStepBar(
          previousLabel: l10n.previousLessonButton,
          onPrevious: hasPreviousLesson
              ? () => _goToLesson(siblingLessons[currentIndex - 1].id)
              : null,
          primaryLabel: readyQuiz != null
              ? l10n.takeQuizButton
              : hasNextLesson
              ? l10n.nextLessonButton
              : l10n.finishLessonButton,
          primaryIcon: readyQuiz != null
              ? Icons.quiz
              : hasNextLesson
              ? Icons.arrow_forward
              : Icons.check_circle,
          note: quizPreparing
              ? l10n.quizBeingPreparedMessage
              : readyQuiz != null && isOfflineFallback
              ? l10n.quizRequiresConnectivityMessage
              : null,
          onPrimary: readyQuiz == null
              ? _completeAndAdvance
              : isOfflineFallback
              ? null
              : () async {
                  final passed = await context.push<bool>(
                    '/courses/${widget.courseId}/lessons/${currentLesson.id}/quiz',
                  );
                  if (passed == true) await _completeAndAdvance();
                },
        ),
      ),
    );
  }

  Widget _offlineNotice(AppLocalizations l10n) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: AppColors.secondary.withValues(alpha: 0.12),
      borderRadius: AppRadius.small,
    ),
    child: Row(
      children: [
        const Icon(Icons.cloud_off, size: 18, color: AppColors.goldText),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            l10n.downloadedOfflineLabel,
            style: AppTypography.caption.copyWith(
              color: AppColors.goldText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  /// Saying words aloud, the word round and a look at the quiz: only what this
  /// lesson's linked words and quiz support.
  Widget _practice(AppLocalizations l10n, bool isFrench, Lesson currentLesson) {
    final primaryWord = vocabulary.isNotEmpty ? vocabulary.first : null;
    final firstQuestion = (quiz?.isReady ?? false)
        ? quiz!.questions.first
        : null;
    final hasAudio = (primaryWord?.audioUrl ?? '').isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (PracticeSet.fromLesson(vocabulary) != null) ...[
          FilledButton(
            onPressed: () =>
                context.push('/practice-words?lessonId=${currentLesson.id}'),
            child: Text(l10n.practiseLessonWordsButton),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (primaryWord != null) ...[
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasAudio
                      ? l10n.listenAndRepeatTitle
                      : l10n.practiseSayingTitle,
                  style: AppTypography.title,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (hasAudio) ...[
                      IconButton.outlined(
                        tooltip: l10n.listenAndRepeatTitle,
                        onPressed: () => _playAudio(
                          primaryWord.audioUrl!,
                          localPath: offlineVocabAudioPaths[primaryWord.id],
                        ),
                        icon: const Icon(Icons.volume_up),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            primaryWord.word,
                            style: AppTypography.lessonBodyStrong.copyWith(
                              fontSize: 24,
                            ),
                          ),
                          if ((primaryWord.phoneticTranscription ?? '')
                              .isNotEmpty)
                            Text(
                              '/${primaryWord.phoneticTranscription}/',
                              style: AppTypography.caption.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          Text(
                            (isFrench
                                    ? primaryWord.frenchMeaning
                                    : primaryWord.englishMeaning) ??
                                '',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  hasAudio
                      ? l10n.tapSpeakerRepeatCaption
                      : l10n.readAndRepeatCaption,
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PronunciationRecorder(
            targetText: primaryWord.word,
            vocabularyId: primaryWord.id,
            lessonId: currentLesson.id,
            onNewlyEarnedBadges: _onBadgesEarned,
          ),
        ],
        if (firstQuestion != null) ...[
          const SizedBox(height: AppSpacing.lg),
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.quickCheckTitle, style: AppTypography.title),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  localizedText(
                    firstQuestion.questionText,
                    firstQuestion.frenchQuestionText,
                    isFrench,
                  ),
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.md),
                ...firstQuestion.choices.map((choice) {
                  final selected = quickCheckSelectedChoiceId == choice.id;
                  final revealed = quickCheckSelectedChoiceId != null;
                  // Which choice is correct is not sent to the learner, so
                  // this only marks their own pick; the quiz does the grading.
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      borderRadius: AppRadius.medium,
                      onTap: revealed
                          ? null
                          : () => setState(
                              () => quickCheckSelectedChoiceId = choice.id,
                            ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withValues(alpha: 0.1)
                              : AppColors.surface,
                          borderRadius: AppRadius.medium,
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.divider,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                localizedText(
                                  choice.choiceText,
                                  choice.frenchChoiceText,
                                  isFrench,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LessonNotFound extends StatelessWidget {
  const _LessonNotFound({required this.onRetry, required this.onBack});

  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          EmptyState(
            icon: Icons.error_outline,
            iconColor: AppColors.error,
            title: l10n.lessonNotFoundTitle,
            message: l10n.lessonNotFoundMessage,
            action: PrimaryButton(label: l10n.commonRetry, onPressed: onRetry),
          ),
        ],
      ),
    );
  }
}
