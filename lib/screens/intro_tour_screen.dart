import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/intro_stages.dart';

/// İlk kurulumda bir kez gösterilen tanıtım turu (URUN_SPEC T-1, T-5).
///
/// Üstte dokunulabilen bir sahne, altta kısa anlatım durur. Sahneler
/// `widgets/intro_stages.dart` içindedir. Bir kez gösterme kararı burada
/// değil [AppState.shouldShowIntro] içinde verilir.
class IntroTourScreen extends StatefulWidget {
  const IntroTourScreen({
    super.key,
    required this.appState,
    required this.onDone,
    required this.onStartFirstPuzzle,
  });

  final AppState appState;

  /// Tur geçildi: ana ekrana dönülür.
  final VoidCallback onDone;

  /// Son sayfadaki buton: tur biter ve ilk bulmaca açılır.
  final VoidCallback onStartFirstPuzzle;

  @override
  State<IntroTourScreen> createState() => _IntroTourScreenState();
}

typedef _Copy = ({String title, String body});

class _IntroTourScreenState extends State<IntroTourScreen> {
  static const int _pageCount = 5;

  final PageController _controller = PageController();
  int _page = 0;
  bool _finished = false;

  // Denemeler sayfalar arasında gidip gelince kaybolmaz.
  String? _typed;
  int _openedLetters = 0;
  bool _checked = false;

  bool get _isLast => _page == _pageCount - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish(VoidCallback then) {
    if (_finished) return;
    _finished = true;
    then();
  }

