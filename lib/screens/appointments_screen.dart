import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/appointment.dart';

import 'package:provider/provider.dart';

import '../services/care_repository.dart';
import '../widgets/retry_state.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int _retryToken = 0;
  late CareRepository _service;
  late Stream<List<Appointment>> _appointmentStream;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _service = context.watch<CareRepository>();
    _appointmentStream = _service.watchAppointments();
  }

  void _retry() => setState(() {
        _retryToken++;
        _appointmentStream = _service.watchAppointments();
      });

  @override
  Widget build(BuildContext context) {
    final service = _service;
    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add appointment'),
      ),
      body: StreamBuilder<List<Appointment>>(
        key: ValueKey(_retryToken),
        stream: _appointmentStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return RetryState(
              message:
                  'Could not load appointments. Check your connection and Firebase setup.',
              onRetry: _retry,
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('No appointments yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final appointment = items[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.medical_services_outlined),
                  ),
                  title: Text(appointment.doctor),
                  subtitle: Text(
                    '${appointment.specialty}\n'
                    '${DateFormat.yMMMd().format(appointment.date)} • '
                    '${appointment.time}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Appointment actions',
                    onSelected: (action) async {
                      if (action == 'edit') {
                        await _showForm(context, appointment: appointment);
                        return;
                      }
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Delete appointment?'),
                          content: Text(
                            'Remove the visit with ${appointment.doctor}?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      try {
                        await service.deleteAppointment(appointment.id);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Could not delete appointment: $error',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showForm(
    BuildContext context, {
    Appointment? appointment,
  }) async {
    final doctor = TextEditingController(text: appointment?.doctor ?? '');
    final specialty = TextEditingController(text: appointment?.specialty ?? '');
    final time = TextEditingController(text: appointment?.time ?? '10:00 AM');
    final notes = TextEditingController(text: appointment?.notes ?? '');
    final today = DateUtils.dateOnly(DateTime.now());
    final initialDate = appointment?.date.isBefore(today) == true
        ? today
        : appointment?.date ?? DateTime.now().add(const Duration(days: 1));
    var date = initialDate;
    var saving = false;
    final key = GlobalKey<FormState>();
    final navigator = Navigator.of(context);
    late final ModalBottomSheetRoute<void> sheetRoute;
    sheetRoute = ModalBottomSheetRoute<void>(
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    appointment == null
                        ? 'New appointment'
                        : 'Edit appointment',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: doctor,
                    decoration: const InputDecoration(labelText: 'Doctor name'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Required'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: specialty,
                    decoration: const InputDecoration(labelText: 'Specialty'),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Appointment date'),
                    subtitle: Text(DateFormat.yMMMMd().format(date)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 365 * 3)),
                      );
                      if (picked != null) {
                        setSheetState(() => date = picked);
                      }
                    },
                  ),
                  TextFormField(
                    controller: time,
                    decoration: const InputDecoration(labelText: 'Time'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notes,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!key.currentState!.validate()) return;
                            setSheetState(() => saving = true);
                            try {
                              await _service.saveAppointment(
                                Appointment(
                                  id: appointment?.id ?? '',
                                  doctor: doctor.text.trim(),
                                  specialty: specialty.text.trim(),
                                  date: date,
                                  time: time.text.trim(),
                                  notes: notes.text.trim(),
                                ),
                              );
                              if (sheet.mounted && sheetRoute.isCurrent)
                                Navigator.pop(sheet);
                            } catch (error) {
                              if (sheet.mounted) {
                                ScaffoldMessenger.of(sheet).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not save appointment: $error',
                                    ),
                                  ),
                                );
                                setSheetState(() => saving = false);
                              }
                            }
                          },
                    child: SizedBox(
                      width: double.infinity,
                      child: Center(
                        child: Text(
                          saving
                              ? 'Saving…'
                              : appointment == null
                                  ? 'Save appointment'
                                  : 'Update appointment',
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
    // The pop result resolves before the sheet's reverse animation. Keep its
    // controllers alive until the route is fully removed from the overlay.
    await navigator.push(sheetRoute);
    await sheetRoute.completed;
    doctor.dispose();
    specialty.dispose();
    time.dispose();
    notes.dispose();
  }
}
