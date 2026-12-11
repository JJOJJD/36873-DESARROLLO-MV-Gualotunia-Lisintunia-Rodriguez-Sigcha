import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'en_US', symbol: '\$');
  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');

  static String price(double amount) => _currency.format(amount);
  static String dateTime(DateTime date) => _dateTime.format(date);
}
