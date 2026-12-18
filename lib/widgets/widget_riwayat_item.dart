import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WidgetRiwayatItem extends StatelessWidget {
  final String judulBaris1;
  final String? judulBaris2;
  final String subJudul;
  final IconData ikon;
  final Color warnaIkon;
  final String waktu;
  final String tanggal;
  final List<Widget> detailChildren;
  final VoidCallback? onHapus;
  final String itemKey;
  final VoidCallback? onLihatLampiran;

  const WidgetRiwayatItem({
    super.key,
    required this.judulBaris1,
    this.judulBaris2,
    required this.subJudul,
    required this.ikon,
    required this.warnaIkon,
    required this.waktu,
    required this.tanggal,
    required this.detailChildren,
    this.onHapus,
    required this.itemKey,
    this.onLihatLampiran,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.cardDecoration(radius: 16),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(itemKey),
          maintainState: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: warnaIkon.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, color: warnaIkon, size: 22),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Tooltip(
                message: judulBaris1,
                child: Text(
                  judulBaris1,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 2),
              Tooltip(
                message: subJudul,
                child: Text(
                  subJudul,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 12.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (judulBaris2 != null && judulBaris2!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Tooltip(
                    message: judulBaris2!,
                    child: Text(
                      judulBaris2!,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppTheme.primaryBlue,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
          trailing: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.softBlueBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  waktu,
                  style: textTheme.labelMedium?.copyWith(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tanggal,
                style: textTheme.labelSmall?.copyWith(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          children: [
            Container(
              color: AppTheme.scaffoldBg,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                children: [
                  ...detailChildren,
                  if (onHapus != null || onLihatLampiran != null) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (onLihatLampiran != null)
                          TextButton.icon(
                            icon: const Icon(Icons.image_rounded, size: 18),
                            label: const Text('Lampiran'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryBlue,
                            ),
                            onPressed: onLihatLampiran,
                          ),
                        if (onHapus != null) ...[
                          const SizedBox(width: 4),
                          TextButton.icon(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Hapus'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.danger,
                            ),
                            onPressed: onHapus,
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Fungsi pembantu untuk membuat baris detail dalam riwayat
Widget buildDetailRow({
  required IconData icon,
  required String title,
  required String value,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.textSecondary, size: 18),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Tooltip(
            message: value,
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
            ),
          ),
        ),
      ],
    ),
  );
}
