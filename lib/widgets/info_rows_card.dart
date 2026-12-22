import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Kısa başlık + açıklama satırlarını ince çizgilerle ayıran sade kart.
/// Tanıtım turu ve Yenilikler ekranı ortak kullanır.
class InfoRowsCard extends StatelessWidget {
  const InfoRowsCard({super.key, required this.rows});

  final List<InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, color: AppPalette.hairline),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          row.body,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppPalette.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (row.label != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      row.label!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.brass,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class InfoRow {
  const InfoRow(this.title, this.body, {this.label});

  final String title;
  final String body;

  /// Sağda duran kısa vurgu (ör. `10 Altın`).
  final String? label;
}
