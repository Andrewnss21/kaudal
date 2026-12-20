import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/services/backup_exporter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../providers/finance_provider.dart';

class BackupExportScreen extends StatefulWidget {
  const BackupExportScreen({super.key});

  @override
  State<BackupExportScreen> createState() => _BackupExportScreenState();
}

class _BackupExportScreenState extends State<BackupExportScreen> {
  ExportResult? _lastExport;
  List<FileSystemEntity> _existingFiles = const [];
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    try {
      final files = await BackupExporter.listLocalBackups();
      if (mounted) setState(() => _existingFiles = files);
    } catch (_) {
      // Ignora si no existe aún el directorio
    }
  }

  Future<void> _runExport(bool isCsv) async {
    setState(() => _isBusy = true);
    try {
      final provider = context.read<FinanceProvider>();
      final result = isCsv
          ? await provider.exportCsvLocally()
          : await provider.exportJsonLocally();
      if (mounted) {
        setState(() => _lastExport = result);
        await _loadBackups();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Respaldo ${result.format} guardado: ${result.fileName}'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: KaudalColors.rose,
            content: Text('No se pudo exportar: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Respaldo y Exportación')),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: context.isDarkMode
                  ? KaudalColors.darkSurface
                  : KaudalColors.navy,
              borderRadius: BorderRadius.circular(22),
              border: context.isDarkMode
                  ? Border.all(color: KaudalColors.darkBorder)
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tus datos son 100% tuyos',
                  style: TextStyle(
                    color: KaudalColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Exporta tus ${provider.transactions.length} movimientos, ${provider.debts.length} deudas/cobros, ${provider.installments.length} cuotas y ${provider.pockets.length} bolsillos directamente desde SQLite sin conexión.',
                  style: TextStyle(
                    color: KaudalColors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _ExportOptionCard(
            icon: Icons.table_chart_outlined,
            color: KaudalColors.emerald,
            title: 'Exportar CSV (Excel / Sheets)',
            subtitle:
                'Movimientos, tasas históricas, deudas y cuotas en formato tabular estándar.',
            buttonLabel: 'Generar CSV local',
            busy: _isBusy,
            onPressed: () => _runExport(true),
          ),
          const SizedBox(height: 12),

          _ExportOptionCard(
            icon: Icons.data_object_rounded,
            color: KaudalColors.electricBlue,
            title: 'Respaldo completo JSON',
            subtitle:
                'Estructura íntegra de tu base de datos local (tasas, movimientos, deudas, abonos y bolsillos).',
            buttonLabel: 'Generar JSON local',
            busy: _isBusy,
            onPressed: () => _runExport(false),
          ),

          if (_lastExport != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.kdCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: KaudalColors.electricBlue),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: KaudalColors.emerald,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _lastExport!.fileName,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: context.kdTextPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copiar contenido',
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: _lastExport!.content),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Contenido copiado al portapapeles.'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 19),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ruta: ${_lastExport!.filePath}',
                    style: TextStyle(
                      fontSize: 11,
                      color: context.kdTextMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.kdSurfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _lastExport!.content.length > 420
                          ? '${_lastExport!.content.substring(0, 420)}...'
                          : _lastExport!.content,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: context.kdTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_existingFiles.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Respaldos guardados (${_existingFiles.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._existingFiles.take(8).map(
              (entity) => ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: const Icon(
                  Icons.description_outlined,
                  color: KaudalColors.electricBlue,
                ),
                title: Text(
                  p.basename(entity.path),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  entity.path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExportOptionCard extends StatelessWidget {
  const _ExportOptionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.busy,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.kdCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.kdBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.kdTextPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: busy ? null : onPressed,
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}
