import 'package:flutter/material.dart';
import '../../app/ad_service.dart';
import '../../app/review_manager.dart';
import '../../app/subscription_service.dart';
import '../../data/arena_store.dart';
import '../../models/quiz_models.dart';
import '../arena_theme.dart';
import 'campaign_play_screen.dart';

class DeckStudioTab extends StatelessWidget {
  final ArenaStore store;
  final AdService ads;
  final SubscriptionService subscription;
  final ReviewManager reviews;

  const DeckStudioTab({
    super.key,
    required this.store,
    required this.ads,
    required this.subscription,
    required this.reviews,
  });

  @override
  Widget build(BuildContext context) {
    final decks = store.customDecks;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Deck Studio',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Author custom trivia decks and play them solo or in Pass & Play Duels.',
                    style: TextStyle(color: ArenaTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => _openEditor(context, null),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Deck'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (decks.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.library_books_rounded,
                    size: 48,
                    color: ArenaTheme.teal,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No custom decks yet',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Create study quizzes, party trivia sets, or family challenge decks stored privately on your device.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ArenaTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openEditor(context, null),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Create Your First Deck'),
                  ),
                ],
              ),
            ),
          )
        else
          for (final deck in decks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              deck.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openEditor(context, deck),
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: 'Edit deck',
                          ),
                          IconButton(
                            onPressed: () => store.deleteCustomDeck(deck.id),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: ArenaTheme.coral,
                            ),
                            tooltip: 'Delete deck',
                          ),
                        ],
                      ),
                      if (deck.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          deck.description,
                          style: const TextStyle(color: ArenaTheme.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            '${deck.questions.length} question${deck.questions.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              color: ArenaTheme.teal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: deck.questions.isEmpty
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => CampaignPlayScreen(
                                          title: deck.title,
                                          chapterId: deck.id,
                                          accentColor: ArenaTheme.indigo,
                                          questions: deck.questions,
                                          store: store,
                                          ads: ads,
                                          subscription: subscription,
                                          reviews: reviews,
                                          recordChapterProgress: false,
                                        ),
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Play Deck'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Future<void> _openEditor(BuildContext context, CustomDeck? existing) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DeckEditorScreen(store: store, existing: existing),
      ),
    );
  }
}

class DeckEditorScreen extends StatefulWidget {
  final ArenaStore store;
  final CustomDeck? existing;

  const DeckEditorScreen({
    super.key,
    required this.store,
    this.existing,
  });

  @override
  State<DeckEditorScreen> createState() => _DeckEditorScreenState();
}

class _DeckEditorScreenState extends State<DeckEditorScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late List<QuizQuestion> _questions;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _questions = List<QuizQuestion>.from(widget.existing?.questions ?? const []);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _addQuestionDialog() async {
    final promptCtrl = TextEditingController();
    final optCtrls = List.generate(4, (_) => TextEditingController());
    final expCtrl = TextEditingController();
    var correctIdx = 0;

    final created = await showDialog<QuizQuestion>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: ArenaTheme.bgCard,
          title: const Text('Add Question'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: promptCtrl,
                  decoration: const InputDecoration(labelText: 'Question prompt'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => setModalState(() => correctIdx = i),
                          icon: Icon(
                            correctIdx == i
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: correctIdx == i
                                ? ArenaTheme.mint
                                : ArenaTheme.textSecondary,
                          ),
                          tooltip: 'Mark as correct answer',
                        ),
                        Expanded(
                          child: TextField(
                            controller: optCtrls[i],
                            decoration: InputDecoration(
                              labelText: 'Option ${String.fromCharCode(65 + i)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Fact / explanation (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final prompt = promptCtrl.text.trim();
                final opts = optCtrls
                    .map((c) => c.text.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();
                if (prompt.isEmpty || opts.length < 2) return;
                final safeIdx = correctIdx < opts.length ? correctIdx : 0;
                Navigator.of(ctx).pop(
                  QuizQuestion(
                    id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
                    chapterId: 'custom',
                    prompt: prompt,
                    options: opts,
                    correctIndex: safeIdx,
                    explanation: expCtrl.text.trim(),
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (created != null) {
      setState(() => _questions.add(created));
    }
  }

  Future<void> _saveDeck() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a deck title.')),
      );
      return;
    }
    final deck = CustomDeck(
      id: widget.existing?.id ?? 'deck-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: _descCtrl.text.trim(),
      questions: _questions,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await widget.store.saveCustomDeck(deck);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Create Deck' : 'Edit Deck'),
        actions: [
          TextButton(
            onPressed: _saveDeck,
            child: const Text('Save', style: TextStyle(color: ArenaTheme.teal)),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Deck Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    'Questions (${_questions.length})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _addQuestionDialog,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Question'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _questions.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      title: Text(_questions[i].prompt),
                      subtitle: Text(
                        'Answer: ${_questions[i].options[_questions[i].correctIndex]}',
                        style: const TextStyle(color: ArenaTheme.mint),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: ArenaTheme.coral,
                        ),
                        onPressed: () => setState(() => _questions.removeAt(i)),
                      ),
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
