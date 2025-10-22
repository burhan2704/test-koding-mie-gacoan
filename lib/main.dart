import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xmor_display/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:xmor_display/pages/otp-page.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:xmor_display/pages/transaction.dart';

late final FirebaseApp app;

void main() async {
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(statusBarColor: Colors.white),
  );
  try {
    /** Configuring firebase messaging cloud */
    WidgetsFlutterBinding.ensureInitialized();

    // We store the app and auth to make testing with a named instance easier.
    app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    print("sukses initialize firebase");
  } catch (e) {
    print(e);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  void initState() {
    configLoading();
  }

  void configLoading() {
    EasyLoading.instance
      ..displayDuration = const Duration(seconds: 5)
      ..loadingStyle = EasyLoadingStyle.dark
      ..progressColor = Colors.black
      ..userInteractions = false
      ..dismissOnTap = false;
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      // home: const MyHomePage(title: 'Flutter Demo Home Page'),
      home: MyHomePage(),
      builder: EasyLoading.init(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  Future checkAuthorization() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? cashier_code = prefs.getString('cashier_code');

      Future.delayed(const Duration(milliseconds: 500), () {
        if (cashier_code == null) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (BuildContext context) => TransactionpageDummy()),
            (Route<dynamic> route) => false,
          );
        } else if (cashier_code == "") {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (BuildContext context) => TransactionpageDummy()),
            (Route<dynamic> route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (BuildContext context) => TransactionpageDummy()),
            (Route<dynamic> route) => false,
          );
        }
      });
    } catch (e) {
      print(e);
    }
  }

  @override
  void initState() {
    super.initState();

    this.checkAuthorization();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            CupertinoActivityIndicator(),
            SizedBox(height: 20),
            Text(
              "Mohon tunggu.\nsedang mempersiapkan data...",
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
