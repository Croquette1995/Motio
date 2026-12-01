import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../application/quiz_generator_service.dart';
import '../application/referentiel_controllers.dart';
import '../domain/conjugation.dart';
import '../domain/declension.dart';
import '../domain/grammar_lesson.dart';
import '../domain/text_normalizer.dart';
import 'grammar_type_l10n.dart';

class LessonPracticeScreen extends ConsumerStatefulWidget {
  final int lessonId;
  final GrammarLessonRecord? previewLesson;

  const LessonPracticeScreen({
    super.key,
    required this.lessonId,
    this.previewLesson,
  });

  @override
  ConsumerState<LessonPracticeScreen> createState() =>
      _LessonPracticeScreenState();
}

class _LessonPracticeScreenState extends ConsumerState<LessonPracticeScreen> {
  final TextEditingController _answerCtrl = TextEditingController();
  bool _loaded = false;
  List<QuizQuestionItem> _questions = [];
  String _langCode = 'fr';
  int _index = 0;
  AnswerEvaluation? _evaluation;
  String? _selectedQcm;
  final Map<String, ExerciseResult> _results = {};
  double _totalPoints = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    final repo = ref.read(referentielRepositoryProvider);
    final lesson =
        widget.previewLesson ?? await repo.getLessonById(widget.lessonId);
    if (lesson == null) {
      if (mounted) setState(() => _loaded = true);
      return;
    }
    final lang = await repo.getLanguageById(lesson.langId);
    if (lang == null) {
      if (mounted) setState(() => _loaded = true);
      return;
    }

    final verbs = <ConjugationRecord>[];
    for (final id in lesson.linkedVerbIds) {
      final v = await repo.getConjugationById(id);
      if (v != null) verbs.add(v);
    }
    final decls = <DeclensionRecord>[];
    for (final id in lesson.linkedDeclensionIds) {
      final d = await repo.getDeclensionById(id);
      if (d != null) decls.add(d);
    }

    final items = QuizGeneratorService.buildLessonSession(
      lesson: lesson,
      profile: lang.grammarProfile,
      linkedVerbs: verbs,
      linkedDeclensions: decls,
    );

