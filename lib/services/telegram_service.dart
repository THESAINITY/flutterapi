import 'dart:convert';

import 'package:http/http.dart' as http;

class TelegramService {
  static const String botToken = '8378790150:AAFnwKhl4QSE0WvASZ_PI6NfFTc_XCpX854';
  static const String chatId = '1040591161';

  static Future<void> sendOrderNotification(String message) async {
    final url = Uri.parse(
      'https://api.telegram.org/bot$botToken/sendMessage',
    );

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'chat_id': chatId,
          'text': message,
          'parse_mode': 'HTML',
        }),
      );

      if (response.statusCode != 200) {
        print('Failed to send Telegram notification: ${response.body}');
      }
    } catch (e) {
      print('Error sending Telegram notification: $e');
    }
  }

  static String createOrderMessage(String orderId, List<dynamic> items, double total) {
    final buffer = StringBuffer();
    buffer.write('🛒 <b>New Order Received!</b>\n\n');
    buffer.write('📦 Order ID: <code>$orderId</code>\n');
    buffer.write('💰 Total Amount: \$${total.toStringAsFixed(2)}\n\n');
    buffer.write('📋 <b>Order Items:</b>\n');

    for (var item in items) {
      buffer.write('• ${item['title']} - \$${item['price']}\n');
    }

    buffer.write('\n⏰ ${DateTime.now().toString()}');

    return buffer.toString();
  }
}