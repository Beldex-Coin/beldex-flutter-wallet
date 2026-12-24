import 'dart:io';

import 'package:beldex_wallet/src/swap/exchange/base_exchange_service.dart';
import 'package:beldex_wallet/src/swap/exchange/exchange_manager.dart';
import 'package:beldex_wallet/src/swap/model/validate_address_model.dart';
import 'package:flutter/cupertino.dart';

class ValidateAddressProvider with ChangeNotifier {
  ValidateAddressResult? data;

  bool loading = true;
  bool _disposed = false;

  /// Only the answer to the latest request is used.
  int _request = 0;
  BaseExchangeService? _service;
  String recipientAddress = '';
  bool successState = true;
  String errorMessage = '';
  String? _error;
  String? get error => _error;

  void validateAddressData(context, Map<String, String> params) async {
    final request = ++_request;
    loading = true;
    _error = null;
    try {
      _service = ExchangeManager.selectedService;
      if (_service == null) {
        return;
      }
      final currency = params['currency'] ?? '';
      final address = params['address'] ?? '';
      final network = params['network'] ?? '';
      final memo = params['extraId'];
      final response = await _service!.validateAddress(
        currency: currency,
        network: network,
        address: address,
        memo: memo,
      );
      if (request != _request) return;
      data = response;
      setSuccessState(response?.result ?? false);
    } on SocketException catch (e) {
      print('validate address api SocketException: Failed to connect: $e');
    } catch (e) {
      if (request != _request) return;
      print('validate address api Unexpected error: $e');
      data = null;
      setSuccessState(false);
    } finally {
      if (request == _request) {
        loading = false;
        if (!_disposed) notifyListeners();
      }
    }
  }

  /// Forgets the last check, for an emptied field.
  void clear() {
    _request++;
    data = null;
    loading = false;
    successState = true;
    errorMessage = '';
    notifyListeners();
  }

  void setRecipientAddress(address){
    recipientAddress = address;
    if(_disposed) return ;
    notifyListeners();
  }

  String getRecipientAddress(){
    return recipientAddress;
  }

  void setSuccessState(state){
    if (successState == state) return;
    successState = state;
    if(_disposed) return ;
    notifyListeners();
  }

  bool getSuccessState(){
    return successState;
  }

  void setErrorMessage(message){
    if (errorMessage == message) return;
    errorMessage = message;
    if(_disposed) return ;
    notifyListeners();
  }

  String getErrorMessage(){
    return errorMessage;
  }

  @override
  void dispose() {
    try {
      _disposed = true;
      super.dispose();
    } catch(ex) {
      print("Exception-> $ex");
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }
}

class RefundValidateAddressProvider with ChangeNotifier {
  ValidateAddressResult? data;

  bool loading = true;
  bool _disposed = false;

  /// Only the answer to the latest request is used.
  int _request = 0;
  BaseExchangeService? _service;
  String recipientAddress = '';
  bool successState = true;
  String errorMessage = '';
  String? _error;
  String? get error => _error;

  void validateAddressData(context, Map<String, String> params) async {
    final request = ++_request;
    loading = true;
    _error = null;
    try {
      _service = ExchangeManager.selectedService;
      if (_service == null) {
        return;
      }
      final currency = params['currency'] ?? '';
      final address = params['address'] ?? '';
      final network = params['network'] ?? '';
      final memo = params['extraId'];
      final response = await _service!.validateAddress(
        currency: currency,
        network: network,
        address: address,
        memo: memo,
      );
      if (request != _request) return;
      data = response;
      setSuccessState(response?.result ?? false);
    } on SocketException catch (e) {
      print('refund validate address SocketException: $e');
    } catch (e) {
      if (request != _request) return;
      print('refund validate address error: $e');
      data = null;
      setSuccessState(false);
    } finally {
      if (request == _request) {
        loading = false;
        if (!_disposed) notifyListeners();
      }
    }
  }

  /// Forgets the last check, for an emptied field.
  void clear() {
    _request++;
    data = null;
    loading = false;
    successState = true;
    errorMessage = '';
    notifyListeners();
  }

  void setRecipientAddress(address){
    recipientAddress = address;
    if(_disposed) return ;
    notifyListeners();
  }

  String getRecipientAddress(){
    return recipientAddress;
  }

  void setSuccessState(state){
    if (successState == state) return;
    successState = state;
    if(_disposed) return ;
    notifyListeners();
  }

  bool getSuccessState(){
    return successState;
  }

  void setErrorMessage(message){
    if (errorMessage == message) return;
    errorMessage = message;
    if(_disposed) return ;
    notifyListeners();
  }

  String getErrorMessage(){
    return errorMessage;
  }

  @override
  void dispose() {
    try {
      _disposed = true;
      super.dispose();
    } catch(ex) {
      print("Exception-> $ex");
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }
}
