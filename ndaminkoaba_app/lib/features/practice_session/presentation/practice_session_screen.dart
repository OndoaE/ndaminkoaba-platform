import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../config/app_config.dart';
import '../../../core/language/learning_language_provider.dart';
import '../../../core/locale/locale_provider.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/empty_state.dart';
import '../../../design_system/widgets/shimmer_list_loader.dart';
import '../../../l10n/app_localizations.dart';
import '../../vocabulary/data/vocabulary_repository.dart';
import '../../vocabulary/domain/vocabulary_word.dart';
import '../domain/practice_set.dart';
import 'practice_widgets.dart';

enum _Stage { meet, choice, match, done }

/// A short, one-task-per-screen practice round: meet three words, answer two
/// questions, then match them. It reads vocabulary and saves nothing, so it
/// never changes course progress, streaks or certificates.
class PracticeSessionScreen extends ConsumerStatefulWidget {
  const PracticeSessionScreen({super.key, this.lessonId});

  /// Practises this lesson's words; otherwise today's words.
  final String? lessonId;

  @override
  ConsumerState<PracticeSessionScreen> createState() =>
      _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends ConsumerState<PracticeSessionScreen> {
  final repository = VocabularyRepository();
  AudioPlayer? _player;

  bool isLoading = true;
  bool loadFailed = false;
  PracticeSet? set;
  List<ChoiceExercise> exercises = const [];
  List<VocabularyWord> meanings = const [];

  _Stage stage = _Stage.meet;
  int wordIndex = 0;
  int exerciseIndex = 0;
  String? pickedId;
  bool checked = false;
  bool askedToChoose = false;
  int rightFirstTime = 0;

  String? matchPick;
  final Set<String> matched = {};
  String? matchNote;
  bool matchMissed = false;
  bool audioFailed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      isLoading = true;
      loadFailed = false;
    });
    try {
      final lessonId = widget.lessonId;
      final words = lessonId != null
          ? await repository.getVocabulary(lessonId: lessonId)
          : await repository.getVocabulary(
              difficulty: 'BEGINNER',
              languageId: ref.read(currentLearningLanguageProvider),
            );
      final built = lessonId != null
          ? PracticeSet.fromLesson(words)
          : PracticeSet.daily(words, DateTime.now());
      if (!mounted) return;
      setState(() {
        set = built;
        isLoading = false;
        if (built != null) _restart(built);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loadFailed = true;
        isLoading = false;
      });
    }
  }

  void _restart(PracticeSet built) {
    exercises = built.choiceExercises();
    meanings = built.matchMeanings();
    stage = _Stage.meet;
    wordIndex = 0;
    exerciseIndex = 0;
    pickedId = null;
    checked = false;
    askedToChoose = false;
    rightFirstTime = 0;
    matchPick = null;
    matched.clear();
    matchNote = null;
    matchMissed = false;
    audioFailed = false;
  }

  Future<void> _play(VocabularyWord word, {double speed = 1}) async {
    setState(() => audioFailed = false);
    try {
      final player = _player ??= AudioPlayer();
      await player.setUrl(AppConfig.resolveUrl(word.audioUrl!));
      await player.setSpeed(speed);
      await player.play();
    } catch (_) {
      if (mounted) setState(() => audioFailed = true);
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/dashboard');
    }
  }

  void _check() {
    if (pickedId == null) {
      setState(() => askedToChoose = true);
      return;
    }
    setState(() {
      checked = true;
      if (pickedId == exercises[exerciseIndex].target.id) rightFirstTime++;
    });
  }

  void _continue() {
    setState(() {
      audioFailed = false;
      if (stage == _Stage.choice && exerciseIndex < exercises.length - 1) {
        exerciseIndex++;
        pickedId = null;
        checked = false;
      } else if (stage == _Stage.choice) {
        stage = _Stage.match;
      } else {
        if (!matchMissed) rightFirstTime++;
        stage = _Stage.done;
      }
    });
  }

  void _pickMeaning(VocabularyWord word, AppLocalizations l10n) {
    if (matched.contains(word.id)) return;
    setState(() {
      if (matchPick == null) {
        matchNote = l10n.practiceMatchPickLeft;
      } else if (matchPick != word.id) {
        matchNote = l10n.practiceMatchWrong;
        matchMissed = true;
      } else {
        matched.add(word.id);
        matchPick = null;
        matchNote = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final french = ref.watch(localeProvider).languageCode == 'fr';
    final current = set;

    if (isLoading || current == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.practiceClose,
            icon: const Icon(Icons.close),
            onPressed: _close,
          ),
        ),
        body: isLoading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: ShimmerListLoader(itemCount: 3, itemHeight: 96),
              )
            : Center(
                child: EmptyState(
                  icon: loadFailed
                      ? Icons.wifi_off_outlined
                      : Icons.menu_book_outlined,
                  title: loadFailed
                      ? l10n.commonSomethingWrong
                      : l10n.practiceUnavailable,
                  action: loadFailed
                      ? FilledButton(
                          onPressed: load,
                          child: Text(l10n.commonRetry),
                        )
                      : null,
                ),
              ),
      );
    }

    final done = stage == _Stage.done;
    return Scaffold(
      backgroundColor: done ? AppColors.deep : AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: done
                ? _buildDone(l10n, french, current)
                : Column(
                    children: [
                      PracticeTopBar(
                        step: switch (stage) {
                          _Stage.meet => wordIndex + 1,
                          _Stage.choice => PracticeSet.size + exerciseIndex + 1,
                          _ => PracticeSet.size + exercises.length + 1,
                        },
                        steps: PracticeSet.size + exercises.length + 1,
                        closeLabel: l10n.practiceClose,
                        onClose: _close,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                          child: switch (stage) {
                            _Stage.meet => _buildMeet(l10n, french, current),
                            _Stage.choice => _buildChoice(l10n, french),
                            _ => _buildMatch(l10n, french, current),
                          },
                        ),
                      ),
                      _buildBottom(l10n, french, current),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeet(AppLocalizations l10n, bool french, PracticeSet current) {
    final word = current.words[wordIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.practiceNewWordCount(wordIndex + 1, PracticeSet.size),
          style: PracticeStyles.kicker,
        ),
        const SizedBox(height: 10),
        Text(l10n.practiceMeetTitle, style: PracticeStyles.heading),
        const SizedBox(height: 20),
        PracticeWordCard(
          word: word.word,
          meaning: PracticeSet.meaningOf(word, french: french),
        ),
        if (PracticeSet.hasAudio(word)) ...[
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PracticePlayButton(
                label: l10n.practicePlayWord,
                onPressed: () => _play(word),
              ),
              const SizedBox(width: 18),
              OutlinedButton(
                onPressed: () => _play(word, speed: 0.75),
                child: Text(l10n.practiceSlow),
              ),
            ],
          ),
        ],
        if (audioFailed) PracticeNote(l10n.practiceAudioFailed),
      ],
    );
  }

  Widget _buildChoice(AppLocalizations l10n, bool french) {
    final exercise = exercises[exerciseIndex];
    final target = exercise.target;
    final showsWords = exercise.kind != ExerciseKind.meaningForWord;
    final question = switch (exercise.kind) {
      ExerciseKind.listen => l10n.practiceListenQuestion,
      ExerciseKind.wordForMeaning => l10n.practiceWordQuestion(
        PracticeSet.meaningOf(target, french: french),
      ),
      ExerciseKind.meaningForWord => l10n.practiceMeaningQuestion,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(question, style: PracticeStyles.heading),
        const SizedBox(height: 18),
        if (exercise.kind == ExerciseKind.listen) ...[
          Center(
            child: PracticePlayButton(
              label: l10n.practicePlayWord,
              onPressed: () => _play(target),
            ),
          ),
          if (audioFailed) PracticeNote(l10n.practiceAudioFailed),
          const SizedBox(height: 18),
        ],
        if (exercise.kind == ExerciseKind.meaningForWord) ...[
          PracticeWordCard(word: target.word, compact: true),
          const SizedBox(height: 18),
        ],
        for (final option in exercise.options) ...[
          PracticeAnswerButton(
            label: showsWords
                ? option.word
                : PracticeSet.meaningOf(option, french: french),
            isWord: showsWords,
            state: !checked
                ? (pickedId == option.id
                      ? AnswerState.selected
                      : AnswerState.idle)
                : option.id == target.id
                ? AnswerState.right
                : pickedId == option.id
                ? AnswerState.wrong
                : AnswerState.idle,
            onPressed: checked
                ? null
                : () => setState(() {
                    pickedId = option.id;
                    askedToChoose = false;
                  }),
          ),
          const SizedBox(height: 12),
        ],
        if (askedToChoose) PracticeNote(l10n.practiceChooseFirst),
      ],
    );
  }

  Widget _buildMatch(AppLocalizations l10n, bool french, PracticeSet current) {
    Widget column(List<VocabularyWord> items, {required bool isWord}) => Column(
      children: [
        for (final item in items) ...[
          PracticeAnswerButton(
            label: isWord
                ? item.word
                : PracticeSet.meaningOf(item, french: french),
            isWord: isWord,
            centered: true,
            state: matched.contains(item.id)
                ? AnswerState.right
                : isWord && matchPick == item.id
                ? AnswerState.selected
                : AnswerState.idle,
            onPressed: matched.contains(item.id)
                ? null
                : isWord
                ? () => setState(() {
                    matchPick = item.id;
                    matchNote = null;
                  })
                : () => _pickMeaning(item, l10n),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.practiceMatchTitle, style: PracticeStyles.heading),
        const SizedBox(height: 8),
        Text(l10n.practiceMatchHint, style: AppTypography.caption),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: column(current.words, isWord: true)),
            const SizedBox(width: 12),
            Expanded(child: column(meanings, isWord: false)),
          ],
        ),
        if (matchNote != null) PracticeNote(matchNote!),
      ],
    );
  }

  Widget _buildBottom(AppLocalizations l10n, bool french, PracticeSet current) {
    if (stage == _Stage.choice && checked) {
      final target = exercises[exerciseIndex].target;
      final right = pickedId == target.id;
      return PracticeFeedback(
        good: right,
        title: right ? l10n.practiceCorrect : l10n.practiceWrong,
        message: l10n.practiceTruth(
          target.word,
          PracticeSet.meaningOf(target, french: french),
        ),
        buttonLabel: l10n.continueButton,
        onContinue: _continue,
      );
    }
    if (stage == _Stage.match) {
      if (matched.length < PracticeSet.size) return const SizedBox.shrink();
      return PracticeFeedback(
        good: true,
        title: l10n.practiceAllMatched,
        message: l10n.practiceAllMatchedDetail,
        buttonLabel: l10n.continueButton,
        onContinue: _continue,
      );
    }

    final lastWord = wordIndex == PracticeSet.size - 1;
    return PracticeBottomButton(
      label: stage == _Stage.meet
          ? (lastWord ? l10n.practiceStart : l10n.practiceNextWord)
          : l10n.practiceCheck,
      onPressed: stage == _Stage.meet
          ? () => setState(() {
              audioFailed = false;
              if (lastWord) {
                stage = _Stage.choice;
              } else {
                wordIndex++;
              }
            })
          : _check,
    );
  }

  Widget _buildDone(AppLocalizations l10n, bool french, PracticeSet current) {
    return PracticeComplete(
      nnangaMessage: l10n.practiceNnangaMessage,
      kicker: l10n.practiceCompleteKicker,
      title: l10n.practiceCompleteTitle(PracticeSet.size),
      words: [
        for (final word in current.words)
          (word.word, PracticeSet.meaningOf(word, french: french)),
      ],
      score: l10n.practiceScore(rightFirstTime, exercises.length + 1),
      note: l10n.practiceNotCounted,
      againLabel: l10n.practiceAgain,
      doneLabel: l10n.practiceDone,
      onAgain: () => setState(() => _restart(current)),
      onDone: _close,
    );
  }
}
