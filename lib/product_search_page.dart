import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'dart:convert';
import 'sales_entry_page.dart'; // adjust path as needed
import 'order_list_page.dart'; // adjust path as needed
import 'customer_session.dart'; // Your session class

class ProductSearchPage extends StatefulWidget {
  const ProductSearchPage({Key? key}) : super(key: key);

  @override
  State<ProductSearchPage> createState() => _ProductSearchPageState();
}

class _ProductSearchPageState extends State<ProductSearchPage> {
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> products = [];
  bool _loading = false;
  double? balanceMoney;

  // Track current category filter
  String _currentCategory = "All";
  List<String> _categories = ["All", "Popular", "Recent", "Discounted"];

  // For order summary widget - Removed as cart functions are not needed
  int _itemsInCart = 0;
  double _cartTotal = 0.0;

  final String apiUrl =
      "http://192.168.254.104/mabansag_php_api/products_api.php"; // existing API
  final String balanceApiUrl =
      "http://192.168.254.104/mabansag_php_api/get_customer_balance.php"; // existing API

  @override
  void initState() {
    super.initState();
    fetchCustomerBalance();
    fetchProducts(); // Load all products initially
  }

  void _onNavTapped(int index) {
    if (index == _currentIndex) return; // already on this page

    setState(() {
      _currentIndex = index;
    });

    if (index == 0) {
      // Search page — you are already here, so do nothing
    } else if (index == 1) {
      // Navigate to Buy page
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => SalesEntryPage()));
    } else if (index == 2) {
      // Navigate to Products list page
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => OrderListPage()));
    }
  }

  Future<void> fetchCustomerBalance() async {
    final customerName = CustomerSession.customerName;
    final url = "$balanceApiUrl?name=$customerName";

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          setState(() {
            balanceMoney = double.tryParse(data['balance'].toString()) ?? 100;
          });
        }
      }
    } catch (e) {
      setState(() {
        balanceMoney = null;
      });
    }
  }

  Future<void> fetchProducts({String? query}) async {
    setState(() {
      _loading = true;
    });

    String url = apiUrl;
    if (query != null && query.isNotEmpty) {
      url += "?action=search&query=${Uri.encodeComponent(query)}";
    }

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          setState(() {
            products = data;

            // For demo purposes only - setting cart count
            _itemsInCart = 2;
            _cartTotal = 150.0;
          });
        } else {
          setState(() {
            products = [];
          });
        }
      } else {
        setState(() {
          products = [];
        });
      }
    } catch (e) {
      setState(() {
        products = [];
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _onSearch() {
    final query = _searchController.text.trim();
    fetchProducts(query: query);
  }

  void _showQuantityDialog(Map product) {
    final TextEditingController quantityController = TextEditingController();
    quantityController.text = "1"; // Default quantity

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Buy Now: ${product['name']}"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Price: ₱${product['price']}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () {
                      int currentValue =
                          int.tryParse(quantityController.text) ?? 1;
                      if (currentValue > 1) {
                        quantityController.text = (currentValue - 1).toString();
                      }
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        labelText: "Quantity",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () {
                      int currentValue =
                          int.tryParse(quantityController.text) ?? 1;
                      quantityController.text = (currentValue + 1).toString();
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), // Cancel
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              child: const Text("Buy Now"),
              onPressed: () {
                final qtyText = quantityController.text.trim();
                final quantity = int.tryParse(qtyText);
                if (quantity == null || quantity <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please enter a valid quantity')),
                  );
                  return;
                }
                Navigator.pop(context); // Close dialog
                _navigateToBuyPage(product['product_code'], quantity);
              },
            ),
          ],
        );
      },
    );
  }

  void _navigateToBuyPage(String productCode, int quantity) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalesEntryPage(
          productCode: productCode,
          initialQuantity: quantity,
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = category == _currentCategory;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _currentCategory = category;
                    // In a real app, we would filter products by category
                  });
                }
              },
              backgroundColor: Colors.grey[200],
              selectedColor: Colors.orange[100],
              labelStyle: TextStyle(
                color: isSelected ? Colors.orange : Colors.black,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderSummaryCard() {
    return Card(
      margin: const EdgeInsets.all(8),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Current Order",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "$_itemsInCart Items",
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Subtotal:"),
                Text("₱${_cartTotal.toStringAsFixed(2)}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SalesEntryPage()));
              },
              icon: const Icon(Icons.shopping_cart),
              label: const Text("VIEW CART"),
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.orange,
                minimumSize: const Size(double.infinity, 36),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _buildProductCard(product);
      },
    );
  }

  Widget _buildProductCard(Map product) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Name
                Container(
                  height: 100,
                  width: double.infinity,
                  color: Colors.grey[200],
                  child: Center(
                    child: FaIcon(
                      FontAwesomeIcons.guitar,
                      size: 40,
                      color: const Color.fromARGB(255, 239, 116, 16),
                    ),
                  ),
                ),
                Text(
                  product['name'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                // Product Description
                Text(
                  product['description'],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.grey,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                // Product Code (new line)
                Text(
                  "Code: ${product['product_code']}",
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.blueGrey,
                  ),
                ),

                const SizedBox(height: 4),

                // Price
                Text(
                  "₱${product['price']}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.orange,
                  ),
                ),

                // Buy button
                SizedBox(
                  width: double.infinity,
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () => _showQuantityDialog(product),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.orange,
                      padding: EdgeInsets.symmetric(
                          horizontal: 12), // Horizontal only
                      minimumSize:
                          const Size.fromHeight(30), // Set height explicitly
                    ),
                    child:
                        const Text("Buy Now", style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customerName = CustomerSession.customerName;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Guitar Shop - Search"),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Notifications feature coming soon')),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Customer Info Banner
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: Colors.orange.shade50,
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.orange,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          if (balanceMoney != null)
                            Text(
                              "Balance: ₱${balanceMoney!.toStringAsFixed(2)}",
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Search guitars...",
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.tune),
                      onPressed: () {
                        // Show filter options
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Filter options coming soon')),
                        );
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                  ),
                  onSubmitted: (_) => _onSearch(),
                ),
              ),
            ),

            // Category Selector
            SliverToBoxAdapter(
              child: _buildCategorySelector(),
            ),

            // Product Grid or Loading/Empty State
            _loading
                ? SliverFillRemaining(
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : products.isEmpty
                    ? SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off,
                                  size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                "No products found",
                                style: TextStyle(
                                    fontSize: 18, color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Try different search terms",
                                style: TextStyle(color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.all(8.0),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio:
                                0.68, // Adjusted for better card fit
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return _buildProductCard(products[index]);
                            },
                            childCount: products.length,
                          ),
                        ),
                      ),
          ],
        ),
      ),
      floatingActionButton: null, // Removed floating action button
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: "Products",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: "Buy Product",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: "Orders",
          ),
        ],
        currentIndex: _currentIndex,
        selectedItemColor: Colors.orange,
        onTap: _onNavTapped,
      ),
    );
  }
}
