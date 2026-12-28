import 'appointment.dart';

/// Calendar-day appointment ordering. Dates and times are user-entered
/// organizer fields, not clinical guidance or an availability check.
enum AppointmentFilter { upcoming, past, all }

DateTime calendarDate(DateTime value) =>
    DateTime(value.year, value.month, value.day);

int? appointmentTimeMinutes(String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})(?:\s*([AaPp][Mm]))?$')
      .firstMatch(value.trim());
  if (match == null) return null;
  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final period = match.group(3)?.toUpperCase();
  if (minute > 59) return null;
  if (period != null) {
    if (hour < 1 || hour > 12) return null;
    hour = hour % 12 + (period == 'PM' ? 12 : 0);
  } else if (hour > 23) {
    return null;
  }
  return hour * 60 + minute;
}

List<Appointment> filterAppointments(
  Iterable<Appointment> appointments, {
  required DateTime today,
  required AppointmentFilter filter,
  String query = '',
}) {
  final day = calendarDate(today);
  final search = query.trim().toLowerCase();
  final items = appointments.where((appointment) {
    final past = calendarDate(appointment.date).isBefore(day);
    final matchesFilter = switch (filter) {
      AppointmentFilter.all => true,
      AppointmentFilter.upcoming => !past,
      AppointmentFilter.past => past,
    };
    final matchesQuery = [appointment.doctor, appointment.specialty]
        .any((value) => value.toLowerCase().contains(search));
    return matchesFilter && matchesQuery;
  }).toList();
  // Ascending by date and recognized time, unknown times last.
  // Past-only uses newest calendar day first.
  items.sort((a, b) {
    final dateOrder = calendarDate(a.date).compareTo(calendarDate(b.date));
    if (dateOrder != 0) {
      return filter == AppointmentFilter.past ? -dateOrder : dateOrder;
    }
    final byTime = (appointmentTimeMinutes(a.time) ?? 1440)
        .compareTo(appointmentTimeMinutes(b.time) ?? 1440);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });
  return items;
}
