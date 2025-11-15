import 'package:flutter/material.dart';
import 'package:parse_server_sdk_flutter/parse_server_sdk.dart';
import '../services/parse_service.dart';
import 'task_edit_screen.dart';

class TaskListScreen extends StatefulWidget {
  @override
  _TaskListScreenState createState() => _TaskListScreenState();
}
class _TaskListScreenState extends State<TaskListScreen> {
  List<ParseObject> _tasks = [];
  bool _loading = true;
  String? _userEmail;
  Map<String, int> _stats = {'total': 0, 'completed': 0, 'pending': 0};

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _fetch();
  }

  Future<void> _loadUserInfo() async {
    final user = await ParseUser.currentUser() as ParseUser?;
    if (user != null) {
      setState(() {
        _userEmail = user.get<String>('email') ?? user.username ?? 'User';
      });
    }
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; });
    final list = await ParseService.getTasks();
    final stats = await ParseService.getTaskStats();
    setState(() { 
      _tasks = list; 
      _stats = stats;
      _loading = false; 
    });
  }

  void _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Logout'),
        content: Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Logout'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      await ParseService.logout();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logged out successfully')),
      );
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  void _delete(ParseObject task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Task'),
        content: Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      final ok = await ParseService.deleteTask(task);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Task deleted'),
            backgroundColor: Colors.green,
          ),
        );
        _fetch();
      }
    }
  }

  void _toggleCompleted(ParseObject task) async {
    final cur = task.get<bool>('completed') ?? false;
    final ok = await ParseService.updateTask(task, completed: !cur);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cur ? 'Task marked as pending' : 'Task completed! 🎉'),
          duration: Duration(seconds: 1),
        ),
      );
      _fetch();
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Tasks'),
            if (_userEmail != null)
              Text(
                _userEmail!,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => TaskEditScreen()),
          );
          _fetch();
        },
        icon: Icon(Icons.add),
        label: Text('Add Task'),
      ),
      body: RefreshIndicator(
        onRefresh: _fetch,
        child: _loading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Statistics Cards
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _buildStatCard(
                        'Total',
                        '${_stats['total']}',
                        Icons.list_alt,
                        Colors.blue,
                      ),
                      SizedBox(width: 8),
                      _buildStatCard(
                        'Completed',
                        '${_stats['completed']}',
                        Icons.check_circle,
                        Colors.green,
                      ),
                      SizedBox(width: 8),
                      _buildStatCard(
                        'Pending',
                        '${_stats['pending']}',
                        Icons.pending,
                        Colors.orange,
                      ),
                    ],
                  ),
                ),
                // Task List
                Expanded(
                  child: _tasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.task_alt,
                              size: 80,
                              color: Colors.grey[300],
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No tasks yet',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tap + to create your first task',
                              style: TextStyle(
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _tasks.length,
                        itemBuilder: (ctx, i) {
                          final task = _tasks[i];
                          final title = task.get<String>('title') ?? '';
                          final description = task.get<String>('description') ?? '';
                          final completed = task.get<bool>('completed') ?? false;
                          final priority = task.get<String>('priority') ?? 'Medium';
                          final dueDate = task.get<DateTime>('dueDate');
                          
                          return Card(
                            margin: EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              leading: Checkbox(
                                value: completed,
                                onChanged: (_) => _toggleCompleted(task),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: TextStyle(
                                        decoration: completed
                                            ? TextDecoration.lineThrough
                                            : null,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _getPriorityColor(priority).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _getPriorityColor(priority),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      priority,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: _getPriorityColor(priority),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: 4),
                                  Text(
                                    description,
                                    style: TextStyle(
                                      decoration: completed
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (dueDate != null) ...[
                                    SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_today,
                                          size: 12,
                                          color: Colors.grey[600],
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Due: ${dueDate.toLocal().day}/${dueDate.toLocal().month}/${dueDate.toLocal().year}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.edit, size: 20),
                                    onPressed: () async {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => TaskEditScreen(existing: task),
                                        ),
                                      );
                                      _fetch();
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete, size: 20, color: Colors.red),
                                    onPressed: () => _delete(task),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                ),
              ],
            ),
      ),
    );
  }
}
