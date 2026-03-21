import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'customer_session.dart';
import 'product_search_page.dart';
import 'order_list_page.dart';

class SalesEntryPage extends StatefulWidget {
  final String? productCode; // for pre-selecting dropdown
  final int? initialQuantity;

  const SalesEntryPage({Key? key, this.productCode, this.initialQuantity})
      : super(key: key);

  @override
  State<SalesEntryPage> createState() => _SalesEntryPageState();
}

class _SalesEntryPageState extends State<SalesEntryPage> {
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> _products = [];
  String? _selectedProductCode;
  Map<String, dynamic>? _productDetails;
  bool _isLoadingProducts = false;
  bool _isFetchingDetails = false;
  bool _isSubmitting = false;

  late TextEditingController _quantityController;
  int _selectedIndex = 1;
  double? balanceMoney;

  @override
  void initState() {
    super.initState();

    _quantityController = TextEditingController(
      text: widget.initialQuantity != null
          ? widget.initialQuantity.toString()
          : '',
    );

    fetchCustomerBalance();
    _fetchAllProducts().then((_) {
      if (widget.productCode != null) {
        setState(() {
          _selectedProductCode = widget.productCode!;
        });
        _fetchProductDetails(_selectedProductCode!);
      }
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> fetchCustomerBalance() async {
    final customerName = CustomerSession.customerName;
    final url =
        "http://192.168.254.104/mabansag_php_api/get_customer_balance.php?name=$customerName";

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

  Future<void> _fetchAllProducts() async {
    setState(() => _isLoadingProducts = true);
    try {
      final url = Uri.parse(
          'http://192.168.254.104/mabansag_php_api/get_all_products.php');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] && data['products'] != null) {
          setState(() {
            _products = List<Map<String, dynamic>>.from(data['products']);
          });
        }
      }
    } catch (e) {
      // handle error or keep products empty
    } finally {
      setState(() => _isLoadingProducts = false);
    }
  }

  Future<void> _fetchProductDetails(String code) async {
    setState(() => _isFetchingDetails = true);
    final url = Uri.parse(
        'http://192.168.254.104/mabansag_php_api/get_product_details.php?code=$code');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] && data['product'] != null) {
          setState(() {
            _productDetails = data['product'];
          });
        } else {
          setState(() {
            _productDetails = null;
          });
        }
      }
    } catch (e) {
      setState(() {
        _productDetails = null;
      });
    } finally {
      setState(() => _isFetchingDetails = false);
    }
  }

  Future<void> _submitSale() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedProductCode == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a product'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() => _isSubmitting = true);

      final customerName = CustomerSession.customerName;
      final quantity = _quantityController.text.trim();

      final url =
          Uri.parse('http://192.168.254.104/mabansag_php_api/insert_sale.php');

      try {
        final response = await http.post(url, body: {
          'customer_name': customerName,
          'product_code': _selectedProductCode!,
          'quantity': quantity,
        });

        final data = json.decode(response.body);

        if (data['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sale submitted successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
          setState(() {
            _selectedProductCode = null;
            _productDetails = null;
            _quantityController.clear();
          });
          // Refresh balance after successful purchase
          fetchCustomerBalance();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${data['message']}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to submit sale'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildProductDetails() {
    if (_isFetchingDetails) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator(color: Colors.orange)),
        ),
      );
    }

    if (_productDetails == null) return const SizedBox.shrink();

    final totalPrice =
        _productDetails!['price'] != null && _quantityController.text.isNotEmpty
            ? double.parse(_productDetails!['price'].toString()) *
                int.parse(_quantityController.text.isNotEmpty
                    ? _quantityController.text
                    : '1')
            : 0.0;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.orange.shade50, Colors.white],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.inventory_2,
                      size: 30,
                      color: Colors.orange.shade600,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _productDetails!['name'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Code: ${_productDetails!['product_code'] ?? _selectedProductCode}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unit Price',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        '₱${_productDetails!['price']}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  if (totalPrice > 0)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Total Price',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          '₱${totalPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (_productDetails!['description'] != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _productDetails!['description'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _onNavTapped(int index) {
    if (index == _selectedIndex) return;

    setState(() => _selectedIndex = index);

    if (index == 0) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const ProductSearchPage()));
    } else if (index == 2) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const OrderListPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerName = CustomerSession.customerName;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buy Product'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _fetchAllProducts();
              fetchCustomerBalance();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Customer Info Banner (similar to ProductSearchPage)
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
                    Icon(
                      Icons.shopping_cart,
                      color: Colors.orange.shade700,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),

            // Main Form Content
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _isLoadingProducts
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40),
                          child:
                              CircularProgressIndicator(color: Colors.orange),
                        ),
                      )
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Section Header
                            Text(
                              'Select Product',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[800],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Product Selector Card
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: DropdownButtonFormField<String>(
                                  value: _selectedProductCode,
                                  decoration: InputDecoration(
                                    labelText: 'Choose a product',
                                    prefixIcon: Icon(Icons.inventory_2,
                                        color: Colors.orange.shade600),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                          color: Colors.orange, width: 2),
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey.shade50,
                                  ),
                                  items: _products.map((product) {
                                    return DropdownMenuItem<String>(
                                      value: product['product_code'],
                                      child: Text(
                                        product['name'],
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedProductCode = value;
                                      _productDetails = null;
                                    });
                                    if (value != null) {
                                      _fetchProductDetails(value);
                                    }
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select a product';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Product Details Card
                            _buildProductDetails(),

                            const SizedBox(height: 20),

                            // Quantity Section
                            Text(
                              'Quantity',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[800],
                              ),
                            ),
                            const SizedBox(height: 16),

                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: () {
                                        int currentValue = int.tryParse(
                                                _quantityController.text) ??
                                            1;
                                        if (currentValue > 1) {
                                          _quantityController.text =
                                              (currentValue - 1).toString();
                                          setState(() {}); // Update total price
                                        }
                                      },
                                      icon: Icon(Icons.remove_circle_outline,
                                          color: Colors.orange.shade600),
                                      style: IconButton.styleFrom(
                                        backgroundColor: Colors.orange.shade50,
                                      ),
                                    ),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _quantityController,
                                        decoration: InputDecoration(
                                          labelText: 'Enter quantity',
                                          prefixIcon: Icon(
                                              Icons.shopping_cart_outlined,
                                              color: Colors.orange.shade600),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: BorderSide(
                                                color: Colors.grey.shade300),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: BorderSide(
                                                color: Colors.grey.shade300),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: const BorderSide(
                                                color: Colors.orange, width: 2),
                                          ),
                                          filled: true,
                                          fillColor: Colors.grey.shade50,
                                        ),
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold),
                                        onChanged: (value) {
                                          setState(() {}); // Update total price
                                        },
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Please enter quantity';
                                          }
                                          final qty =
                                              int.tryParse(value.trim());
                                          if (qty == null || qty <= 0) {
                                            return 'Enter a valid quantity';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        int currentValue = int.tryParse(
                                                _quantityController.text) ??
                                            0;
                                        _quantityController.text =
                                            (currentValue + 1).toString();
                                        setState(() {}); // Update total price
                                      },
                                      icon: Icon(Icons.add_circle_outline,
                                          color: Colors.orange.shade600),
                                      style: IconButton.styleFrom(
                                        backgroundColor: Colors.orange.shade50,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),

                            // Buy Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton.icon(
                                onPressed: _isSubmitting ? null : _submitSale,
                                icon: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      )
                                    : const Icon(Icons.shopping_cart_checkout),
                                label: Text(
                                  _isSubmitting ? 'Processing...' : 'Buy Now',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  foregroundColor: Colors.white,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  disabledBackgroundColor: Colors.grey.shade400,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavTapped,
        selectedItemColor: Colors.orange,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.search), label: 'Search Product'),
          BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart), label: 'Buy Product'),
          BottomNavigationBarItem(
              icon: Icon(Icons.list_alt), label: 'Order List'),
        ],
      ),
    );
  }
}
