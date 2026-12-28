import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/appointment.dart';
import '../models/appointment_schedule.dart';

import 'package:provider/provider.dart';

import '../services/care_repository.dart';
import '../widgets/retry_state.dart';
import '../widgets/demo_notice.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, this.demoMode = false});
  final bool demoMode;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int _retryToken = 0;
  CareRepository? _repository;
  final _search = TextEditingController();
  AppointmentFilter _filter = AppointmentFilter.all;
  late CareRepository _service;
  late Stream<List<Appointment>> _appointmentStream;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = context.watch<CareRepository>();
    if (identical(repository, _repository)) return;
    _repository = repository;
    _service = repository;
    _appointmentStream = _service.watchAppointments();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
          final all = snapshot.data ?? [];
          final today = DateUtils.dateOnly(DateTime.now());
          final items = filterAppointments(all,
              today: today, filter: _filter, query: _search.text);
          return Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (widget.demoMode) ...[
                                const DemoNotice(),
                                const SizedBox(height: 12)
                              ],
                              TextField(
                                  controller: _search,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: 'Search appointments',
                                    prefixIcon: const Icon(Icons.search),
                                    suffixIcon: IconButton(
                                        tooltip: 'Clear appointment search',
                                        onPressed: () =>
                                            setState(_search.clear),
                                        icon: const Icon(Icons.close)),
                                  )),
                              const SizedBox(height: 8),
                              Wrap(spacing: 8, runSpacing: 4, children: [
                                for (final filter in AppointmentFilter.values)
                                  ChoiceChip(
                                    label: Text(switch (filter) {
                                      AppointmentFilter.upcoming => 'Upcoming',
                                      AppointmentFilter.past => 'Past',
                                      AppointmentFilter.all => 'All visits'
                                    }),
                                    selected: _filter == filter,
                                    onSelected: (_) =>
                                        setState(() => _filter = filter),
                                  ),
                              ]),
                              Semantics(
                                  liveRegion: true,
                                  child: Text(
                                      '${items.length} of ${all.length} visits')),
                            ]),
                      ),
                      Expanded(
                          child: items.isEmpty
                              ? Center(
                                  child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Text(
                                          all.isEmpty
                                              ? 'No appointments yet.'
                                              : 'No matching appointments.',
                                          textAlign: TextAlign.center)))
                              : ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 12, 16, 90),
                                  itemCount: items.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final appointment = items[index];
                                    return Card(
                                      child: ListTile(
                                        leading: const CircleAvatar(
                                          child: Icon(
                                              Icons.medical_services_outlined),
                                        ),
                                        title: Text(appointment.doctor),
                                        subtitle: Text(
                                          '${appointment.specialty}\n'
                                          '${DateFormat.yMMMd().format(appointment.date)} • '
                                          '${appointment.time} · ${calendarDate(appointment.date).isBefore(today) ? 'Past' : 'Upcoming'}',
                                        ),
                                        isThreeLine: true,
                                        trailing: PopupMenuButton<String>(
                                          tooltip: 'Appointment actions',
                                          onSelected: (action) async {
                                            if (action == 'edit') {
                                              await _showForm(context,
                                                  appointment: appointment);
                                              return;
                                            }
                                            final confirmed =
                                                await showDialog<bool>(
                                              context: context,
                                              builder: (dialogContext) =>
                                                  AlertDialog(
                                                title: const Text(
                                                    'Delete appointment?'),
                                                content: Text(
                                                  'Remove the visit with ${appointment.doctor}?',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            dialogContext,
                                                            false),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  FilledButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            dialogContext,
                                                            true),
                                                    child: const Text('Delete'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (confirmed != true ||
                                                !context.mounted) {
                                              return;
                                            }
                                            try {
                                              await service.deleteAppointment(
                                                  appointment.id);
                                            } catch (_) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Could not delete appointment. Try again.',
                                                    ),
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                                value: 'edit',
                                                child: Text('Edit')),
                                            PopupMenuItem(
                                                value: 'delete',
                                                child: Text('Delete')),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ))
                    ],
                  )));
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
    final initialMinutes =
        appointmentTimeMinutes(appointment?.time ?? '10:00 AM');
    TimeOfDay? time = initialMinutes == null
        ? null
        : TimeOfDay(hour: initialMinutes ~/ 60, minute: initialMinutes % 60);
    final notes = TextEditingController(text: appointment?.notes ?? '');
    final today = DateUtils.dateOnly(DateTime.now());
    var date = appointment == null
        ? DateTime(today.year, today.month, today.day + 1)
        : calendarDate(appointment.date);
    final firstDate = date.isBefore(today) ? date : today;
    final futureLimit = DateTime(today.year + 3, today.month, today.day);
    final lastDate = date.isAfter(futureLimit) ? date : futureLimit;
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
                  if (widget.demoMode) ...[
                    const DemoNotice(),
                    const SizedBox(height: 12)
                  ],
                  TextFormField(
                    controller: doctor,
                    maxLength: 100,
                    decoration: InputDecoration(
                        labelText: widget.demoMode
                            ? 'Fictional clinic or provider name'
                            : 'Doctor name'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Required'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: specialty,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Specialty'),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Appointment date'),
                    subtitle: Text(DateFormat.yMMMMd().format(date)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: saving
                        ? null
                        : () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: firstDate,
                              lastDate: lastDate,
                            );
                            if (picked != null && context.mounted && !saving) {
                              setSheetState(() => date = picked);
                            }
                          },
                  ),
                  ListTile(
                    title: const Text('Appointment time'),
                    subtitle:
                        Text(time?.format(context) ?? 'Choose a valid time'),
                    trailing: const Icon(Icons.access_time),
                    onTap: saving
                        ? null
                        : () async {
                            final picked = await showTimePicker(
                                context: context,
                                initialTime: time ??
                                    const TimeOfDay(hour: 10, minute: 0));
                            if (picked != null && context.mounted && !saving) {
                              setSheetState(() => time = picked);
                            }
                          },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notes,
                    maxLength: 300,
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
                            final selectedTime = time;
                            if (selectedTime == null) {
                              ScaffoldMessenger.of(sheet).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Please choose an appointment time.')));
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              await _service.saveAppointment(
                                Appointment(
                                  id: appointment?.id ?? '',
                                  doctor: doctor.text.trim(),
                                  specialty: specialty.text.trim(),
                                  date: date,
                                  time:
                                      '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                                  notes: notes.text.trim(),
                                ),
                              );
                              if (sheet.mounted && sheetRoute.isCurrent) {
                                Navigator.pop(sheet);
                              }
                            } catch (_) {
                              if (sheet.mounted) {
                                ScaffoldMessenger.of(sheet).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not save appointment. Try again.',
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
    notes.dispose();
  }
}
