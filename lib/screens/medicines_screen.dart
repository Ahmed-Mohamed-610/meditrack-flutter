import 'package:flutter/material.dart';

import '../models/medicine.dart';

import 'package:provider/provider.dart';

import '../services/care_repository.dart';
import '../services/notification_service.dart';
import '../widgets/retry_state.dart';
import '../widgets/demo_notice.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key, this.demoMode = false});
  final bool demoMode;

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  int _retryToken = 0;
  final _filter = TextEditingController();
  late Stream<List<Medicine>> _medicineStream;
  late CareRepository _service;
  CareRepository? _repository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = context.watch<CareRepository>();
    if (identical(_repository, repository)) return;
    _repository = repository;
    _service = repository;
    _medicineStream = _service.watchMedicines();
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _retry() => setState(() {
        _retryToken++;
        _medicineStream = _service.watchMedicines();
      });

  @override
  Widget build(BuildContext context) {
    final service = _service;
    return Scaffold(
      appBar: AppBar(title: const Text('My medicines')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add medicine'),
      ),
      body: StreamBuilder<List<Medicine>>(
        key: ValueKey(_retryToken),
        stream: _medicineStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return RetryState(
              message:
                  'Could not load medicines. Check your connection and Firebase setup.',
              onRetry: _retry,
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allItems = snapshot.data ?? [];

          final query = _filter.text.trim().toLowerCase();
          final items = allItems
              .where(
                (medicine) => [
                  medicine.name,
                  medicine.dose,
                  medicine.frequency,
                ].any((value) => value.toLowerCase().contains(query)),
              )
              .toList();
          return Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    children: [
                      if (widget.demoMode)
                        const Padding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: DemoNotice()),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: TextField(
                          controller: _filter,
                          decoration: InputDecoration(
                            labelText: 'Search your saved medicines',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              tooltip: 'Clear',
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(_filter.clear),
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${items.length} of ${allItems.length} saved items',
                              ),
                            ),
                            const Text(
                              'Personal list',
                              style: TextStyle(color: Color(0xFF176B63)),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: allItems.isEmpty
                            ? const _EmptyState()
                            : items.isEmpty
                                ? const Center(
                                    child: Text('No matching saved medicines.'))
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 12, 16, 90),
                                    itemCount: items.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      final medicine = items[index];
                                      return Card(
                                        child: ListTile(
                                          leading: const CircleAvatar(
                                            backgroundColor: Color(0xFFE3F0ED),
                                            child: Icon(
                                              Icons.medication_outlined,
                                              color: Color(0xFF176B63),
                                            ),
                                          ),
                                          title: Text(
                                            medicine.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          subtitle: Text(
                                            '${medicine.dose} • ${medicine.frequency} • ${medicine.time}'
                                            '${medicine.active ? "" : "\nInactive"}',
                                          ),
                                          trailing: PopupMenuButton<String>(
                                            onSelected: (v) async {
                                              if (v == 'delete') {
                                                final confirmed =
                                                    await showDialog<bool>(
                                                  context: context,
                                                  builder: (dialogContext) =>
                                                      AlertDialog(
                                                    title: const Text(
                                                        'Delete medicine?'),
                                                    content: Text(
                                                      widget.demoMode
                                                          ? 'Remove ${medicine.name} from this fictional session?'
                                                          : 'Remove ${medicine.name} from your saved medicines and cancel its reminder?',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          dialogContext,
                                                          false,
                                                        ),
                                                        child: const Text(
                                                            'Cancel'),
                                                      ),
                                                      FilledButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          dialogContext,
                                                          true,
                                                        ),
                                                        child: const Text(
                                                            'Delete'),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirmed != true ||
                                                    !context.mounted) {
                                                  return;
                                                }
                                                try {
                                                  await service.deleteMedicine(
                                                      medicine.id);
                                                } catch (error) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Could not delete medicine: $error',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                  return;
                                                }
                                                try {
                                                  if (!widget.demoMode) {
                                                    await NotificationService
                                                        .instance
                                                        .cancel(medicine.id);
                                                  }
                                                } catch (error) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Medicine deleted, but its reminder could not be cancelled: $error',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                }
                                              } else {
                                                _showForm(context,
                                                    medicine: medicine);
                                              }
                                            },
                                            itemBuilder: (_) => const [
                                              PopupMenuItem(
                                                value: 'edit',
                                                child: Text('Edit'),
                                              ),
                                              PopupMenuItem(
                                                value: 'delete',
                                                child: Text('Delete'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  )));
        },
      ),
    );
  }

  Future<void> _showForm(BuildContext context, {Medicine? medicine}) async {
    final name = TextEditingController(text: medicine?.name ?? '');
    final dose = TextEditingController(text: medicine?.dose ?? '');
    final notes = TextEditingController(text: medicine?.notes ?? '');
    const frequencies = ['Daily', 'Twice daily', 'Weekly', 'As needed'];
    String frequency = frequencies.contains(medicine?.frequency)
        ? medicine!.frequency
        : 'Daily';
    bool saving = false;
    TimeOfDay time = _parseTime(medicine?.time);
    final formKey = GlobalKey<FormState>();

    final navigator = Navigator.of(context);
    late final ModalBottomSheetRoute<void> sheetRoute;
    sheetRoute = ModalBottomSheetRoute<void>(
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    medicine == null ? 'Add medicine' : 'Edit medicine',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  if (widget.demoMode) ...[
                    const DemoNotice(),
                    const SizedBox(height: 12)
                  ],
                  TextFormField(
                    controller: name,
                    maxLength: 100,
                    decoration: InputDecoration(
                        labelText: widget.demoMode
                            ? 'Fictional item name'
                            : 'Medicine name'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: dose,
                    decoration: InputDecoration(
                        labelText: widget.demoMode
                            ? 'Fictional label (sample only)'
                            : 'Saved dose label'),
                    maxLength: 100,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: frequency,
                    decoration: const InputDecoration(labelText: 'Frequency'),
                    items: frequencies
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) =>
                        setSheetState(() => frequency = v ?? 'Daily'),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(widget.demoMode
                        ? 'Example schedule time (no reminder)'
                        : 'Reminder time'),
                    subtitle: Text(time.format(context)),
                    trailing: const Icon(Icons.access_time),
                    onTap: saving
                        ? null
                        : () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: time,
                            );
                            if (picked != null && context.mounted && !saving) {
                              setSheetState(() => time = picked);
                            }
                          },
                  ),
                  TextFormField(
                    controller: notes,
                    maxLength: 300,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setSheetState(() => saving = true);
                            final item = Medicine(
                              id: medicine?.id ?? '',
                              name: name.text.trim(),
                              dose: dose.text.trim(),
                              frequency: frequency,
                              time:
                                  '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                              notes: notes.text.trim(),
                              active: medicine?.active ?? true,
                            );
                            late final String documentId;
                            try {
                              documentId = await _service.saveMedicine(item);
                            } catch (error) {
                              if (sheetContext.mounted) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not save medicine: $error',
                                    ),
                                  ),
                                );
                                setSheetState(() => saving = false);
                              }
                              return;
                            }
                            try {
                              if (widget.demoMode) {
                                if (sheetContext.mounted &&
                                    sheetRoute.isCurrent) {
                                  Navigator.pop(sheetContext);
                                }
                                return;
                              }
                              if (item.frequency == 'Daily') {
                                await NotificationService.instance
                                    .scheduleDaily(
                                  documentId: documentId,
                                  title: 'MediTrack reminder',
                                  body:
                                      'Check your saved medicine schedule in MediTrack.',
                                  hour: time.hour,
                                  minute: time.minute,
                                );
                              } else {
                                // Do not leave a stale daily reminder for a medicine
                                // whose frequency is not daily.
                                await NotificationService.instance.cancel(
                                  documentId,
                                );
                              }
                            } catch (error) {
                              if (sheetContext.mounted &&
                                  sheetRoute.isCurrent) {
                                Navigator.pop(sheetContext);
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Medicine saved, but its reminder could not be updated: $error',
                                    ),
                                  ),
                                );
                              }
                              return;
                            }
                            if (sheetContext.mounted && sheetRoute.isCurrent) {
                              Navigator.pop(sheetContext);
                            }
                            if (item.frequency != 'Daily' && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Automatic reminders are currently available for Daily medicines only.',
                                  ),
                                ),
                              );
                            }
                          },
                    child: SizedBox(
                      width: double.infinity,
                      child: Center(
                        child: Text(saving ? 'Saving…' : 'Save medicine'),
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
    // The pop result resolves before the sheet's reverse animation. Keep its
    // controllers alive until the route is fully removed from the overlay.
    await navigator.push(sheetRoute);
    await sheetRoute.completed;
    name.dispose();
    dose.dispose();
    notes.dispose();
  }

  static TimeOfDay _parseTime(String? value) {
    if (value == null || !value.contains(':')) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
    final parts = value.split(':');
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
    return TimeOfDay(hour: hour, minute: minute);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.medication_outlined,
                  size: 56, color: Color(0xFF167D9A)),
              SizedBox(height: 12),
              Text(
                'No medicines yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text('Tap Add medicine to create your first saved entry.'),
            ],
          ),
        ),
      );
}
