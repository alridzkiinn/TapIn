import 'package:flutter/services.dart';

class SixDigitTimeInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    final clipped = digitsOnly.length > 6
        ? digitsOnly.substring(0, 6)
        : digitsOnly;

    final buffer = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i == 2 || i == 4) buffer.write(':');
      buffer.write(clipped[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class IndoPhoneInputFormatter extends TextInputFormatter {
  final bool requireStartingWith8;

  const IndoPhoneInputFormatter({this.requireStartingWith8 = true});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text;

    if (text == '+62' || text.isEmpty || text == '+' || text == '+6') {
      return const TextEditingValue(
        text: '+62',
        selection: TextSelection.collapsed(offset: 3),
      );
    }

    String afterPrefix = '';

    if (!text.startsWith('+62')) {
      String digits = text.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.startsWith('62')) {
        digits = digits.substring(2);
      }
      while (digits.startsWith('0')) {
        digits = digits.substring(1);
      }
      afterPrefix = digits;
    } else {
      afterPrefix = text.substring(3).replaceAll(RegExp(r'[^0-9]'), '');
      while (afterPrefix.startsWith('0')) {
        afterPrefix = afterPrefix.substring(1);
      }
    }

    if (requireStartingWith8 && afterPrefix.isNotEmpty) {
      if (!afterPrefix.startsWith('8')) {
        if (oldValue.text.startsWith('+62')) {
          return oldValue;
        }
        return const TextEditingValue(
          text: '+62',
          selection: TextSelection.collapsed(offset: 3),
        );
      }
    }

    if (afterPrefix.length > 12) {
      afterPrefix = afterPrefix.substring(0, 12);
    }

    final formatted = '+62$afterPrefix';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
