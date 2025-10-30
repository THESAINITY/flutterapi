import 'package:hive/hive.dart';

part 'order.g.dart';

@HiveType(typeId: 0)
class OrderItem {
  @HiveField(0)
  final int productId;

  @HiveField(1)
  final String productTitle;

  @HiveField(2)
  final double price;

  @HiveField(3)
  final int quantity;

  @HiveField(4)
  final String imageUrl;

  OrderItem({
    required this.productId,
    required this.productTitle,
    required this.price,
    required this.quantity,
    required this.imageUrl,
  });
}

@HiveType(typeId: 1)
class Order {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final List<OrderItem> items;

  @HiveField(2)
  final double totalAmount;

  @HiveField(3)
  final DateTime dateTime;

  @HiveField(4)
  final String status;

  Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.dateTime,
    this.status = 'Pending',
  });
}