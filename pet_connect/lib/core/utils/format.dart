import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Money, dates and times shown the same way on every screen.
class Fmt {
  Fmt._();

  static final _number = NumberFormat.decimalPattern('en_US');

  /// 1500 -> "Tk 1,500"
  static String tk(num amount) => 'Tk ${_number.format(amount)}';

  /// "Fri, 16 Oct 2026"
  static String date(DateTime d) => DateFormat('EEE, d MMM yyyy').format(d);

  /// "Sun, 20 Sep"
  static String shortDate(DateTime d) => DateFormat('EEE, d MMM').format(d);

  /// "October 2026"
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);

  /// "Oct"
  static String month(DateTime d) => DateFormat('MMM').format(d);

  /// "Wed"
  static String weekday(DateTime d) => DateFormat('EEE').format(d);

  /// 90 -> "90 min", 240 -> "4 hr"
  static String duration(int minutes) => minutes >= 120 && minutes % 60 == 0 ? '${minutes ~/ 60} hr' : '$minutes min';

  /// "350 m" or "2.4 km"
  static String km(double meters) =>
      meters < 950 ? '${math.max(10, (meters / 10).round() * 10)} m' : '${(meters / 1000).toStringAsFixed(1)} km';

  /// "10:30 AM"
  static String hm(DateTime d) => DateFormat('h:mm a').format(d);

  /// Chat list time: today -> "2:00 PM", otherwise "12 Sep".
  static String chatTime(DateTime? d) {
    if (d == null) return '';
    final local = d.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
    return sameDay ? hm(local) : DateFormat('d MMM').format(local);
  }

  /// "9:00 AM" -> 540 (minutes after midnight). Bad input -> null.
  static int? parseTime(String text) {
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([AaPp][Mm])\s*$').firstMatch(text);
    if (m == null) return null;
    var h = int.parse(m.group(1)!) % 12;
    if (m.group(3)!.toUpperCase() == 'PM') h += 12;
    return h * 60 + int.parse(m.group(2)!);
  }

  /// 870 -> "02:30 PM" style used in the designs ("10:00 AM").
  static String time(int minutes) {
    final h24 = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    final suffix = h24 < 12 ? 'AM' : 'PM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $suffix';
  }

  static String fromTimeOfDay(TimeOfDay t) => time(t.hour * 60 + t.minute);

  static TimeOfDay toTimeOfDay(String text) {
    final m = parseTime(text) ?? 9 * 60;
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  /// Bookable times between opening and closing, every [step] minutes.
  /// "9:00 AM".."7:00 PM", 90 -> 09:00 AM, 10:30 AM, ... 05:30 PM
  static List<String> slotTimes(String open, String close, {int step = 90}) {
    final start = parseTime(open) ?? 9 * 60;
    final end = parseTime(close) ?? 19 * 60;
    return [for (var t = start; t + 30 <= end; t += step) time(t)];
  }

  /// Day without time, for comparing dates.
  static DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
}
