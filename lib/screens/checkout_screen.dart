import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/telegram_service.dart';
import '../models/order.dart';

class CheckoutScreen extends StatefulWidget {
  final List<dynamic> cartItems;
  final Map<int, int> cart;
  final double totalAmount;

  const CheckoutScreen({
    Key? key,
    required this.cartItems,
    required this.cart,
    required this.totalAmount,
  }) : super(key: key);

  @override
  _CheckoutScreenState createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Checkout'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order Summary
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Summary',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        ...widget.cartItems.map((item) => Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Text('${widget.cart[item['id']]}x'),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(item['title']),
                              ),
                              Text('\$${item['price']}'),
                            ],
                          ),
                        )).toList(),
                        Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '\$${widget.totalAmount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 24),

                // Customer Information
                Text(
                  'Customer Information',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),

                SizedBox(height: 16),

                // Phone Field
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your phone number';
                    }
                    return null;
                  },
                ),

                SizedBox(height: 16),

                // Address Field
                TextFormField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: 'Delivery Address',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your address';
                    }
                    return null;
                  },
                ),

                SizedBox(height: 16),

                // Notes Field (Optional)
                TextFormField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'Additional Notes (Optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.note),
                  ),
                  maxLines: 2,
                ),

                SizedBox(height: 32),

                // Place Order Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _placeOrder,
                    child: Text(
                      'Place Order',
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _placeOrder() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Create order items
        final orderItems = widget.cart.entries.map((entry) {
          final product = widget.cartItems.firstWhere((p) => p['id'] == entry.key);
          return OrderItem(
            productId: product['id'],
            productTitle: product['title'],
            price: (product['price'] as num).toDouble(),
            quantity: entry.value,
            imageUrl: product['image'],
          );
        }).toList();

        // Create order
        final order = Order(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          items: orderItems,
          totalAmount: widget.totalAmount,
          dateTime: DateTime.now(),
        );

        // Save to Hive database
        await DatabaseService.saveOrder(order);

        // Send Telegram notification with customer info
        final telegramMessage = _createOrderMessage(
          order.id,
          orderItems,
          order.totalAmount,
          _nameController.text,
          _phoneController.text,
          _addressController.text,
          _notesController.text,
        );

        await TelegramService.sendOrderNotification(telegramMessage);

        // Show success dialog
        _showSuccessDialog();

      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to place order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _createOrderMessage(
      String orderId,
      List<OrderItem> items,
      double total,
      String name,
      String phone,
      String address,
      String notes,
      ) {
    final buffer = StringBuffer();
    buffer.write('🛒 <b>New Order Received!</b>\n\n');
    buffer.write('📦 Order ID: <code>$orderId</code>\n');
    buffer.write('💰 Total Amount: \$${total.toStringAsFixed(2)}\n\n');

    buffer.write('👤 <b>Customer Information:</b>\n');
    buffer.write('• Name: $name\n');
    buffer.write('• Phone: $phone\n');
    buffer.write('• Address: $address\n');
    if (notes.isNotEmpty) {
      buffer.write('• Notes: $notes\n');
    }

    buffer.write('\n📋 <b>Order Items:</b>\n');
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      buffer.write('${i + 1}. ${item.productTitle} (Qty: ${item.quantity}) - \$${item.price.toStringAsFixed(2)}\n');
    }

    buffer.write('\n⏰ ${DateTime.now().toString()}');

    return buffer.toString();
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Order Successful!'),
          ],
        ),
        content: Text('Your order has been placed successfully. You will receive a confirmation soon.'),
        actions: [
          TextButton(
            onPressed: () {
              // Navigate back to home
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}