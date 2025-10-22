import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Konstanta Global untuk Breakpoints Responsif
const double kTabletBreakpoint = 600.0;
const double kDesktopBreakpoint = 1000.0;

class TransactionpageDummy extends StatefulWidget {
  const TransactionpageDummy({super.key});

  @override
  State<TransactionpageDummy> createState() => _TransactionpageDummyState();
}

class _TransactionpageDummyState extends State<TransactionpageDummy> {
  // Format Rupiah
  final NumberFormat formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Data Produk dan Keranjang
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> cart = [];

  // State untuk Pencarian
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _seatNoController = TextEditingController();
  final TextEditingController _cashController = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = true;
  bool _isProcessingPayment = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchProducts();
    // Set default value untuk seat number
    _seatNoController.text = 'KURSI-01';
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customerNameController.dispose();
    _seatNoController.dispose();
    _cashController.dispose();
    super.dispose();
  }

  // --- LOGIC: Fetch Data Produk ---
  Future<void> fetchProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      print('🔍 Memulai fetch products...');
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/pos/list-stock-product'),
      );
      
      print('📡 Response status: ${response.statusCode}');
      print('📦 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        print('✅ JSON decoded: $jsonData');
        
        final List<dynamic> data = jsonData['data'] ?? [];
        print('📊 Data length: ${data.length}');

        if (data.isEmpty) {
          print('⚠️ Data kosong dari API, menggunakan data dummy...');
          // Fallback ke data dummy
          _loadDummyData();
          return;
        }

        setState(() {
          products = data.map((item) {
            print('🔄 Processing item: $item');
            
            dynamic qoh = item['qoh'];
            int stock = 0;

            if (qoh != null) {
              print('📦 QOH raw: $qoh, type: ${qoh.runtimeType}');
              if (qoh is int) {
                stock = qoh;
              } else if (qoh is double) {
                stock = qoh.toInt();
              } else if (qoh is String) {
                stock = int.tryParse(qoh.split('.').first) ?? 0;
              }
            }

            return {
              'name': item['prd_desc'] ?? 'Nama Produk',
              'type': item['type_desc'] ?? '',
              'qty_stock': stock,
              'prd_id': item['prd_id'],
              'image': 'assets/miegacoan.png',
              'price': double.tryParse(item['sales_price']?.toString() ?? '0') ?? 0.0,
            };
          }).toList();
          _isLoading = false;
        });

        print('🎉 Products loaded: ${products.length}');

      } else {
        print('❌ HTTP Error: ${response.statusCode}');
        setState(() {
          _errorMessage = 'Gagal memuat produk. Status Code: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('💥 Error fetching products: $e');
      // Fallback ke data dummy jika error
      _loadDummyData();
    }
  }

  // Data dummy untuk fallback
  void _loadDummyData() {
    print('🔄 Loading dummy data...');
    setState(() {
      products = [
        {
          'name': 'Mie Gacoan Original',
          'type': 'New',
          'qty_stock': 10,
          'prd_id': 1,
          'image': 'assets/miegacoan.png',
          'price': 15000.0,
        },
        {
          'name': 'Mie Gacoan Pedas Level 1',
          'type': 'Regular',
          'qty_stock': 8,
          'prd_id': 2,
          'image': 'assets/miegacoan.png',
          'price': 17000.0,
        },
        {
          'name': 'Mie Gacoan Pedas Level 2',
          'type': 'Regular',
          'qty_stock': 5,
          'prd_id': 3,
          'image': 'assets/miegacoan.png',
          'price': 18000.0,
        },
        {
          'name': 'Mie Gacoan Pedas Level 3',
          'type': 'Hot',
          'qty_stock': 3,
          'prd_id': 4,
          'image': 'assets/miegacoan.png',
          'price': 20000.0,
        },
        {
          'name': 'Mie Gacoan Cheese',
          'type': 'New',
          'qty_stock': 12,
          'prd_id': 5,
          'image': 'assets/miegacoan.png',
          'price': 22000.0,
        },
        {
          'name': 'Mie Gacoan Jumbo',
          'type': 'Special',
          'qty_stock': 7,
          'prd_id': 6,
          'image': 'assets/miegacoan.png',
          'price': 25000.0,
        },
      ];
      _isLoading = false;
      _errorMessage = 'Menggunakan data dummy - Backend tidak tersedia';
    });
    print('✅ Dummy data loaded: ${products.length} items');
  }

  // --- LOGIC: Manajemen Keranjang ---
  void addToCart(Map<String, dynamic> product) {
    final index = cart.indexWhere((item) => item['prd_id'] == product['prd_id']);
    setState(() {
      if (index >= 0) {
        // Cek stok sebelum menambah kuantitas
        if (cart[index]['qty'] < product['qty_stock']) {
          cart[index]['qty']++;
          _showSnackBar('Berhasil menambah ${product['name']}');
        } else {
          _showSnackBar('Stok ${product['name']} tidak mencukupi!', isError: true);
        }
      } else {
        if (1 <= product['qty_stock']) {
          cart.add({
            'name': product['name'],
            'price': product['price'],
            'qty': 1,
            'prd_id': product['prd_id'], 
          });
          _showSnackBar('Berhasil menambahkan ${product['name']} ke keranjang');
        } else {
           _showSnackBar('Stok ${product['name']} kosong!', isError: true);
        }
      }
    });
  }

  void updateCartQuantity(Map<String, dynamic> item, int newQty) {
    // Cari stok produk dari daftar produk utama
    final productStock = products.firstWhere((p) => p['prd_id'] == item['prd_id'])['qty_stock'];
    
    setState(() {
      if (newQty > 0) {
        if (newQty <= productStock) {
          item['qty'] = newQty;
        } else {
          _showSnackBar('Stok maksimal sudah tercapai!', isError: true);
        }
      } else {
        cart.removeWhere((i) => i['prd_id'] == item['prd_id']);
        _showSnackBar('Item dihapus dari keranjang');
      }
    });
  }

  void removeFromCart(int prdId) {
    setState(() {
      cart.removeWhere((item) => item['prd_id'] == prdId);
    });
    _showSnackBar('Item dihapus dari keranjang');
  }

  void clearCart() {
    setState(() => cart.clear());
    _showSnackBar('Keranjang dikosongkan.');
  }

  // --- LOGIC: Hitung Total ---
  double get total => cart.fold(
      0.0, (sum, item) => sum + (item['price'] as double) * (item['qty'] as int));

  // --- UI/UX: SnackBar Notifikasi ---
  void _showSnackBar(String message, {bool isError = false}) {
    // Pastikan context valid sebelum menampilkan SnackBar
    if (!mounted) return; 
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.blueAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // --- SERVICE: Process Payment ke Backend ---
  Future<void> _processPaymentToBackend(double cashAmount) async {
    if (cart.isEmpty) {
      _showSnackBar('Keranjang belanja kosong!', isError: true);
      return;
    }

    // Validasi input customer
    if (_customerNameController.text.trim().isEmpty) {
      _showSnackBar('Nama customer harus diisi!', isError: true);
      return;
    }

    if (_seatNoController.text.trim().isEmpty) {
      _showSnackBar('Nomor kursi harus diisi!', isError: true);
      return;
    }

    if (cashAmount < total) {
      _showSnackBar('Uang customer tidak cukup!', isError: true);
      return;
    }

    setState(() {
      _isProcessingPayment = true;
    });

    try {
      // Prepare data untuk dikirim ke backend
      final paymentData = {
        "store_name": "Mie Gacoan Cabang Surabaya",
        "shift_name": "Long Shift",
        "station_name": "POS 1",
        "beginning_amount": 1000000,
        "ending_amount": total.toInt(),
        "seat_no": _seatNoController.text.trim(),
        "cust_name": _customerNameController.text.trim(),
        "details": cart.map((item) => {
          "prd_id": item['prd_id'],
          "qty": item['qty'],
          "price": (item['price'] as double).toInt()
        }).toList()
      };

      print('💰 Mengirim data pembayaran: ${jsonEncode(paymentData)}');

      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/pos/payment'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(paymentData),
      );

      print('📡 Payment Response status: ${response.statusCode}');
      print('📦 Payment Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        final double change = cashAmount - total;
        _showSuccessDialog(cashAmount, change);
        clearCart();
        _customerNameController.clear();
        _cashController.clear();
        _showSnackBar('Pembayaran berhasil!');
      } else {
        _showSnackBar('Gagal memproses pembayaran. Status: ${response.statusCode}', isError: true);
      }
    } catch (e) {
      print('💥 Error processing payment: $e');
      _showSnackBar('Error koneksi: $e', isError: true);
    } finally {
      setState(() {
        _isProcessingPayment = false;
      });
    }
  }

  // --- UI: Elegant Payment Dialog ---
  // --- UI: Elegant Payment Dialog ---
void _showChargeDialog() {
  if (cart.isEmpty) {
    _showSnackBar('Keranjang belanja kosong!', isError: true);
    return;
  }

  _cashController.clear();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          // Fungsi untuk validasi form
          bool _isFormValid() {
            return _customerNameController.text.trim().isNotEmpty &&
                _seatNoController.text.trim().isNotEmpty &&
                _cashController.text.trim().isNotEmpty &&
                (double.tryParse(_cashController.text.replaceAll('.', '')) ?? 0) >= total;
          }

          return Dialog(
            insetPadding: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 16,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.9,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "💳 Pembayaran",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: _isProcessingPayment ? null : () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Order Summary Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.receipt, size: 18, color: Colors.blueAccent),
                              SizedBox(width: 8),
                              Text(
                                "Ringkasan Pesanan",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Total Belanja:", style: TextStyle(color: Colors.grey)),
                              Text(
                                formatRupiah.format(total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.blueAccent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Customer Information
                  const Text(
                    "Informasi Customer",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _customerNameController,
                    decoration: InputDecoration(
                      labelText: "Nama Customer *",
                      hintText: "Masukkan nama customer",
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.blueAccent),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {}); // Trigger rebuild untuk update button state
                    },
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _seatNoController,
                    decoration: InputDecoration(
                      labelText: "Nomor Kursi *",
                      hintText: "Contoh: KURSI-01",
                      prefixIcon: const Icon(Icons.chair),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.blueAccent),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {}); // Trigger rebuild untuk update button state
                    },
                  ),
                  const SizedBox(height: 20),

                  // Cash Input
                  const Text(
                    "Pembayaran Cash",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _cashController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Nominal Cash *",
                      hintText: "Masukkan jumlah uang customer",
                      prefixIcon: const Icon(Icons.attach_money),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.blueAccent),
                      ),
                      suffixIcon: _cashController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.calculate, color: Colors.blueAccent),
                              onPressed: () {
                                setState(() {}); // Trigger rebuild untuk update calculation
                              },
                            )
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {}); // Trigger rebuild untuk update button state dan calculation
                    },
                  ),
                  const SizedBox(height: 8),

                  // Change Calculation
                  if (_cashController.text.isNotEmpty)
                    _buildChangeCalculation(),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isProcessingPayment ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: const BorderSide(color: Colors.grey),
                          ),
                          child: const Text(
                            "Batal",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isProcessingPayment || !_isFormValid()
                              ? null
                              : () {
                                  final cashAmount = double.tryParse(_cashController.text.replaceAll('.', '')) ?? 0;
                                  _processPaymentToBackend(cashAmount);
                                  Navigator.pop(context);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isFormValid() ? Colors.blueAccent : Colors.grey.shade400,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: _isProcessingPayment
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.payment, 
                                        size: 20, 
                                        color: _isFormValid() ? Colors.white : Colors.grey.shade600),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Proses Bayar",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _isFormValid() ? Colors.white : Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _buildChangeCalculation() {
  final cashAmount = double.tryParse(_cashController.text.replaceAll('.', '')) ?? 0;
  final change = cashAmount - total;
  final bool isSufficient = cashAmount >= total;
  
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: isSufficient ? Colors.green.shade50 : Colors.red.shade50,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: isSufficient ? Colors.green.shade100 : Colors.red.shade100,
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          isSufficient ? "Kembalian" : "Kekurangan",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSufficient ? Colors.green : Colors.red,
          ),
        ),
        Text(
          formatRupiah.format(change.abs()),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isSufficient ? Colors.green : Colors.red,
          ),
        ),
      ],
    ),
  );
}
  // void _showChargeDialog() {
  //   if (cart.isEmpty) {
  //     _showSnackBar('Keranjang belanja kosong!', isError: true);
  //     return;
  //   }

  //   _cashController.clear();

  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (context) {
  //       return Dialog(
  //         insetPadding: const EdgeInsets.all(20),
  //         shape: RoundedRectangleBorder(
  //           borderRadius: BorderRadius.circular(20),
  //         ),
  //         elevation: 16,
  //         child: Container(
  //           width: MediaQuery.of(context).size.width * 0.9,
  //           padding: const EdgeInsets.all(24),
  //           child: Column(
  //             mainAxisSize: MainAxisSize.min,
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               // Header
  //               Row(
  //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                 children: [
  //                   const Text(
  //                     "💳 Pembayaran",
  //                     style: TextStyle(
  //                       fontSize: 22,
  //                       fontWeight: FontWeight.bold,
  //                       color: Colors.blueAccent,
  //                     ),
  //                   ),
  //                   IconButton(
  //                     icon: const Icon(Icons.close, color: Colors.grey),
  //                     onPressed: _isProcessingPayment ? null : () => Navigator.pop(context),
  //                   ),
  //                 ],
  //               ),
  //               const SizedBox(height: 16),

  //               // Order Summary Card
  //               Card(
  //                 elevation: 2,
  //                 shape: RoundedRectangleBorder(
  //                   borderRadius: BorderRadius.circular(12),
  //                 ),
  //                 child: Padding(
  //                   padding: const EdgeInsets.all(16),
  //                   child: Column(
  //                     children: [
  //                       const Row(
  //                         children: [
  //                           Icon(Icons.receipt, size: 18, color: Colors.blueAccent),
  //                           SizedBox(width: 8),
  //                           Text(
  //                             "Ringkasan Pesanan",
  //                             style: TextStyle(
  //                               fontWeight: FontWeight.bold,
  //                               fontSize: 16,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                       const SizedBox(height: 12),
  //                       Row(
  //                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                         children: [
  //                           const Text("Total Belanja:", style: TextStyle(color: Colors.grey)),
  //                           Text(
  //                             formatRupiah.format(total),
  //                             style: const TextStyle(
  //                               fontWeight: FontWeight.bold,
  //                               fontSize: 18,
  //                               color: Colors.blueAccent,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ),
  //               const SizedBox(height: 20),

  //               // Customer Information
  //               const Text(
  //                 "Informasi Customer",
  //                 style: TextStyle(
  //                   fontWeight: FontWeight.bold,
  //                   fontSize: 16,
  //                 ),
  //               ),
  //               const SizedBox(height: 12),

  //               TextField(
  //                 controller: _customerNameController,
  //                 decoration: InputDecoration(
  //                   labelText: "Nama Customer",
  //                   hintText: "Masukkan nama customer",
  //                   prefixIcon: const Icon(Icons.person),
  //                   border: OutlineInputBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   focusedBorder: OutlineInputBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                     borderSide: const BorderSide(color: Colors.blueAccent),
  //                   ),
  //                 ),
  //               ),
  //               const SizedBox(height: 12),

  //               TextField(
  //                 controller: _seatNoController,
  //                 decoration: InputDecoration(
  //                   labelText: "Nomor Kursi",
  //                   hintText: "Contoh: KURSI-01",
  //                   prefixIcon: const Icon(Icons.chair),
  //                   border: OutlineInputBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   focusedBorder: OutlineInputBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                     borderSide: const BorderSide(color: Colors.blueAccent),
  //                   ),
  //                 ),
  //               ),
  //               const SizedBox(height: 20),

  //               // Cash Input
  //               const Text(
  //                 "Pembayaran Cash",
  //                 style: TextStyle(
  //                   fontWeight: FontWeight.bold,
  //                   fontSize: 16,
  //                 ),
  //               ),
  //               const SizedBox(height: 12),

  //               TextField(
  //                 controller: _cashController,
  //                 keyboardType: TextInputType.number,
  //                 decoration: InputDecoration(
  //                   labelText: "Nominal Cash",
  //                   hintText: "Masukkan jumlah uang customer",
  //                   prefixIcon: const Icon(Icons.attach_money),
  //                   border: OutlineInputBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   focusedBorder: OutlineInputBorder(
  //                     borderRadius: BorderRadius.circular(12),
  //                     borderSide: const BorderSide(color: Colors.blueAccent),
  //                   ),
  //                   suffixIcon: _cashController.text.isNotEmpty
  //                       ? IconButton(
  //                           icon: const Icon(Icons.calculate, color: Colors.blueAccent),
  //                           onPressed: _calculateChange,
  //                         )
  //                       : null,
  //                 ),
  //                 onChanged: (value) {
  //                   setState(() {});
  //                 },
  //               ),
  //               const SizedBox(height: 8),

  //               // Change Calculation
  //               if (_cashController.text.isNotEmpty)
  //                 _buildChangeCalculation(),
  //               const SizedBox(height: 24),

  //               // Action Buttons
  //               Row(
  //                 children: [
  //                   Expanded(
  //                     child: OutlinedButton(
  //                       onPressed: _isProcessingPayment ? null : () => Navigator.pop(context),
  //                       style: OutlinedButton.styleFrom(
  //                         padding: const EdgeInsets.symmetric(vertical: 16),
  //                         shape: RoundedRectangleBorder(
  //                           borderRadius: BorderRadius.circular(12),
  //                         ),
  //                         side: const BorderSide(color: Colors.grey),
  //                       ),
  //                       child: const Text(
  //                         "Batal",
  //                         style: TextStyle(color: Colors.grey),
  //                       ),
  //                     ),
  //                   ),
  //                   const SizedBox(width: 16),
  //                   Expanded(
  //                     child: ElevatedButton(
  //                       onPressed: _isProcessingPayment || _cashController.text.isEmpty
  //                           ? null
  //                           : () {
  //                               final cashAmount = double.tryParse(_cashController.text.replaceAll('.', '')) ?? 0;
  //                               _processPaymentToBackend(cashAmount);
  //                               Navigator.pop(context);
  //                             },
  //                       style: ElevatedButton.styleFrom(
  //                         backgroundColor: Colors.blueAccent,
  //                         foregroundColor: Colors.white,
  //                         padding: const EdgeInsets.symmetric(vertical: 16),
  //                         shape: RoundedRectangleBorder(
  //                           borderRadius: BorderRadius.circular(12),
  //                         ),
  //                         elevation: 2,
  //                       ),
  //                       child: _isProcessingPayment
  //                           ? const SizedBox(
  //                               height: 20,
  //                               width: 20,
  //                               child: CircularProgressIndicator(
  //                                 strokeWidth: 2,
  //                                 color: Colors.white,
  //                               ),
  //                             )
  //                           : const Row(
  //                               mainAxisAlignment: MainAxisAlignment.center,
  //                               children: [
  //                                 Icon(Icons.payment, size: 20),
  //                                 SizedBox(width: 8),
  //                                 Text(
  //                                   "Proses Bayar",
  //                                   style: TextStyle(fontWeight: FontWeight.bold),
  //                                 ),
  //                               ],
  //                             ),
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ],
  //           ),
  //         ),
  //       );
  //     },
  //   );
  // }

  // Widget _buildChangeCalculation() {
  //   final cashAmount = double.tryParse(_cashController.text.replaceAll('.', '')) ?? 0;
  //   final change = cashAmount - total;
    
  //   return Container(
  //     padding: const EdgeInsets.all(12),
  //     decoration: BoxDecoration(
  //       color: change >= 0 ? Colors.green.shade50 : Colors.red.shade50,
  //       borderRadius: BorderRadius.circular(8),
  //       border: Border.all(
  //         color: change >= 0 ? Colors.green.shade100 : Colors.red.shade100,
  //       ),
  //     ),
  //     child: Row(
  //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //       children: [
  //         Text(
  //           change >= 0 ? "Kembalian" : "Kekurangan",
  //           style: TextStyle(
  //             fontWeight: FontWeight.bold,
  //             color: change >= 0 ? Colors.green : Colors.red,
  //           ),
  //         ),
  //         Text(
  //           formatRupiah.format(change.abs()),
  //           style: TextStyle(
  //             fontWeight: FontWeight.bold,
  //             fontSize: 16,
  //             color: change >= 0 ? Colors.green : Colors.red,
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  
  
  void _calculateChange() {
    setState(() {});
  }

  void _showSuccessDialog(double cashAmount, double change) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 16,
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 50,
                ),
              ),
              const SizedBox(height: 20),

              // Success Title
              const Text(
                "Pembayaran Berhasil! 🎉",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Transaction Details Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildDetailRow("Customer", _customerNameController.text),
                      _buildDetailRow("Kursi", _seatNoController.text),
                      const Divider(),
                      _buildDetailRow("Total Belanja", formatRupiah.format(total)),
                      _buildDetailRow("Cash", formatRupiah.format(cashAmount)),
                      _buildDetailRow(
                        "Kembalian",
                        formatRupiah.format(change),
                        isHighlighted: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _customerNameController.clear();
                    _cashController.clear();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Selesai",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isHighlighted ? 16 : 14,
              color: isHighlighted ? Colors.blueAccent : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // --- UI: Bottom Sheet Keranjang untuk Mobile ---
  void _showMobileCartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return _CartSection(
              cart: cart,
              formatRupiah: formatRupiah,
              onRemoveItem: (prdId) {
                setModalState(() {
                  removeFromCart(prdId);
                });
                setState(() {});
              },
              onUpdateQuantity: (item, newQty) {
                setModalState(() {
                  final productStock = products.firstWhere((p) => p['prd_id'] == item['prd_id'])['qty_stock'];
                  if (newQty > 0) {
                    if (newQty <= productStock) {
                      item['qty'] = newQty;
                    } else {
                       _showSnackBar('Stok maksimal sudah tercapai!', isError: true);
                    }
                  } else {
                    cart.removeWhere((i) => i['prd_id'] == item['prd_id']);
                    _showSnackBar('Item dihapus dari keranjang');
                  }
                });
                setState(() {});
              },
              onClearCart: () {
                setModalState(() {
                  clearCart();
                });
                Navigator.pop(context);
              },
              onCharge: () {
                Navigator.pop(context);
                _showChargeDialog();
              },
              total: total,
            );
          },
        );
      },
    );
  }

  // --- UI: Widget Utama ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Mie Gacoan POS', style: TextStyle(color: Colors.black87)),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 1,
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh, color: Colors.blueAccent),
              onPressed: fetchProducts,
              tooltip: 'Muat ulang data'),
          const SizedBox(width: 8),
          IconButton(
              icon: const Icon(Icons.home, color: Colors.blueAccent),
              onPressed: () {},
              tooltip: 'Home'),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading && products.isEmpty
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : LayoutBuilder(
              builder: (context, constraints) {
                final bool isMobile = constraints.maxWidth < kTabletBreakpoint;
                final bool isDesktop = constraints.maxWidth >= kDesktopBreakpoint;

                if (isMobile) {
                  return _ProductSection(
                    products: products,
                    searchController: _searchController,
                    searchQuery: _searchQuery,
                    onSearchChanged: (val) {
                      setState(() => _searchQuery = val.trim().toLowerCase());
                    },
                    onAddToCart: addToCart,
                    formatRupiah: formatRupiah,
                    isLoading: _isLoading,
                    errorMessage: _errorMessage,
                  );
                }

                return Row(
                  children: [
                    Expanded(
                      flex: isDesktop ? 7 : 6,
                      child: _ProductSection(
                        products: products,
                        searchController: _searchController,
                        searchQuery: _searchQuery,
                        onSearchChanged: (val) {
                          setState(() => _searchQuery = val.trim().toLowerCase());
                        },
                        onAddToCart: addToCart,
                        formatRupiah: formatRupiah,
                        isLoading: _isLoading,
                        errorMessage: _errorMessage,
                      ),
                    ),
                    Container(width: 1, color: Colors.grey.shade300),
                    Expanded(
                      flex: isDesktop ? 4 : 5,
                      child: _CartSection(
                        cart: cart,
                        formatRupiah: formatRupiah,
                        onRemoveItem: removeFromCart,
                        onUpdateQuantity: updateCartQuantity,
                        onClearCart: clearCart,
                        onCharge: _showChargeDialog,
                        total: total,
                      ),
                    ),
                  ],
                );
              },
            ),
      floatingActionButton: MediaQuery.of(context).size.width < kTabletBreakpoint
          ? FloatingActionButton.extended(
              onPressed: () => _showMobileCartSheet(context),
              icon: const Icon(Icons.shopping_cart),
              label: Text(cart.isEmpty ? 'Keranjang' : '(${cart.length}) Keranjang'),
              backgroundColor: Colors.blueAccent,
            )
          : null,
    );
  }
}

