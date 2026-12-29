enum WadiBookingStatus { confirmed, pending }

class WadiBooking {
  const WadiBooking({
    required this.id,
    required this.wadiName,
    required this.occasion,
    required this.bookedBy,
    required this.contactNumber,
    required this.date,
    required this.timeSlot,
    required this.guestCount,
    required this.status,
    this.notes,
  });

  final String id;
  final String wadiName;
  final String occasion;
  final String bookedBy;
  final String contactNumber;
  final DateTime date;
  final String timeSlot;
  final int guestCount;
  final WadiBookingStatus status;
  final String? notes;
}
