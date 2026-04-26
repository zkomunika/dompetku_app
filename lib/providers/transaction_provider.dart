import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../services/api_service.dart';

enum ViewState { idle, loading, error, success }

class TransactionProvider extends ChangeNotifier {
  List<Transaction> _transactions = [];
  Map<String, dynamic> _summary = {};
  ViewState _state = ViewState.idle;
  String? _error;

  // Filter state
  String _filterType = '';
  String _filterStart = '';
  String _filterEnd = '';

  List<Transaction> get transactions => _transactions;
  Map<String, dynamic> get summary => _summary;
  ViewState get state => _state;
  String? get error => _error;
  String get filterType => _filterType;
  String get filterStart => _filterStart;
  String get filterEnd => _filterEnd;

  void setFilter({String? type, String? start, String? end}) {
    if (type != null) _filterType = type;
    if (start != null) _filterStart = start;
    if (end != null) _filterEnd = end;
    loadTransactions();
  }

  void clearFilter() {
    _filterType = '';
    _filterStart = '';
    _filterEnd = '';
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    _state = ViewState.loading;
    _error = null;
    notifyListeners();

    try {
      final data = await ApiService.getTransactions(
        type: _filterType.isEmpty ? null : _filterType,
        startDate: _filterStart.isEmpty ? null : _filterStart,
        endDate: _filterEnd.isEmpty ? null : _filterEnd,
      );

      if (data['success'] == true) {
        _transactions = data['data'];
        _summary = data['summary'];
        _state = ViewState.success;
      } else {
        _error = data['message'];
        _state = ViewState.error;
      }
    } catch (e) {
      _error = 'Gagal memuat transaksi.';
      _state = ViewState.error;
    }
    notifyListeners();
  }

  Future<bool> addTransaction(Map<String, dynamic> body) async {
    final data = await ApiService.addTransaction(body);
    if (data['success'] == true) {
      await loadTransactions();
      return true;
    }
    return false;
  }

  Future<bool> updateTransaction(int id, Map<String, dynamic> body) async {
    final data = await ApiService.updateTransaction(id, body);
    if (data['success'] == true) {
      await loadTransactions();
      return true;
    }
    return false;
  }

  Future<bool> deleteTransaction(int id) async {
    final data = await ApiService.deleteTransaction(id);
    if (data['success'] == true) {
      await loadTransactions();
      return true;
    }
    return false;
  }
}