// =========================================================================
// WIDGET MODULAR: SECTION PRODUK (Tetap sama seperti sebelumnya)
// =========================================================================

class _ProductSection extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final Function(Map<String, dynamic>) onAddToCart;
  final NumberFormat formatRupiah;
  final bool isLoading;
  final String errorMessage;

  const _ProductSection({
    required this.products,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onAddToCart,
    required this.formatRupiah,
    required this.isLoading,
    required this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final filteredProducts = products.where((p) =>
        searchQuery.isEmpty ||
        (p['name']?.toLowerCase().contains(searchQuery) ?? false));

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              prefixIcon: const Icon(Icons.search),
              contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
              ),
            ),
            onChanged: onSearchChanged,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _buildContent(filteredProducts),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(Iterable<Map<String, dynamic>> filteredProducts) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
    }
    if (errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.orange, size: 50),
            const SizedBox(height: 16),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.orange, fontSize: 16),
            ),
          ],
        ),
      );
    }
    if (filteredProducts.isEmpty) {
      return const Center(
        child: Text(
          "Produk tidak ditemukan.",
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }
    return SingleChildScrollView(
      child: ResponsiveGridRow(
        children: filteredProducts.map((p) {
          return ResponsiveGridCol(
            lg: 3, md: 4, sm: 6, xs: 12,
            child: _ProductCard(
              product: p,
              formatRupiah: formatRupiah,
              onTap: () => onAddToCart(p),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// -------------------------------------------------------------------------
// WIDGET MODULAR: KARTU PRODUK (Tetap sama seperti sebelumnya)
// -------------------------------------------------------------------------

class _ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final NumberFormat formatRupiah;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.formatRupiah,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isNew = product['type'] == 'New';
    final int stock = product['qty_stock'] is int ? product['qty_stock'] : int.tryParse(product['qty_stock']?.toString() ?? '0') ?? 0;
    final bool isOutOfStock = stock <= 0;
    
    return Card(
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: isOutOfStock ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ColorFiltered(
                      colorFilter: isOutOfStock
                          ? const ColorFilter.mode(Colors.grey, BlendMode.saturation)
                          : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                      child: Image.asset(
                        product['image'] ?? 'assets/miegacoan.png',
                        height: 120,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 120,
                          color: Colors.grey[300],
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.fastfood, size: 40, color: Colors.grey),
                                SizedBox(height: 8),
                                Text('Mie Gacoan', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isNew && !isOutOfStock)
                    Positioned(
                      top: 6, left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("NEW", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  if (isOutOfStock)
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "STOK HABIS",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(product['name'] ?? '---',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 4),
              Text(
                formatRupiah.format(product['price']),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Stok: ${product['qty_stock']}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isOutOfStock ? Colors.red : Colors.grey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_shopping_cart, size: 16),
                label: const Text("Tambah"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isOutOfStock ? Colors.grey : Colors.blueAccent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 36),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: isOutOfStock ? null : onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// WIDGET MODULAR: SECTION KERANJANG (Tetap sama seperti sebelumnya)
// =========================================================================

class _CartSection extends StatelessWidget {
  final List<Map<String, dynamic>> cart;
  final NumberFormat formatRupiah;
  final Function(int) onRemoveItem;
  final Function(Map<String, dynamic>, int) onUpdateQuantity;
  final VoidCallback onClearCart;
  final VoidCallback onCharge;
  final double total;

  const _CartSection({
    required this.cart,
    required this.formatRupiah,
    required this.onRemoveItem,
    required this.onUpdateQuantity,
    required this.onClearCart,
    required this.onCharge,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final double padding = MediaQuery.of(context).size.width < kTabletBreakpoint ? 20 : 16;
    
    return Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("🛒 Keranjang Belanja", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
          const Divider(thickness: 1.5, height: 20),
          Flexible(
            child: cart.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.shopping_cart_outlined, size: 50, color: Colors.grey),
                          SizedBox(height: 8),
                          Text("Keranjang masih kosong.", style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: cart.length,
                    itemBuilder: (context, index) {
                      final item = cart[index];
                      return _CartItem(
                        item: item,
                        formatRupiah: formatRupiah,
                        onUpdateQuantity: (newQty) => onUpdateQuantity(item, newQty),
                        onRemove: () => onRemoveItem(item['prd_id']),
                      );
                    },
                  ),
          ),
          const Divider(thickness: 1.2, height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Sub Total", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                Text(formatRupiah.format(total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blueAccent)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.cancel, color: Colors.white, size: 20),
                  label: const Text("Cancel"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: onClearCart,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.payment, color: Colors.white, size: 20),
                  label: const Text("Charge"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: onCharge,
                ),
              ),
            ],
          ),
          SizedBox(height: padding),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------
// WIDGET MODULAR: ITEM KERANJANG (Tetap sama seperti sebelumnya)
// -------------------------------------------------------------------------

class _CartItem extends StatelessWidget {
  final Map<String, dynamic> item;
  final NumberFormat formatRupiah;
  final ValueChanged<int> onUpdateQuantity;
  final VoidCallback onRemove;

  const _CartItem({
    required this.item,
    required this.formatRupiah,
    required this.onUpdateQuantity,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final double price = (item['price'] as num).toDouble();
    final int currentQty = (item['qty'] as num).toInt();
    final double subtotal = price * currentQty;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item['name'] ?? 'Item',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(formatRupiah.format(subtotal), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${formatRupiah.format(price)} x $currentQty', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildQtyButton(
                        icon: Icons.remove,
                        onTap: currentQty > 1 ? () => onUpdateQuantity(currentQty - 1) : onRemove,
                        color: currentQty > 1 ? Colors.redAccent : Colors.grey.shade400,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(currentQty.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      _buildQtyButton(
                        icon: Icons.add,
                        onTap: () => onUpdateQuantity(currentQty + 1),
                        color: Colors.blueAccent,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: onRemove,
                  tooltip: 'Hapus item',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQtyButton({required IconData icon, VoidCallback? onTap, required Color color}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}