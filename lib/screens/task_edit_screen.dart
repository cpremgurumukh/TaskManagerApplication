import 'package:flutter/material.dart';
import 'package:parse_server_sdk_flutter/parse_server_sdk.dart';
import '../services/parse_service.dart';

class TaskEditScreen extends StatefulWidget {
  final ParseObject? existing;
  TaskEditScreen({this.existing});
  @override
  _TaskEditScreenState createState() => _TaskEditScreenState();
}
class _TaskEditScreenState extends State<TaskEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtl = TextEditingController();
  final _descCtl = TextEditingController();
  bool _loading = false;
  String _priority = 'Medium';
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _titleCtl.text = widget.existing!.get<String>('title') ?? '';
      _descCtl.text = widget.existing!.get<String>('description') ?? '';
      _priority = widget.existing!.get<String>('priority') ?? 'Medium';
      _dueDate = widget.existing!.get<DateTime>('dueDate');
    }
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    _descCtl.dispose();
    super.dispose();
  }

  Future<void> _selectDueDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        // Normalize to UTC midnight to avoid timezone issues
        _dueDate = DateTime.utc(picked.year, picked.month, picked.day);
      });
    }
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() { _loading = true; });
    final t = _titleCtl.text.trim();
    final d = _descCtl.text.trim();
    bool ok = false;
    
    if (widget.existing == null) {
      ok = await ParseService.createTask(
        t, 
        d, 
        priority: _priority,
        dueDate: _dueDate,
      );
    } else {
      ok = await ParseService.updateTask(
        widget.existing!, 
        title: t, 
        description: d,
        priority: _priority,
        dueDate: _dueDate,
      );
    }
    
    setState(() { _loading = false; });
    
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.existing == null ? 'Task created!' : 'Task updated!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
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

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Add New Task' : 'Edit Task'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleCtl,
                decoration: InputDecoration(
                  labelText: 'Task Title',
                  hintText: 'Enter task title',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a task title';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _descCtl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter task description',
                  prefixIcon: Icon(Icons.description),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Text(
                'Priority',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'High',
                    label: Text('High'),
                    icon: Icon(Icons.priority_high, color: Colors.red),
                  ),
                  ButtonSegment(
                    value: 'Medium',
                    label: Text('Medium'),
                    icon: Icon(Icons.remove, color: Colors.orange),
                  ),
                  ButtonSegment(
                    value: 'Low',
                    label: Text('Low'),
                    icon: Icon(Icons.arrow_downward, color: Colors.green),
                  ),
                ],
                selected: {_priority},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() {
                    _priority = newSelection.first;
                  });
                },
              ),
              SizedBox(height: 24),
              Text(
                'Due Date (Optional)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              InkWell(
                onTap: _selectDueDate,
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.primary),
                      SizedBox(width: 12),
                      Text(
                        _dueDate == null
                            ? 'Select due date'
                            : '${_dueDate!.toLocal().day}/${_dueDate!.toLocal().month}/${_dueDate!.toLocal().year}',
                        style: TextStyle(
                          fontSize: 16,
                          color: _dueDate == null ? Colors.grey : Colors.black87,
                        ),
                      ),
                      Spacer(),
                      if (_dueDate != null)
                        IconButton(
                          icon: Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _dueDate = null;
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 32),
              _loading 
                ? Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _save,
                    icon: Icon(Icons.save),
                    label: Text(
                      widget.existing == null ? 'Create Task' : 'Update Task',
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
