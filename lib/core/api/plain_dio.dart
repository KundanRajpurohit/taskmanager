import 'package:dio/dio.dart';
import '../constants/api_constants.dart';

final Dio plainDio = Dio(
  BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
  ),
);
