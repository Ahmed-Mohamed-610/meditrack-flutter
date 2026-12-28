import '../models/medicine.dart';
import '../models/appointment.dart';

/// Personal care data is separated from the external drug-label service.
/// Implementations have identical CRUD contracts for the dashboard and forms.
abstract interface class CareRepository {
  Stream<List<Medicine>> watchMedicines();
  Future<String> saveMedicine(Medicine medicine);
  Future<void> deleteMedicine(String id);
  Stream<List<Appointment>> watchAppointments();
  Future<String> saveAppointment(Appointment appointment);
  Future<void> deleteAppointment(String id);
  void dispose();
}
