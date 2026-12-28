import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/models/medicine.dart';
import 'package:meditrack/models/appointment.dart';
import 'package:meditrack/services/demo_care_repository.dart';

void main() {
  test(
    'fictional repository supports create, update and delete medicines',
    () async {
      final repository = DemoCareRepository(today: DateTime(2026, 12, 28));
      addTearDown(repository.dispose);
      expect(await repository.watchMedicines().first, hasLength(2));
      final id = await repository.saveMedicine(
        const Medicine(
          name: 'Example',
          dose: 'Sample',
          frequency: 'Daily',
          time: '10:00',
        ),
      );
      var items = await repository.watchMedicines().first;
      expect(items, hasLength(3));
      expect(items.first.id, id);
      await repository.saveMedicine(
        Medicine(
          id: id,
          name: 'Updated',
          dose: 'Sample',
          frequency: 'Daily',
          time: '11:00',
        ),
      );
      items = await repository.watchMedicines().first;
      expect(items, hasLength(3));
      expect(items.first.name, 'Updated');
      await repository.deleteMedicine(id);
      expect(await repository.watchMedicines().first, hasLength(2));
    },
  );

  test('fictional appointments are sorted and can be removed', () async {
    final repository = DemoCareRepository(today: DateTime(2026, 12, 28));
    addTearDown(repository.dispose);
    final id = await repository.saveAppointment(
      Appointment(
        doctor: 'Example clinic',
        specialty: 'Sample',
        date: DateTime(2026, 12, 29),
        time: '10:00 AM',
      ),
    );
    expect((await repository.watchAppointments().first).first.id, id);
    await repository.deleteAppointment(id);
    expect(await repository.watchAppointments().first, hasLength(1));
  });

  test('same watch stream supports concurrent and later subscribers', () async {
    final repository = DemoCareRepository(today: DateTime(2026, 12, 28));
    addTearDown(repository.dispose);
    final medicines = repository.watchMedicines();
    final appointments = repository.watchAppointments();

    final a = medicines.take(2).toList();
    final b = medicines.take(2).toList();
    final c = appointments.take(2).toList();
    final d = appointments.take(2).toList();
    await repository.saveMedicine(const Medicine(
      name: 'Example',
      dose: 'Sample',
      frequency: 'Daily',
      time: '10:00',
    ));
    await repository.saveAppointment(Appointment(
      doctor: 'Example clinic',
      specialty: 'Sample',
      date: DateTime(2026, 12, 29),
      time: '10:00 AM',
    ));
    for (final events in await Future.wait([a, b])) {
      expect(events.map((items) => items.length), [2, 3]);
    }
    for (final events in await Future.wait([c, d])) {
      expect(events.map((items) => items.length), [1, 2]);
    }
    expect(await medicines.first, hasLength(3));
    expect(await appointments.first, hasLength(2));
    expect(await medicines.first, hasLength(3));
    expect(await appointments.first, hasLength(2));
  });
  test('reset replaces fictional edits and updates existing stream listeners',
      () async {
    final repository = DemoCareRepository(today: DateTime(2026, 12, 28));
    addTearDown(repository.dispose);
    final medicines = repository.watchMedicines();
    final appointments = repository.watchAppointments();
    await repository.deleteMedicine('sample-1');
    await repository.deleteAppointment('demo-appointment');
    final medicineEvents = medicines.take(2).toList();
    final appointmentEvents = appointments.take(2).toList();
    repository.resetFictionalSession(today: DateTime(2026, 12, 29));
    expect((await medicineEvents).map((items) => items.length), [1, 2]);
    final appt = await appointmentEvents;
    expect(appt.map((items) => items.length), [0, 1]);
    expect(appt.last.single.date, DateTime(2026, 12, 31));
    expect((await medicines.first).map((m) => m.name),
        ['Demo medicine A', 'Demo medicine B']);
  });
}
