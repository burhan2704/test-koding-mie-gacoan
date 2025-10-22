import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_otp_text_field/flutter_otp_text_field.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xmor_display/pages/transaction.dart';

class Otppage extends StatefulWidget {
  const Otppage({super.key});

  @override
  State<Otppage> createState() => _OtppageState();
}

class _OtppageState extends State<Otppage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Colors.blueAccent,
      body: Container(
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.3),
            Text(
              "Cashier Code",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 28,
              ),
            ),
            Text(
              "Enter your cashier code here.\nyou can generate cashier code at our POS system",
              style: TextStyle(
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 30),
            OtpTextField(
              numberOfFields: 6,
              borderColor: Color(0xFF512DA8),
              showFieldAsBox: true,
              margin: EdgeInsets.only(right: 20),
              fieldWidth: 60,
              fieldHeight: 100,
              clearText: true,
              autoFocus: true,
              textStyle: TextStyle(
                fontWeight: FontWeight.bold,
              ),
              onCodeChanged: (String code) {
                //handle validation or checks here
              },
              //runs when every textfield is filled
              onSubmit: (String verificationCode) async {
                EasyLoading.show(status: 'loading...');

                // Dummy check kode cashier
                await Future.delayed(Duration(seconds: 1)); // Simulasi loading
                EasyLoading.dismiss();

                print('Kode yang dimasukkan: "' + verificationCode + '"');
                if (verificationCode.trim() == '111111') {
                  final SharedPreferences prefs =
                      await SharedPreferences.getInstance();
                  await prefs.setString('cashier_code', verificationCode.trim());

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (BuildContext context) => TransactionpageDummy(),
                    ),
                    (Route<dynamic> route) => false,
                  );

                  print('Dummy cashier code valid: 111111');
                } else {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: Text("Opps!"),
                        content: Text(
                            'Code tidak di temukan. Periksa kembali kode cashier anda'),
                      );
                    },
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
