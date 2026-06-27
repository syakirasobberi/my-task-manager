import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/task_form.dart';

class EditTaskScreen extends StatefulWidget {
  const EditTaskScreen({
    super.key,
    required this.taskId,
    required this.currentTitle,
    required this.currentDescription,
    this.currentPriority = 'Medium',
    this.currentProgress = 0,
    this.currentDueDate,
  });

  final String taskId;
  final String currentTitle;
  final String currentDescription;
  final String currentPriority;
  final int currentProgress;
  final DateTime? currentDueDate;

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  late final TextEditingController titleController;
  late final TextEditingController descriptionController;
  late DateTime dueDate;
  late String priority;
  late double progress;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.currentTitle);
    descriptionController = TextEditingController(
      text: widget.currentDescription,
    );
    dueDate =
        widget.currentDueDate ?? DateTime.now().add(const Duration(days: 7));
    priority = widget.currentPriority;
    progress = widget.currentProgress.toDouble();
  }

  Future<void> updateTask() async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    if (title.isEmpty || description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title and description')),
      );
      return;
    }

    try {
      setState(() => isLoading = true);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('tasks')
          .doc(widget.taskId)
          .update({
            'title': title,
            'description': description,
            'priority': priority,
            'progress': progress.round(),
            'dueDate': Timestamp.fromDate(dueDate),
          });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final initialDate = dueDate.isBefore(firstDate) ? firstDate : dueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => dueDate = picked);
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TaskForm(
      titleController: titleController,
      descriptionController: descriptionController,
      dueDate: dueDate,
      priority: priority,
      progress: progress,
      isLoading: isLoading,
      isEditing: true,
      onPickDate: pickDate,
      onPriorityChanged: (value) => setState(() => priority = value),
      onProgressChanged: (value) => setState(() => progress = value),
      onSubmit: updateTask,
    );
  }
}