    if (mounted) {
      setState(() {
        _langCode = lang.code;
        _questions = items;
        _loaded = true;
      });
    }
  }

  void _submitAnswer(String rawInput) {
    if (_evaluation != null || _questions.isEmpty) return;
    final q = _questions[_index];
    final eval = TextNormalizer.evaluateAnswer(
      input: rawInput,
      expected: q.answer,
      acceptedAnswers: q.acceptedAnswers,
      variants: q.variants,
      langCode: _langCode,
    );

    setState(() {
      _evaluation = eval;
      _totalPoints += eval.status.points;
      _results[q.id] = ExerciseResult(
        score: eval.status.points,
        attempts: 1,
        lastAt: DateTime.now(),
      );
    });
  }

  Future<void> _nextQuestion() async {
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _evaluation = null;
        _selectedQcm = null;
        _answerCtrl.clear();
      });
      return;
    }

    if (widget.previewLesson == null && _questions.isNotEmpty) {
      final repo = ref.read(referentielRepositoryProvider);
      await repo.saveLessonSessionResult(
        lessonId: widget.lessonId,
        newResults: _results,
        totalCount: _questions.length,
      );
      ref.invalidate(lessonProgressMapProvider);
    }

    if (mounted) {
      setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: layout.isCompactHeight ? 48.0 : null,
          title: AdaptiveText.title(
            l10n.practiceTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(child: CircularProgressIndicator(color: b.slate)),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: layout.isCompactHeight ? 48.0 : null,
          title: AdaptiveText.title(
            l10n.practiceTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(
          child: AdaptivePageContainer(
            child: ReadableMeasureBox(
              child: AdaptiveText.body(
                l10n.practiceNoExercises,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    if (_finished) {
      final pct = ((_totalPoints / _questions.length) * 100).round();
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: layout.isCompactHeight ? 48.0 : null,
          title: AdaptiveText.title(
            l10n.practiceResultsTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: layout.gutter),
            child: AdaptivePageContainer(
              child: ReadableMeasureBox(
                child: Container(
                  padding: EdgeInsets.all(layout.isCompactHeight ? 18 : 24),
                  decoration: BoxDecoration(
                    color: b.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: b.slate, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: b.slate,
                        offset: const Offset(3, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AdaptiveText.metric(
                        '$pct%',
                        maxFontSize: 42,
                        style: t.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: b.slate,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AdaptiveText.title(
                        l10n.practiceScore(
                          _totalPoints.toStringAsFixed(1),
                          _questions.length,
                        ),
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(color: b.slate),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => context.pop(),
                          child: Text(l10n.practiceFinish),
                        ),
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

    final q = _questions[_index];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: layout.isCompactHeight ? 48.0 : null,
        title: AdaptiveText.title(
          l10n.practiceExerciseCounter(_index + 1, _questions.length),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: b.slate,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(vertical: layout.gutter),
        children: [
          AdaptivePageContainer(
            child: ReadableMeasureBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BauhausProgress(done: _index, total: _questions.length),
                  SizedBox(height: layout.gutter),
                  Container(
                    padding: EdgeInsets.all(layout.isCompactHeight ? 14 : 18),
                    decoration: BoxDecoration(
                      color: b.cardSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: b.slate, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: b.slate,
                          offset: const Offset(3, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: q.isGenerated
                                    ? b.pastelBlue.withValues(alpha: 0.3)
                                    : b.pastelYellow,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: b.slate, width: 1),
                              ),
                              child: AdaptiveText.label(
                                q.isGenerated
                                    ? l10n.practiceDynamicQuiz
                                    : lessonExerciseTypeLabel(l10n, q.type)
                                        .toUpperCase(),
                                maxLines: 1,
                                minFontSize: 9,
                                maxFontSize: 11.5,
                                style: t.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: b.slate,
                                ),
                              ),
                            ),
                            if (q.isIrregular)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: b.pastelRed.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: b.slate, width: 1),
                                ),
                                child: AdaptiveText.label(
                                  l10n.practiceIrregularWord,
                                  maxLines: 1,
                                  minFontSize: 9,
                                  maxFontSize: 11.5,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: b.slate,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AdaptiveText.title(
                          q.prompt,
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: b.slate,
                          ),
                        ),
                        if (q.sentenceBefore.isNotEmpty ||
                            q.sentenceAfter.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: b.chalk,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: b.lineGrey,
                                width: 1.2,
                              ),
                            ),
                            child: AdaptiveText.body(
                              '${q.sentenceBefore}______${q.sentenceAfter}',
                              style: t.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: b.slate,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: layout.gutter),
                  if (q.type == LessonExerciseType.qcm &&
                      q.qcmOptions.isNotEmpty)
                    AdaptiveResponsiveGrid(
                      minItemWidth: 200,
                      minColumns: 1,
                      maxColumns: 2,
                      children: q.qcmOptions.map((opt) {
                        return OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _selectedQcm == opt
                                ? b.pastelYellow
                                : b.cardSurface,
                            alignment: Alignment.centerLeft,
                          ),
                          onPressed: _evaluation == null
                              ? () {
                                  setState(() => _selectedQcm = opt);
                                  _submitAnswer(opt);
                                }
                              : null,
                          child: SizedBox(
                            width: double.infinity,
                            child: AdaptiveText.body(
                              opt,
                              style: t.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: b.slate,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  else ...[
                    TextField(
                      controller: _answerCtrl,
                      enabled: _evaluation == null,
                      decoration: InputDecoration(
                        labelText: l10n.practiceYourAnswer,
                        hintText: l10n.practiceTypeExactForm,
                      ),
                      onSubmitted: (val) => _submitAnswer(val),
                    ),
                    const SizedBox(height: 12),
                    if (_evaluation == null)
                      FilledButton(
                        onPressed: () => _submitAnswer(_answerCtrl.text),
                        child: Text(l10n.practiceSubmit),
                      ),
                  ],
                  if (_evaluation != null) ...[
                    SizedBox(height: layout.gutter),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: switch (_evaluation!.status) {
                          AnswerStatus.correct => b.pastelMint.withValues(
                            alpha: 0.4,
                          ),
                          AnswerStatus.almost => b.pastelYellow.withValues(
                            alpha: 0.45,
                          ),
                          AnswerStatus.wrong => b.pastelRed.withValues(
                            alpha: 0.3,
                          ),
                        },
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: b.slate, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdaptiveText.title(
                            switch (_evaluation!.status) {
                              AnswerStatus.correct =>
                                l10n.practiceFeedbackExact,
                              AnswerStatus.almost =>
                                l10n.practiceFeedbackAlmost,
                              AnswerStatus.wrong =>
                                l10n.practiceFeedbackIncorrect,
                            },
                            style: t.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: b.slate,
                            ),
                          ),
                          if (_evaluation!.isWrong) ...[
                            const SizedBox(height: 6),
                            AdaptiveText.body(
                              l10n.practiceExpectedAnswer(q.answer),
                              style: t.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: b.slate,
                              ),
                            ),
                            if (q.explanation.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              AdaptiveText.body(
                                q.explanation,
                                style: t.bodyMedium?.copyWith(color: b.slate),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _nextQuestion,
                      child: Text(
                        _index + 1 < _questions.length
                            ? l10n.practiceNext
                            : l10n.practiceSeeScore,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
