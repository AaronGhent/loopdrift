import 'package:material_ui/material_ui.dart';

import '../../luts/lut_service.dart';

Future<LutSelection?> showLutSheet(
  BuildContext context, {
  required List<LutOption> options,
  required bool hdr,
  LutOption? selected,
  double intensity = 0.6,
  Future<LutOption?> Function()? onImport,
}) {
  var selectedId = selected?.id;
  var value = intensity;
  final entries = List<LutOption>.of(options);

  return showModalBottomSheet<LutSelection>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          LutOption? selectedOption;
          for (final lut in entries) {
            if (lut.id == selectedId) selectedOption = lut;
          }
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'LUT',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (onImport != null)
                        TextButton.icon(
                          onPressed: () async {
                            final imported = await onImport();
                            if (!context.mounted || imported == null) return;
                            setSheetState(() {
                              final index = entries.indexWhere(
                                (entry) => entry.hash == imported.hash,
                              );
                              if (index >= 0) {
                                entries[index] = imported;
                              } else {
                                entries.add(imported);
                              }
                              selectedId = imported.id;
                            });
                          },
                          icon: const Icon(Icons.file_open),
                          label: const Text('Import .cube'),
                        ),
                    ],
                  ),
                  if (hdr)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('HDR bypasses LUTs by default.'),
                    ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _LutTile(
                            title: 'None',
                            selected: selectedId == null,
                            onTap: () {
                              setSheetState(() => selectedId = null);
                            },
                          ),
                          for (final lut in entries)
                            _LutTile(
                              title: lut.isImported
                                  ? '${lut.name} (imported)'
                                  : lut.name,
                              selected: selectedId == lut.id,
                              onTap: () {
                                setSheetState(() => selectedId = lut.id);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Intensity ${(value * 100).round()}%'),
                  Slider(
                    value: value,
                    min: 0,
                    max: 1,
                    divisions: 20,
                    label: '${(value * 100).round()}%',
                    onChanged: hdr
                        ? null
                        : (next) {
                            setSheetState(() => value = next);
                          },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          Navigator.of(
                            context,
                          ).pop(LutSelection(selectedOption, value));
                        },
                        child: const Text('Apply'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _LutTile extends StatelessWidget {
  const _LutTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(title),
      onTap: onTap,
    );
  }
}