  void _goTo(int page) => _controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
  );

  void _type(String letter) {
    final feedback = widget.appState.feedback;
    letter == IntroWriteStage.answer
        ? feedback.wordSolved()
        : feedback.errorPulse();
    setState(() => _typed = letter);
  }

  void _openLetters(int count) {
    final feedback = widget.appState.feedback;
    final opened = math.min(2, _openedLetters + count);
    opened == 2 ? feedback.wordSolved() : feedback.hintUsed();
    setState(() => _openedLetters = opened);
  }

  void _check() {
    widget.appState.feedback.hintUsed();
    setState(() => _checked = true);
  }

  _Copy _copyFor(int page) => switch (page) {
    0 when _typed == IntroWriteStage.answer => (
      title: 'İşte bu kadar',
      body:
          'Tek harfle iki kelime çözdün: KARE ve ELMA. Kesişen kareye '
          'bir daha dokununca yatay ile dikey arasında geçersin.',
    ),
    0 when _typed != null => (
      title: 'Kareli’ye hoş geldin',
      body: 'Bu harf olmadı. KAR ile başlıyor, hangi şekil olabilir?',
    ),
    0 => (
      title: 'Kareli’ye hoş geldin',
      body: 'Soruyu oku, eksik harfi aşağıdan seç.',
    ),
    1 when _openedLetters == 2 => (
      title: 'Takılırsan ipucu al',
      body:
          'Kelime açıldı. İpucu almadan bitirdiğin bulmacalarda '
          'üç yıldız kazanabilirsin.',
    ),
    1 when _openedLetters == 1 => (
      title: 'Takılırsan ipucu al',
      body:
          'Harf açıldı. Yeni ipuçlarını, kelime çözdükçe kazandığın '
          'altınla alırsın.',
    ),
    1 when _checked => (
      title: 'Takılırsan ipucu al',
      body:
          'Kontrol yanlış harflerini kırmızı gösterir. Burada yanlış '
          'yok.',
    ),
    1 => (
      title: 'Takılırsan ipucu al',
      body:
          'Harf’e dokun, seçili kare açılsın. İlk Harf ve ilk Kontrol '
          'bizden.',
    ),
    2 => (
      title: 'Canın hangisini isterse',
      body: 'Beşi de ana ekranda, internet olmadan da oynanır.',
    ),
    3 => (
      title: 'Her gün yeni bulmaca',
      body:
          'Her gün çöz, serin uzasın. Pazar günleri büyük Pazar Eki '
          'çıkar. Bunlar için internet gerekir.',
    ),
    _ => (
      title: 'Gözüne göre ayarla',
      body: 'Sonradan Profil ve Ayarlar’dan değiştirebilirsin.',
    ),
  };

  Widget _stageFor(int page) => switch (page) {
    0 => IntroWriteStage(typed: _typed, onType: _type),
    1 => IntroHintStage(
      openedLetters: _openedLetters,
      onLetter: () => _openLetters(1),
      onWord: () => _openLetters(2),
      onCheck: _check,
    ),
    2 => const IntroModesStage(),
    3 => IntroDailyStage(dateLabel: widget.appState.todayDateLabel),
    _ => IntroLookStage(appState: widget.appState),
  };

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppPalette.isDarkMode
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _page > 0 ? _goTo(_page - 1) : _finish(widget.onDone);
        },
        child: Scaffold(
          backgroundColor: AppPalette.paper,
          body: CustomPaint(
            painter: IntroPaperPainter(
              AppPalette.hairline.withValues(alpha: 0.55),
            ),
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                        child: TextButton(
                          onPressed: () => _finish(widget.onDone),
                          child: Text(_isLast ? 'Ana ekrana geç' : 'Geç'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pageCount,
                        onPageChanged: (page) => setState(() => _page = page),
                        itemBuilder: (_, page) => Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: SizedBox.expand(
                                child: FittedBox(
                                  child: SizedBox.fromSize(
                                    size: introStageSize,
                                    child: MediaQuery.withNoTextScaling(
                                      child: _stageFor(page),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildPanel(constraints.maxHeight * 0.52),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(double maxHeight) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProgress(),
                  const SizedBox(height: 14),
                  Flexible(child: SingleChildScrollView(child: _buildCopy())),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _isLast
                          ? _finish(widget.onStartFirstPuzzle)
                          : _goTo(_page + 1),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(
                        _isLast ? 'İlk bulmacanı çöz' : 'Devam et',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Dolan bulmaca kareleri biçiminde ilerleme.
  Widget _buildProgress() {
    return Semantics(
      label: '${_page + 1}. sayfa, toplam $_pageCount',
      child: Row(
        children: [
          for (var i = 0; i < _pageCount; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 14,
              height: 14,
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                color: i < _page
                    ? AppPalette.ink
                    : i == _page
                    ? AppPalette.brass
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(3.5),
                border: Border.all(
                  color: i < _page
                      ? AppPalette.ink
                      : i == _page
                      ? AppPalette.brass
                      : AppPalette.hairlineStrong,
                  width: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// En uzun sayfanın metni her zaman yer tutar, böylece alt panel sayfa
  /// değişince veya deneme yapınca boy değiştirmez.
  Widget _buildCopy() {
    return Stack(
      children: [
        for (var page = 0; page < _pageCount; page++)
          if (page != _page) _hidden(_CopyText(_copyFor(page))),
        _hidden(
          const _CopyText((
            title: ' ',
            body:
                'Tek harfle iki kelime çözdün: KARE ve ELMA. Kesişen kareye '
                'bir daha dokununca yatay ile dikey arasında geçersin.',
          )),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          layoutBuilder: (current, previous) =>
              Stack(children: [...previous, ?current]),
          child: Semantics(
            key: ValueKey(_copyFor(_page)),
            liveRegion: true,
            child: _CopyText(_copyFor(_page)),
          ),
        ),
      ],
    );
  }

  Widget _hidden(Widget child) => Visibility(
    visible: false,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );
}

class _CopyText extends StatelessWidget {
  const _CopyText(this.copy);

  final _Copy copy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          copy.title,
          // Zaten büyük olan başlık, büyük yazı ayarında anlatıma yer bıraksın.
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.2),
          style: TextStyle(
            fontSize: 25,
            height: 1.15,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          copy.body,
          style: TextStyle(
            fontSize: 15.5,
            height: 1.4,
            fontWeight: FontWeight.w500,
            color: AppPalette.inkSoft,
          ),
        ),
      ],
    );
  }
}
