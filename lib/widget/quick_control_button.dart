import 'package:flutter/material.dart';

Widget headingWithCircleButton({
  //required String heading2,
  required VoidCallback onPressed,
  double buttonRadius = 40,
 required String  buttonLabel,
 // TextStyle? headingStyle,
  TextStyle?buttonTextStyle,
  Color buttonColor = Colors.blue,
  Color iconColor = Colors.white,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center, // center horizontally
    children: [

    //  SizedBox(height: 8), // spacing between heading and button
      GestureDetector(
        onTap: onPressed,
        child: Container(
          width: buttonRadius * 2,
          height: buttonRadius * 2,
          decoration: BoxDecoration(
            color: buttonColor,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              buttonLabel,
              style: buttonTextStyle ??
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
      // Text(
      //   heading2,
      //   style: headingStyle ?? const TextStyle(
      //     fontWeight: FontWeight.bold,
      //     fontSize: 16,
      //   ),
      // ),
    ],
  );
}
