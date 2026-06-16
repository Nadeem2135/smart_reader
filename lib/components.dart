import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';


class ScaffoldMSG {
  static void show(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}



void FlutterToastMSG(BuildContext context, String msg) {
  Fluttertoast.showToast(
      msg: msg,
      backgroundColor: Color(0xff181818),
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      textColor: Colors.white,
      fontSize: 16.0,
  );

}