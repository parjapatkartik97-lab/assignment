import 'package:flutter/material.dart';

import 'local_file_image_io.dart' if (dart.library.html) 'local_file_image_stub.dart' as impl;

Widget localFileImage(String path, {BoxFit fit = BoxFit.cover}) => impl.localFileImage(path, fit: fit);
