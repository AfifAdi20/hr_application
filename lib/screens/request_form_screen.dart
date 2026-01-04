import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class RequestFormScreen extends StatefulWidget {
  final String requestType; // 'Cuti', 'Izin', 'Lembur'

  const RequestFormScreen({
    super.key,
    required this.requestType,
  });

  @override
  State<RequestFormScreen> createState() => _RequestFormScreenState();
}

class _RequestFormScreenState extends State<RequestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;
  String? _employeeName;
  String? _employeeEmail;

  @override
  void initState() {
    super.initState();
    _loadEmployeeData();
  }

  Future<void> _loadEmployeeData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _employeeName = prefs.getString('name') ?? 'User';
      _employeeEmail = prefs.getString('email') ?? '';
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        // For single day requests, set end date same as start date
        if (widget.requestType == 'Izin' || widget.requestType == 'Lembur') {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _selectEndDate() async {
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih tanggal mulai terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _submitRequest() async {
    if (_formKey.currentState!.validate()) {
      if (_startDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pilih tanggal terlebih dahulu'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (widget.requestType == 'Cuti' && _endDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pilih tanggal selesai terlebih dahulu'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final token = await AuthStorage.getToken();
        if (token == null || token.isEmpty) {
          throw Exception('Silakan login kembali');
        }

        final url = Uri.parse('${ApiConfig.baseUrl}/api/requests');
        final resp = await http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'type': widget.requestType,
            'startDate': _formatDate(_startDate),
            'endDate': widget.requestType == 'Cuti' ? _formatDate(_endDate) : null,
            'reason': _reasonController.text,
          }),
        );

        final Map<String, dynamic> body =
            jsonDecode(resp.body) as Map<String, dynamic>;

        if (resp.statusCode < 200 || resp.statusCode >= 300) {
          final msg = (body['error'] is Map && (body['error']['message'] != null))
              ? body['error']['message'].toString()
              : 'Gagal mengajukan request';
          throw Exception(msg);
        }

        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Request ${widget.requestType} berhasil diajukan'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true); // Return true to indicate success
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Request ${widget.requestType}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Request Type Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.requestType == 'Cuti'
                      ? Icons.event
                      : widget.requestType == 'Izin'
                          ? Icons.access_time
                          : Icons.work,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 24),
              // Start Date
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: widget.requestType == 'Cuti'
                      ? 'Tanggal Mulai'
                      : 'Tanggal',
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.date_range),
                    onPressed: _selectStartDate,
                  ),
                ),
                controller: TextEditingController(
                  text: _formatDate(_startDate),
                ),
                validator: (value) {
                  if (_startDate == null) {
                    return 'Pilih tanggal terlebih dahulu';
                  }
                  return null;
                },
              ),
              // End Date (only for Cuti)
              if (widget.requestType == 'Cuti') ...[
                const SizedBox(height: 16),
                TextFormField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Tanggal Selesai',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.date_range),
                      onPressed: _selectEndDate,
                    ),
                  ),
                  controller: TextEditingController(
                    text: _formatDate(_endDate),
                  ),
                  validator: (value) {
                    if (_endDate == null) {
                      return 'Pilih tanggal selesai terlebih dahulu';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              // Reason
              TextFormField(
                controller: _reasonController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Alasan',
                  hintText: widget.requestType == 'Cuti'
                      ? 'Masukkan alasan cuti'
                      : widget.requestType == 'Izin'
                          ? 'Masukkan alasan izin'
                          : 'Masukkan alasan lembur',
                  prefixIcon: const Icon(Icons.note),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Alasan tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              // Submit Button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitRequest,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        'Ajukan Request',
                        style: const TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

