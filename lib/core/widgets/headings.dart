

import 'package:flutter/material.dart';

Widget headingWidget({ required String heading,TextStyle? headingStyle,}){
  return  Text(
    heading,
    style: headingStyle ?? const TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 16,
    ),
  );
}


Widget normalTextWidget({ required String heading,TextStyle? headingStyle,}){
  return  Text(
    heading,
    style: headingStyle ?? const TextStyle(
      fontWeight:FontWeight.w400,
      fontSize: 12,
    ),
  );
}