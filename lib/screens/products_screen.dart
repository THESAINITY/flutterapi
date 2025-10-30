import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/telegram_service.dart';
import '../models/order.dart';
import 'product_details_screen.dart';
import 'checkout_screen.dart';

class ProductsScreen extends StatefulWidget {
  @override
  _ProductsScreenState createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<dynamic> _products = [];
  List<String> _categories = [];
  String _selectedCategory = 'all';
  bool _isLoading = true;
  Map<int, int> _cart = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.getProducts(),
        ApiService.getCategories(),
      ]);

      final products = results[0] as List<dynamic>;
      final categories = results[1] as List<dynamic>;

      setState(() {
        _products = products;
        _categories = ['all', ...categories.map((e) => e.toString())];
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackbar('Failed to load products');
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  List<dynamic> get _filteredProducts {
    if (_selectedCategory == 'all') {
      return _products;
    }
    return _products.where((product) => product['category'] == _selectedCategory).toList();
  }

  void _addToCart(int productId) {
    setState(() {
      _cart[productId] = (_cart[productId] ?? 0) + 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added to cart!'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _removeFromCart(int productId) {
    setState(() {
      if (_cart[productId] != null) {
        if (_cart[productId]! > 1) {
          _cart[productId] = _cart[productId]! - 1;
        } else {
          _cart.remove(productId);
        }
      }
    });
  }

  int _getCartItemCount(int productId) {
    return _cart[productId] ?? 0;
  }

  double get _totalCartAmount {
    double total = 0;
    _cart.forEach((productId, quantity) {
      final product = _products.firstWhere((p) => p['id'] == productId);
      total += (product['price'] as num).toDouble() * quantity;
    });
    return total;
  }

  int get _totalCartItems {
    return _cart.values.fold(0, (sum, quantity) => sum + quantity);
  }

  void _navigateToCheckout() {
    if (_cart.isEmpty) {
      _showErrorSnackbar('Cart is empty!');
      return;
    }

    // Get cart items
    final cartItems = _cart.entries.map((entry) {
      return _products.firstWhere((p) => p['id'] == entry.key);
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CheckoutScreen(
          cartItems: cartItems,
          cart: Map.from(_cart), // Create a copy
          totalAmount: _totalCartAmount,
        ),
      ),
    ).then((_) {
      // Optional: Clear cart after successful order
      // setState(() { _cart.clear(); });
    });
  }

  void _showProductDetails(dynamic product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => ProductDetailsScreen(
        product: product,
        onAddToCart: () {
          _addToCart(product['id']);
          Navigator.pop(context); // Close the details screen
        },
      ),
    );
  }

  Widget _buildCategoryChip(String category) {
    final displayName = category == 'all'
        ? 'All'
        : category.split('.').last.replaceAll("'", "'");

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: ChoiceChip(
        label: Text(
          displayName,
          style: TextStyle(
            fontSize: 12,
            color: _selectedCategory == category ? Colors.white : Colors.black,
          ),
        ),
        selected: _selectedCategory == category,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = category;
          });
        },
        selectedColor: Colors.blue,
        backgroundColor: Colors.grey[200],
      ),
    );
  }

  Widget _buildProductCard(dynamic product) {
    final cartCount = _getCartItemCount(product['id']);

    return Card(
      elevation: 2,
      margin: EdgeInsets.all(6), // Reduced margin
      child: InkWell(
        onTap: () {
          _showProductDetails(product);
        },
        child: Container(
          constraints: BoxConstraints(
            maxHeight: 240, // Further reduced max height
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Product Image with fixed aspect ratio
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: EdgeInsets.all(6), // Reduced padding
                  child: CachedNetworkImage(
                    imageUrl: product['image'],
                    placeholder: (context, url) => Center(
                      child: CircularProgressIndicator(strokeWidth: 1.5),
                    ),
                    errorWidget: (context, url, error) => Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 30, // Smaller icon
                    ),
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              // Product Info - No Expanded widget
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0), // Reduced padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Title with limited lines
                    SizedBox(
                      height: 28, // Reduced height
                      child: Text(
                        product['title'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10, // Smaller font
                          fontWeight: FontWeight.w500,
                          height: 1.1, // Tighter line height
                        ),
                      ),
                    ),

                    SizedBox(height: 2), // Reduced spacing

                    // Price
                    Text(
                      '\$${product['price']}',
                      style: TextStyle(
                        fontSize: 12, // Smaller font
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),

                    SizedBox(height: 4), // Reduced spacing

                    // Add/Remove buttons
                    Container(
                      height: 28, // Reduced height
                      child: cartCount > 0
                          ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline,
                                size: 18, color: Colors.red), // Smaller icon
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(),
                            onPressed: () => _removeFromCart(product['id']),
                          ),
                          Text(
                            '$cartCount',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12, // Smaller font
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.add_circle_outline,
                                size: 18, color: Colors.blue), // Smaller icon
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(),
                            onPressed: () => _addToCart(product['id']),
                          ),
                        ],
                      )
                          : Center(
                        child: ElevatedButton(
                          onPressed: () => _addToCart(product['id']),
                          child: Text(
                            'Add',
                            style: TextStyle(fontSize: 10), // Smaller font
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('SU6 Store'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          if (_totalCartItems > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Center(
                child: Badge(
                  label: Text(_totalCartItems.toString()),
                  child: Icon(Icons.shopping_cart),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading products...'),
          ],
        ),
      )
          : Column(
        children: [
          // Category Filter
          Container(
            height: 70,
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Categories:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
                SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    children: _categories.map<Widget>((category) => _buildCategoryChip(category)).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Products Grid
          Expanded(
            child: _filteredProducts.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No products found',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  Text(
                    'Try selecting a different category',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 6, // Reduced spacing
                mainAxisSpacing: 6,  // Reduced spacing
                childAspectRatio: 0.65, // Adjusted aspect ratio (was 0.7)
              ),
              padding: EdgeInsets.all(6), // Reduced padding
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                return _buildProductCard(product);
              },
            ),
          ),
        ],
      ),

      // Floating Action Button for Cart
      floatingActionButton: _cart.isNotEmpty
          ? FloatingActionButton.extended(
        onPressed: _navigateToCheckout,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        icon: Icon(Icons.shopping_cart_checkout),
        label: Text(
          'Checkout (\$${_totalCartAmount.toStringAsFixed(2)})',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      )
          : null,
    );
  }
}