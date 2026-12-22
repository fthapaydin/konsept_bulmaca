import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/game_module.dart';
import '../state/app_state.dart';
import '../widgets/info_rows_card.dart';

/// İlk kurulumda bir kez gösterilen tanıtım turu (URUN_SPEC T-1).
///
/// Bir kez gösterme kararı burada değil [AppState.shouldShowIntro] içindedir.
/// Sayfa eklemek için [_pages] listesine yeni bir [_IntroPage] yeterlidir.
class IntroTourScreen extends StatefulWidget {
  const IntroTourScreen({super.key, required this.onDone});

  /// Tur bitince veya geçilince bir kez çağrılır.
  final VoidCallback onDone;

  @override
  State<IntroTourScreen> createState() => _IntroTourScreenState();
}

class _IntroPage {
  const _IntroPage({
    required this.title,
    required this.body,
    this.rows = const [],
    this.showSampleGrid = false,
  });

  final String title;
  final String body;
  final List<InfoRow> rows;
  final bool showSampleGrid;
}

final List<_IntroPage> _pages = [
  const _IntroPage(
    title: 'Kareli’ye hoş geldin',
    body: 'Bir kareye dokun, sorusu üstte görünsün, cevabı alttaki klavyeyle '
        'yaz. Kelimelerin kesiştiği kareye bir daha dokunursan yatay ile '
        'dikey arasında geçersin.',
    showSampleGrid: true,
  ),
  _IntroPage(
    title: 'Takılırsan ipucu al',
    body: 'İpuçları altınla alınır, aynı bulmacada kullandıkça pahalanır. '
        'Altını kelime çözdükçe kazanırsın. Hiç ipucu kullanmazsan üç yıldız '
        'alabilirsin.',
    rows: [
      const InfoRow(
        'Harf',
        'Seçtiğin karenin harfini açar.',
        label: '${AppState.letterHintCost} Altın',
      ),
      const InfoRow(
        'Kelime',
        'Seçtiğin sorunun cevabını açar.',
        label: '${AppState.wordHintCost} Altın',
      ),
      const InfoRow(
        'Kontrol',
        'Yanlış harflerini gösterir.',
        label: '${AppState.checkMistakesCost} Altın',
      ),
    ],
  ),
  _IntroPage(
    title: 'Neler oynayabilirsin?',
    body: 'Hepsi ana ekranda, istediğinden başla.',
    rows: [
      for (final module in GameModule.all)
        if (!module.comingSoon) InfoRow(module.title, module.subtitle),
      const InfoRow('Mini Sprint', '90 saniyede çözebildiğin kadar tahta'),
      const InfoRow('Dev Bulmacalar', '12×12’den 20×20’ye büyük tahtalar'),
    ],
  ),
  const _IntroPage(
    title: 'Her gün yeni bir bulmaca',
    body: 'Bunları açmak için internet bağlantısı gerekir.',
    rows: [
      InfoRow(
        'Günün Bulmacası',
        'Her gün çöz, günlük serini büyüt. Kaçırdığın günler Arşiv’de bekler.',
      ),
      InfoRow(
        'Pazar Eki',
        'Her pazar 10×10 büyük bulmaca, dört kat bitirme ödülü.',
      ),
    ],
  ),
  const _IntroPage(
    title: 'Kendine göre ayarla',
    body: 'Hepsi sağ üstteki Profil ve Ayarlar’da. İstediğin zaman '
        'değiştirebilirsin.',
    rows: [
      InfoRow('Görünüm', 'Koyu tema ve daha büyük yazı'),
      InfoRow('Günlük hatırlatma', 'Seçtiğin saatte bildirim'),
      InfoRow(
        'Google ile yedekleme',
        'İstersen bağlan, telefon değişince ilerlemen kaybolmasın.',
      ),
    ],
  ),
];

class _IntroTourScreenState extends State<IntroTourScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _finished = false;

  bool get _isLast => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  void _goTo(int page) => _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );

  void _next() => _isLast ? _finish() : _goTo(_page + 1);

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
          _page > 0 ? _goTo(_page - 1) : _finish();
        },
        child: Scaffold(
          backgroundColor: AppPalette.paper,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_page + 1} / ${_pages.length}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.inkMuted,
                              ),
                            ),
                          ),
                          // Son sayfada yer tutar ki başlık zıplamasın.
                          Visibility.maintain(
                            visible: !_isLast,
                            child: TextButton(
                              onPressed: _isLast ? null : _finish,
                              child: const Text('Geç'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pages.length,
                        onPageChanged: (page) => setState(() => _page = page),
                        itemBuilder: (_, i) => _IntroPageView(page: _pages[i]),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _next,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                          child: Text(
                            _isLast ? 'Oynamaya başla' : 'Devam et',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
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
      ),
    );
  }
}

class _IntroPageView extends StatelessWidget {
  const _IntroPageView({required this.page});

  final _IntroPage page;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            page.title,
            style: TextStyle(
              fontSize: 26,
              height: 1.15,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            page.body,
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              fontWeight: FontWeight.w500,
              color: AppPalette.inkSoft,
            ),
          ),
          const SizedBox(height: 22),
          if (page.showSampleGrid) const _SampleGrid(),
          if (page.rows.isNotEmpty) InfoRowsCard(rows: page.rows),
        ],
      ),
    );
  }
}

/// Oyun ekranının küçük bir örneği: seçili soru ve ızgaradaki karşılığı.
class _SampleGrid extends StatelessWidget {
  const _SampleGrid();

  // KARE (yatay) ile KAPI (dikey) A harfinde kesişir; boşluk siyah karedir.
  static const _rows = [' K  ', 'KAR ', ' P  ', ' I  '];
  static const _activeRow = 1;
  static const _selectedCol = 3;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Örnek bulmaca: yatayda KARE, dikeyde KAPI kelimesi',
      child: ExcludeSemantics(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppPalette.brassSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppPalette.brassBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '2 YATAY',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppPalette.brass,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Dört kenarı da eşit olan şekil',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppPalette.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            MediaQuery.withNoTextScaling(
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFF14110F),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var r = 0; r < _rows.length; r++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < _rows[r].length; c++)
                            _cell(r, c),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int r, int c) {
    final letter = _rows[r][c].trim();
    final inActiveWord = r == _activeRow;
    final selected = inActiveWord && c == _selectedCol;
    final number = switch ((r, c)) { (0, 1) => '1', (1, 0) => '2', _ => null };

    final Color fill;
    if (selected) {
      fill = AppPalette.gridAccent;
    } else if (inActiveWord) {
      fill = Color.alphaBlend(
        AppPalette.gridAccent.withValues(alpha: 0.17),
        Colors.white,
      );
    } else {
      fill = letter.isEmpty ? const Color(0xFF282320) : Colors.white;
    }

    return Container(
      width: 50,
      height: 50,
      margin: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Stack(
        children: [
          if (number != null)
            Positioned(
              top: 3,
              left: 5,
              child: Text(
                number,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.gridInk,
                ),
              ),
            ),
          Center(
            child: Text(
              letter,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                color: AppPalette.gridInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
