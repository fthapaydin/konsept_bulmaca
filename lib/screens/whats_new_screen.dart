import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/releases/release_notes.dart';
import '../core/theme/app_theme.dart';
import '../widgets/info_rows_card.dart';

/// Güncellemeden sonra bir kez gösterilen ekran (URUN_SPEC T-2).
/// İçerik `core/releases/release_notes.dart` dosyasından gelir.
class WhatsNewScreen extends StatefulWidget {
  const WhatsNewScreen({
    super.key,
    required this.notes,
    required this.onDone,
  });

  /// Oyuncunun görmediği sürümler, en yenisi başta. Boş olmamalı.
  final List<ReleaseNote> notes;
  final VoidCallback onDone;

  @override
  State<WhatsNewScreen> createState() => _WhatsNewScreenState();
}

class _WhatsNewScreenState extends State<WhatsNewScreen> {
  bool _closed = false;

  void _close() {
    if (_closed) return;
    _closed = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.notes;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppPalette.isDarkMode
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Scaffold(
          backgroundColor: AppPalette.paper,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                        children: [
                          Text(
                            'Kareli güncellendi',
                            style: TextStyle(
                              fontSize: 26,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              color: AppPalette.ink,
                            ),
                          ),
                          for (final note in notes) ...[
                            const SizedBox(height: 18),
                            Text(
                              'Sürüm ${note.version}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.brass,
                              ),
                            ),
                            const SizedBox(height: 8),
                            InfoRowsCard(
                              rows: [
                                for (final item in note.items)
                                  InfoRow(item.title, item.body),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _close,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                          child: const Text(
                            'Oynamaya devam et',
                            style: TextStyle(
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
