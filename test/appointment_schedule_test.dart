import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/models/appointment.dart';
import 'package:meditrack/models/appointment_schedule.dart';

Appointment visit(String id, DateTime date, String time,
        [String doctor = 'Example clinic']) =>
    Appointment(
        id: id, doctor: doctor, specialty: 'Sample', date: date, time: time);

void main() {
  test('recognizes 12h and 24h time, rejects invalid values', () {
    expect(appointmentTimeMinutes('12:00 AM'), 0);
    expect(appointmentTimeMinutes('12:00 PM'), 720);
    expect(appointmentTimeMinutes('10:30 pm'), 1350);
    expect(appointmentTimeMinutes('09:01'), 541);
    expect(appointmentTimeMinutes('23:59'), 1439);
    for (final invalid in ['99:00', '13:00 PM', '10:60', 'noon', '25:01', '']) {
      expect(appointmentTimeMinutes(invalid), isNull);
    }
  });
  test('same day sorting uses parsed time and unknown time comes last', () {
    final day = DateTime(2026, 12, 28);
    final items = [
      visit('c', day, '5:00 PM'),
      visit('d', day, 'unknown'),
      visit('a', day, '09:00'),
      visit('b', day, '12:30 PM')
    ];
    expect(
        filterAppointments(items,
                today: day, filter: AppointmentFilter.upcoming)
            .map((a) => a.id),
        ['a', 'b', 'c', 'd']);
  });
  test('date-only upcoming and past filters, plus normalized search', () {
    final today = DateTime(2026, 12, 28, 22, 0);
    final items = [
      visit('older', DateTime(2026, 12, 20), '11:00'),
      visit('recent', DateTime(2026, 12, 27), '11:00'),
      visit('today', DateTime(2026, 12, 28, 8), '09:00', 'Fictional clinic A'),
      visit('future', DateTime(2026, 12, 29), '09:00'),
    ];
    expect(
        filterAppointments(items, today: today, filter: AppointmentFilter.past)
            .map((a) => a.id),
        ['recent', 'older']);
    expect(
        filterAppointments(items,
                today: today, filter: AppointmentFilter.upcoming)
            .map((a) => a.id),
        ['today', 'future']);
    expect(
        filterAppointments(items,
                today: today,
                filter: AppointmentFilter.all,
                query: ' FICTIONAL CLINIC ')
            .single
            .id,
        'today');
  });
}
