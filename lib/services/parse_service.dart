import 'package:parse_server_sdk_flutter/parse_server_sdk.dart';

class ParseService {
  static Future<ParseUser?> register(String email, String password) async {
    final user = ParseUser.createUser(email, password, email);
    final response = await user.signUp();
    if (response.success) return ParseUser(email, password, email);
    return null;
  }

  static Future<ParseUser?> login(String email, String password) async {
    final user = ParseUser(email, password, email);
    final response = await user.login();
    if (response.success) return response.result as ParseUser;
    return null;
  }

  static Future<void> logout() async {
    final user = await ParseUser.currentUser() as ParseUser?;
    if (user != null) await user.logout();
  }

  static Future<bool> createTask(
    String title, 
    String description, {
    String priority = 'Medium',
    DateTime? dueDate,
  }) async {
    final user = await ParseUser.currentUser() as ParseUser?;
    if (user == null) return false;

    final task = ParseObject('Task')
      ..set('title', title)
      ..set('description', description)
      ..set('owner', user.objectId)
      ..set('completed', false)
      ..set('priority', priority);
    
    if (dueDate != null) {
      task.set('dueDate', dueDate);
    }

    final response = await task.save();
    return response.success ?? false;
  }

  static Future<List<ParseObject>> getTasks() async {
    final user = await ParseUser.currentUser() as ParseUser?;
    if (user == null) return [];

    final query = QueryBuilder<ParseObject>(ParseObject('Task'))
      ..whereEqualTo('owner', user.objectId)
      ..orderByDescending('createdAt');

    final response = await query.query();
    if (response.success && response.results != null) {
      return List<ParseObject>.from(response.results!);
    }
    return [];
  }

  static Future<bool> updateTask(
    ParseObject task, {
    String? title, 
    String? description, 
    bool? completed,
    String? priority,
    DateTime? dueDate,
  }) async {
    if (title != null) task.set('title', title);
    if (description != null) task.set('description', description);
    if (completed != null) task.set('completed', completed);
    if (priority != null) task.set('priority', priority);
    if (dueDate != null) task.set('dueDate', dueDate);
    
    final response = await task.save();
    return response.success ?? false;
  }

  static Future<bool> deleteTask(ParseObject task) async {
    final response = await task.delete();
    return response.success ?? false;
  }

  static Future<Map<String, int>> getTaskStats() async {
    final tasks = await getTasks();
    int total = tasks.length;
    int completed = tasks.where((t) => t.get<bool>('completed') == true).length;
    int pending = total - completed;
    
    return {
      'total': total,
      'completed': completed,
      'pending': pending,
    };
  }
}
