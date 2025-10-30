import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import '../models/order.dart';

class DatabaseService {
  static late Box<Order> ordersBox;

  static Future<void> init() async {
    final appDocumentDir = await getApplicationDocumentsDirectory();
    Hive.init(appDocumentDir.path);

    Hive.registerAdapter(OrderAdapter());
    Hive.registerAdapter(OrderItemAdapter());

    ordersBox = await Hive.openBox<Order>('orders');
  }

  static Future<void> saveOrder(Order order) async {
    await ordersBox.put(order.id, order);
  }

  static List<Order> getOrders() {
    return ordersBox.values.toList();
  }

  static Future<void> clearOrders() async {
    await ordersBox.clear();
  }
}