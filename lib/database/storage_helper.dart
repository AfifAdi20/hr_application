import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/employee_model.dart';
import '../models/request_model.dart';
import 'database_helper.dart';

class StorageHelper {
  static final StorageHelper instance = StorageHelper._init();
  static const String _employeesKey = 'employees_list';
  static const String _employeeIdCounterKey = 'employee_id_counter';
  static const String _requestsKey = 'requests_list';
  static const String _requestIdCounterKey = 'request_id_counter';

  StorageHelper._init();

  // Insert employee
  Future<int> insertEmployee(Employee employee) async {
    if (kIsWeb) {
      return await _insertEmployeeWeb(employee);
    } else {
      return await DatabaseHelper.instance.insertEmployee(employee);
    }
  }

  // Insert employee for web (using SharedPreferences)
  Future<int> _insertEmployeeWeb(Employee employee) async {
    final prefs = await SharedPreferences.getInstance();
    final employeesJson = prefs.getStringList(_employeesKey) ?? [];
    
    // Get next ID
    int nextId = prefs.getInt(_employeeIdCounterKey) ?? 0;
    nextId++;
    await prefs.setInt(_employeeIdCounterKey, nextId);
    
    // Create employee with ID
    final employeeWithId = employee.copyWith(id: nextId);
    final employeeMap = employeeWithId.toMap();
    
    // Convert map to JSON string using dart:convert
    final employeeJson = jsonEncode(employeeMap);
    employeesJson.add(employeeJson);
    
    await prefs.setStringList(_employeesKey, employeesJson);
    return nextId;
  }

  // Get all employees
  Future<List<Employee>> getAllEmployees() async {
    if (kIsWeb) {
      return await _getAllEmployeesWeb();
    } else {
      return await DatabaseHelper.instance.getAllEmployees();
    }
  }

  // Get all employees for web
  Future<List<Employee>> _getAllEmployeesWeb() async {
    final prefs = await SharedPreferences.getInstance();
    final employeesJson = prefs.getStringList(_employeesKey) ?? [];
    
    return employeesJson.map((json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return Employee.fromMap(map);
    }).toList();
  }

  // Get employee by email
  Future<Employee?> getEmployeeByEmail(String email) async {
    if (kIsWeb) {
      return await _getEmployeeByEmailWeb(email);
    } else {
      return await DatabaseHelper.instance.getEmployeeByEmail(email);
    }
  }

  // Get employee by email for web
  Future<Employee?> _getEmployeeByEmailWeb(String email) async {
    final employees = await _getAllEmployeesWeb();
    try {
      return employees.firstWhere((emp) => emp.email == email);
    } catch (e) {
      return null;
    }
  }

  // Verify login
  Future<Employee?> verifyLogin(String email, String password) async {
    if (kIsWeb) {
      return await _verifyLoginWeb(email, password);
    } else {
      return await DatabaseHelper.instance.verifyLogin(email, password);
    }
  }

  // Verify login for web
  Future<Employee?> _verifyLoginWeb(String email, String password) async {
    final employees = await _getAllEmployeesWeb();
    try {
      return employees.firstWhere(
        (emp) => emp.email == email && emp.password == password,
      );
    } catch (e) {
      return null;
    }
  }

  // Check if email exists
  Future<bool> emailExists(String email) async {
    if (kIsWeb) {
      return await _emailExistsWeb(email);
    } else {
      return await DatabaseHelper.instance.emailExists(email);
    }
  }

  // Check if email exists for web
  Future<bool> _emailExistsWeb(String email) async {
    final employee = await _getEmployeeByEmailWeb(email);
    return employee != null;
  }

  // Update employee
  Future<bool> updateEmployee(Employee employee) async {
    if (kIsWeb) {
      return await _updateEmployeeWeb(employee);
    } else {
      // For non-web, you can add SQLite update later
      return await _updateEmployeeWeb(employee);
    }
  }

  // Update employee for web
  Future<bool> _updateEmployeeWeb(Employee employee) async {
    final prefs = await SharedPreferences.getInstance();
    final employeesJson = prefs.getStringList(_employeesKey) ?? [];
    
    final updatedEmployees = employeesJson.map((json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final emp = Employee.fromMap(map);
      if (emp.id == employee.id) {
        return jsonEncode(employee.toMap());
      }
      return json;
    }).toList();
    
    return await prefs.setStringList(_employeesKey, updatedEmployees);
  }

  // ========== REQUEST METHODS ==========

  // Insert request
  Future<int> insertRequest(Request request) async {
    if (kIsWeb) {
      return await _insertRequestWeb(request);
    } else {
      // For non-web, we'll also use SharedPreferences for now
      // You can add SQLite support later if needed
      return await _insertRequestWeb(request);
    }
  }

  // Insert request for web (using SharedPreferences)
  Future<int> _insertRequestWeb(Request request) async {
    final prefs = await SharedPreferences.getInstance();
    final requestsJson = prefs.getStringList(_requestsKey) ?? [];
    
    // Get next ID
    int nextId = prefs.getInt(_requestIdCounterKey) ?? 0;
    nextId++;
    await prefs.setInt(_requestIdCounterKey, nextId);
    
    // Create request with ID
    final requestWithId = request.copyWith(id: nextId);
    final requestMap = requestWithId.toMap();
    
    // Convert map to JSON string
    final requestJson = jsonEncode(requestMap);
    requestsJson.add(requestJson);
    
    await prefs.setStringList(_requestsKey, requestsJson);
    return nextId;
  }

  // Get all requests
  Future<List<Request>> getAllRequests() async {
    if (kIsWeb) {
      return await _getAllRequestsWeb();
    } else {
      return await _getAllRequestsWeb();
    }
  }

  // Get all requests for web
  Future<List<Request>> _getAllRequestsWeb() async {
    final prefs = await SharedPreferences.getInstance();
    final requestsJson = prefs.getStringList(_requestsKey) ?? [];
    
    if (requestsJson.isEmpty) return [];
    
    return requestsJson.map((json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return Request.fromMap(map);
    }).toList();
  }

  // Get requests by status
  Future<List<Request>> getRequestsByStatus(String status) async {
    final allRequests = await getAllRequests();
    return allRequests.where((req) => req.status == status).toList();
  }

  // Update request status
  Future<bool> updateRequestStatus(int id, String status) async {
    if (kIsWeb) {
      return await _updateRequestStatusWeb(id, status);
    } else {
      return await _updateRequestStatusWeb(id, status);
    }
  }

  // Update request status for web
  Future<bool> _updateRequestStatusWeb(int id, String status) async {
    final prefs = await SharedPreferences.getInstance();
    final requestsJson = prefs.getStringList(_requestsKey) ?? [];
    
    final updatedRequests = requestsJson.map((json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final request = Request.fromMap(map);
      if (request.id == id) {
        return jsonEncode(request.copyWith(status: status).toMap());
      }
      return json;
    }).toList();
    
    return await prefs.setStringList(_requestsKey, updatedRequests);
  }

  // Delete request
  Future<bool> deleteRequest(int id) async {
    if (kIsWeb) {
      return await _deleteRequestWeb(id);
    } else {
      return await _deleteRequestWeb(id);
    }
  }

  // Delete request for web
  Future<bool> _deleteRequestWeb(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final requestsJson = prefs.getStringList(_requestsKey) ?? [];
    
    final updatedRequests = requestsJson.where((json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final request = Request.fromMap(map);
      return request.id != id;
    }).toList();
    
    return await prefs.setStringList(_requestsKey, updatedRequests);
  }

}

