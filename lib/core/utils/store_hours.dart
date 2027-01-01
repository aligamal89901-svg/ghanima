enum PickupShift { morning, evening }

String pickupShiftLabel(PickupShift shift) {
  return shift == PickupShift.morning ? 'صباحية' : 'مسائية';
}

class StoreHours {
  static const int morningStart = 7 * 60 + 20;
  static const int morningEnd = 13 * 60 + 15;
  static const int eveningStart = 15 * 60 + 30;
  static const int eveningEnd = 21 * 60;

  static String shiftHoursLabel(PickupShift shift) {
    return shift == PickupShift.morning
        ? 'من 7:20 صباحاً إلى 1:15 ظهراً'
        : 'من 3:30 عصراً إلى 9:00 مساءً';
  }

  static int _minutes(DateTime time) => time.hour * 60 + time.minute;

  static PickupShift? currentShift(DateTime now) {
    final m = _minutes(now);
    if (m >= morningStart && m <= morningEnd) return PickupShift.morning;
    if (m >= eveningStart && m <= eveningEnd) return PickupShift.evening;
    return null;
  }

  static PickupShift nextShift(DateTime now) {
    final m = _minutes(now);
    if (m < morningStart) return PickupShift.morning;
    if (m < eveningStart) return PickupShift.evening;
    return PickupShift.morning;
  }

  static bool nextShiftIsTomorrow(DateTime now) {
    return _minutes(now) >= eveningEnd;
  }
}