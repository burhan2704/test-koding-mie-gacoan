import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:xmor_display/pages/otp-page.dart';

class Transactionpage extends StatefulWidget {
  const Transactionpage({super.key});

  @override
  State<Transactionpage> createState() => _TransactionpageState();
}

class _TransactionpageState extends State<Transactionpage> {
  String _cashierCode = ''; // Variabel untuk menyimpan kode kasir

  String header1 = "";
  String header2 = "";

  final formatRupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _loadCashierCode(); // Muat kode kasir saat halaman diinisialisasi
  }

  // Fungsi untuk memuat kode kasir dari SharedPreferences
  void _loadCashierCode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _cashierCode = prefs.getString('cashier_code') ?? '';
    });
  }

  // Stream untuk koleksi barcode yang difilter
  Stream<QuerySnapshot> _getBarcodeStream() {
    if (_cashierCode.isEmpty) {
      return Stream.empty(); // Mengembalikan stream kosong jika kode belum dimuat
    }
    return FirebaseFirestore.instance
        .collection('barcode')
        .where('display', isEqualTo: _cashierCode)
        .snapshots();
  }

  // Stream untuk koleksi display yang difilter
  Stream<QuerySnapshot> _getDisplayStream() {
    if (_cashierCode.isEmpty) {
      return Stream.empty(); // Mengembalikan stream kosong jika kode belum dimuat
    }
    // Mengambil dokumen tunggal dari koleksi 'display' berdasarkan ID
    return FirebaseFirestore.instance
        .collection('display')
        .where(FieldPath.documentId, isEqualTo: _cashierCode)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveGridRow(
            children: [
              ResponsiveGridCol(
                xs: 12,
                lg: 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: Colors.grey.shade400,
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                header1,
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 4),
                              Text(
                                header2,
                                style: TextStyle(color: Colors.grey.shade700),
                                textAlign: TextAlign.center,
                              ),
                              Divider(height: 24, thickness: 1),
                              ResponsiveGridRow(
                                children: [
                                  ResponsiveGridCol(
                                    lg: 8,
                                    child: Text("Product", style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  ResponsiveGridCol(
                                    lg: 1,
                                    child: Text("QTY", textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  ResponsiveGridCol(
                                    lg: 3,
                                    child: Text("Price", textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: 20),
                      Container(
                        height: screenHeight * 0.60,
                        // Menggunakan stream yang sudah difilter
                        child: StreamBuilder<QuerySnapshot>(
                          stream: _getBarcodeStream(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) return Text('Error loading data');
                            if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());

                            final docs = snapshot.data!.docs
                                .where((doc) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  final product = data['product']?.toString().trim();
                                  return product != null && product.isNotEmpty && product.toUpperCase() != 'N/A';
                                })
                                .toList();

                            return ListView.builder(
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final data = docs[index].data() as Map<String, dynamic>;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4),
                                  child: ResponsiveGridRow(
                                    children: [
                                      ResponsiveGridCol(
                                        lg: 8,
                                        child: Text(data['product']),
                                      ),
                                      ResponsiveGridCol(
                                        lg: 1,
                                        child: Text("${data['qty']}", textAlign: TextAlign.end),
                                      ),
                                      ResponsiveGridCol(
                                        lg: 3,
                                        child: Text(
                                          formatRupiah.format(double.tryParse(data['price'].toString()) ?? 0),
                                          textAlign: TextAlign.end,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      SizedBox(height: 16),
                      Divider(thickness: 1.2),
                      // Menggunakan stream yang sudah difilter
                      StreamBuilder<QuerySnapshot>(
                        stream: _getDisplayStream(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) return Text('Error fetching totals');
                          if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());

                          final docs = snapshot.data!.docs;

                          if (docs.isEmpty) return SizedBox.shrink();

                          final data = docs.first.data() as Map<String, dynamic>;

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (header1 != data['store_name']) {
                              setState(() {
                                header1 = data['store_name'] ?? '';
                                header2 = data['cashier'] != null ? "${data['cashier']} - ${data['shift']} - ${data['station']}" : '';
                              });
                            }
                          });

                          return Card(
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: Colors.grey.shade400,
                                width: 1,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: ResponsiveGridRow(
                                children: [
                                  ResponsiveGridCol(
                                    lg: 6,
                                    child: Text(
                                      "Total Item: ${data['item'] ?? '0'}\nTotal QTY: ${data['qty'] ?? '0'}",
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                    ),
                                  ),
                                  ResponsiveGridCol(
                                    lg: 6,
                                    child: Text(
                                      "Sub Total: ${formatRupiah.format(double.tryParse(data['gross'].toString()) ?? 0)}\n"
                                      "Disc: ${formatRupiah.format(double.tryParse(data['disc'].toString()) ?? 0)}\n"
                                      "Nett: ${formatRupiah.format(double.tryParse(data['nett'].toString()) ?? 0)}",
                                      textAlign: TextAlign.end,
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                          
                        },
                      ),
                      SizedBox(height: 5),
                      InkWell(
                        onTap: () {
                          // set up the buttons
                          Widget cancelButton = TextButton(
                            child: Text("Tidak"),
                            onPressed: () {
                              Navigator.pop(context);
                            },
                          );
                          Widget continueButton = TextButton(
                            child: Text("Reset"),
                            onPressed: () async {
                              final SharedPreferences preferences = await SharedPreferences.getInstance();
                              await preferences.remove("cashier_code");

                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (BuildContext context) => Otppage(),
                                ),
                                (Route<dynamic> route) => false,
                              );
                            },
                          );

                          // set up the AlertDialog
                          AlertDialog alert = AlertDialog(
                            title: Text("Reset?"),
                            content: Text("Apakah kamu yakin akan mereset cashier code?"),
                            actions: [
                              cancelButton,
                              continueButton,
                            ],
                          );

                          // show the dialog
                          showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return alert;
                            },
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12.0),
                          child: Row(
                            children: [
                              Icon(Icons.pin, color: Colors.redAccent),
                              SizedBox(width: 12),
                              Text(
                                "Reset cashier code",
                                style: TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ResponsiveGridCol(
                xs: 12,
                lg: 7,
                child: Container(
                  height: screenHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(20)),
                    image: DecorationImage(
                      image: AssetImage("assets/Online_Shoping_20.jpg"),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}