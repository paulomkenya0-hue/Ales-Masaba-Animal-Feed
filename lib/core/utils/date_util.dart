import 'package:intl/intl.dart';

/// Huduma ya tarehe na muda wa Tanzania (East Africa Time: UTC+3).
/// Inahakikisha risiti na kumbukumbu zinaonyesha muda sahihi wa Tanzania
/// hata kama kifaa kinatumia majira tofauti ya saa (time zone).
class DateUtil {
  static final _dateTimeFmt = DateFormat('dd/MM/yyyy HH:mm');
  static final _dateFmt = DateFormat('dd/MM/yyyy');
  static final _timeFmt = DateFormat('HH:mm');

  /// Hubadilisha tarehe au maandishi ya ISO kuwa saa za Tanzania (UTC+3).
  static DateTime toTanzaniaTime(dynamic dateOrString) {
    if (dateOrString == null) {
      return DateTime.now().toUtc().add(const Duration(hours: 3));
    }
    if (dateOrString is DateTime) {
      return dateOrString.toUtc().add(const Duration(hours: 3));
    }
    final str = dateOrString.toString().trim();
    if (str.isEmpty) {
      return DateTime.now().toUtc().add(const Duration(hours: 3));
    }

    final hasTimezone = str.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str);
    final parsed = DateTime.tryParse(str);
    if (parsed == null) {
      return DateTime.now().toUtc().add(const Duration(hours: 3));
    }

    if (hasTimezone) {
      return parsed.toUtc().add(const Duration(hours: 3));
    }

    // Kama haina kiambishi cha majira ya saa, ilihifadhiwa kwa saa za ndani (wall-clock)
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
    );
  }

  /// Huweka muundo: 24/11/2026 10:15
  static String formatTanzania(dynamic dateOrString) {
    final dt = toTanzaniaTime(dateOrString);
    return _dateTimeFmt.format(dt);
  }

  /// Huweka muundo wa tarehe pekee: 24/11/2026
  static String formatTanzaniaDate(dynamic dateOrString) {
    final dt = toTanzaniaTime(dateOrString);
    return _dateFmt.format(dt);
  }

  /// Huweka muundo wa saa pekee: 10:15
  static String formatTanzaniaTime(dynamic dateOrString) {
    final dt = toTanzaniaTime(dateOrString);
    return _timeFmt.format(dt);
  }
}
