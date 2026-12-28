import 'dart:async';

import '../models/appointment.dart';
import '../models/medicine.dart';
import 'care_repository.dart';

/// Session-only fictional data. No Firebase access, medical recommendation,
/// personal information, network activity or notification scheduling.
class DemoCareRepository implements CareRepository {
  DemoCareRepository({DateTime? today}) {
    _seed(today ?? DateTime.now());
  }

  void _seed(DateTime date) {
    _medicines.clear();
    _appointments.clear();
    _medicines.addAll(const [
      Medicine(
        id: 'sample-1',
        name: 'Demo medicine A',
        dose: 'Sample dose',
        frequency: 'Daily',
        time: '09:00',
      ),
      Medicine(
        id: 'sample-2',
        name: 'Demo medicine B',
        dose: 'Sample dose',
        frequency: 'Weekly',
        time: '18:00',
      ),
    ]);
    _appointments.add(
      Appointment(
        id: 'demo-appointment',
        doctor: 'Demo clinic',
        specialty: 'Routine check-in',
        date: DateTime(date.year, date.month, date.day + 2),
        time: '10:00 AM',
        notes: 'Fictional appointment',
      ),
    );
  }

  /// Reset only in-memory fictional examples. No external effects.
  void resetFictionalSession({DateTime? today}) {
    _seed(today ?? DateTime.now());
    _medicineChanges.add(List<Medicine>.unmodifiable(_medicines));
    _appointmentChanges.add(_sortedAppointments);
  }

  final _medicines = <Medicine>[];
  final _appointments = <Appointment>[];
  final _medicineChanges = StreamController<List<Medicine>>.broadcast(
    sync: true,
  );
  final _appointmentChanges = StreamController<List<Appointment>>.broadcast(
    sync: true,
  );
  int _nextId = 0;

  // Each listener receives its own current snapshot and live subscription.
  // A dashboard tile may unmount when scrolled off-screen or when resized.
  // Stream.multi can be listened to repeatedly and concurrently.
  Stream<List<T>> _watch<T>(
    List<T> Function() snapshot,
    Stream<List<T>> changes,
  ) =>
      Stream<List<T>>.multi((controller) {
        final subscription = changes.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
        controller.onCancel = subscription.cancel;
        controller.add(snapshot());
      });

  @override
  Stream<List<Medicine>> watchMedicines() => _watch(
      () => List<Medicine>.unmodifiable(_medicines), _medicineChanges.stream);

  @override
  Stream<List<Appointment>> watchAppointments() =>
      _watch(() => _sortedAppointments, _appointmentChanges.stream);

  List<Appointment> get _sortedAppointments => List<Appointment>.unmodifiable(
        [..._appointments]..sort((a, b) => a.date.compareTo(b.date)),
      );

  @override
  Future<String> saveMedicine(Medicine medicine) async {
    final id = medicine.id.isEmpty ? 'demo-${++_nextId}' : medicine.id;
    _medicines.removeWhere((entry) => entry.id == id);
    _medicines.insert(
      0,
      Medicine(
        id: id,
        name: medicine.name,
        dose: medicine.dose,
        frequency: medicine.frequency,
        time: medicine.time,
        notes: medicine.notes,
        active: medicine.active,
      ),
    );
    _medicineChanges.add(List<Medicine>.unmodifiable(_medicines));
    return id;
  }

  @override
  Future<void> deleteMedicine(String id) async {
    _medicines.removeWhere((item) => item.id == id);
    _medicineChanges.add(List<Medicine>.unmodifiable(_medicines));
  }

  @override
  Future<String> saveAppointment(Appointment appointment) async {
    final id = appointment.id.isEmpty ? 'demo-${++_nextId}' : appointment.id;
    _appointments.removeWhere((item) => item.id == id);
    _appointments.add(
      Appointment(
        id: id,
        doctor: appointment.doctor,
        specialty: appointment.specialty,
        date: appointment.date,
        time: appointment.time,
        notes: appointment.notes,
      ),
    );
    _appointmentChanges.add(_sortedAppointments);
    return id;
  }

  @override
  Future<void> deleteAppointment(String id) async {
    _appointments.removeWhere((item) => item.id == id);
    _appointmentChanges.add(_sortedAppointments);
  }

  @override
  void dispose() {
    _medicineChanges.close();
    _appointmentChanges.close();
  }
}
