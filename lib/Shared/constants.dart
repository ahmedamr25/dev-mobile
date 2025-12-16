import 'package:flutter/material.dart';

const decoritionTextfield=InputDecoration(
  hintText: "Enter your Email :",
// To delete borders
  enabledBorder: OutlineInputBorder(borderSide: BorderSide.none,),
  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey,),),
// fillColor: Colors.red,
  filled: false,
  contentPadding:  EdgeInsets.all(8),
);