import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xmor_display/pages/otp-page.dart';

class Transactionpage extends StatefulWidget {
  const Transactionpage({super.key});

  @override
  State<Transactionpage> createState() => _TransactionpageState();
}

class _TransactionpageState extends State<Transactionpage> {
  final Stream<QuerySnapshot> _usersStream =
      FirebaseFirestore.instance.collection('barcode').snapshots();

  final Stream<QuerySnapshot> _displayStream =
      FirebaseFirestore.instance.collection('display').snapshots();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        child: ResponsiveGridRow(
          children: [
            ResponsiveGridCol(
              xs: 12,
              lg: 5,
              child: Container(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      height: MediaQuery.of(context).size.height * 0.1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            "PT. ABC Sejahtera",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            "Jl. Mahar Martanegara No. 15, Cimahi 40531, Jawa Barat",
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 10),
                          Divider(),
                        ],
                      ),
                    ),
                    ResponsiveGridRow(
                      children: [
                        ResponsiveGridCol(
                          lg: 8,
                          child: Text(
                            "Product",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        ResponsiveGridCol(
                          lg: 1,
                          child: Text(
                            "QTY",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                        ResponsiveGridCol(
                          lg: 3,
                          child: Text(
                            "Price",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    Container(
                      height: MediaQuery.of(context).size.height * 0.61,
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _usersStream,
                        builder: (BuildContext context,
                            AsyncSnapshot<QuerySnapshot> snapshot) {
                          if (snapshot.hasError) {
                            return Text('Something went wrong');
                          }

                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Text("Loading");
                          }

                          return ListView(
                            children: snapshot.data!.docs
                                .map((DocumentSnapshot document) {
                              Map<String, dynamic> data =
                                  document.data()! as Map<String, dynamic>;

                              return ResponsiveGridRow(
                                children: [
                                  ResponsiveGridCol(
                                    lg: 8,
                                    child: Text(data['product']),
                                  ),
                                  ResponsiveGridCol(
                                    lg: 1,
                                    child: Text(
                                      "${data['qty']}",
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                  ResponsiveGridCol(
                                    lg: 3,
                                    child: Text(
                                      "${data['price']}",
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ),
                    Divider(),
                    StreamBuilder<QuerySnapshot>(
                      stream: _displayStream,
                      builder: (BuildContext context,
                          AsyncSnapshot<QuerySnapshot> snapshot) {
                        if (snapshot.hasError) {
                          return Text('Something went wrong');
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Text("Loading");
                        }

                        return Column(
                            children: snapshot.data!.docs
                                .map((DocumentSnapshot document) {
                          Map<String, dynamic> data =
                              document.data()! as Map<String, dynamic>;

                          if (document.id != "123123") return Container();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height:
                                    MediaQuery.of(context).size.height * 0.13,
                                child: ResponsiveGridRow(
                                  children: [
                                    //Total Item
                                    ResponsiveGridCol(
                                      lg: 6,
                                      child: Text(
                                        "Total Item: ${data['item']}\nTotal QTY: ${data['qty']}",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                        textAlign: TextAlign.start,
                                      ),
                                    ),

                                    //SUBTOTAL
                                    ResponsiveGridCol(
                                      lg: 6,
                                      child: Text(
                                        "Sub Total: ${data['gross']}\nDisc: ${data['disc']}\nNett: ${data['nett']}",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                        textAlign: TextAlign.end,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                                      final SharedPreferences preferences =
                                          await SharedPreferences.getInstance();
                                      await preferences.remove("cashier_code");

                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(
                                          builder: (BuildContext context) =>
                                              Otppage(),
                                        ),
                                        (Route<dynamic> route) => false,
                                      );
                                    },
                                  );

                                  // set up the AlertDialog
                                  AlertDialog alert = AlertDialog(
                                    title: Text("Reset?"),
                                    content: Text(
                                        "Apakah kamu yakin akan mereset cashier code?"),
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
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.pin,
                                    ),
                                    SizedBox(width: 12),
                                    Text("Reset cashier code")
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList());
                      },
                    ),
                  ],
                ),
              ),
            ),
            ResponsiveGridCol(
              xs: 12,
              lg: 7,
              child: Container(
                child: Image.asset(
                  "assets/Online_Shoping_20.jpg",
                  height: MediaQuery.of(context).size.height,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
