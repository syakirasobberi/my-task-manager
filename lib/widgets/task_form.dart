import 'package:flutter/material.dart';

import '../main.dart';

class TaskForm extends StatelessWidget {
  const TaskForm({
    super.key,
    required this.titleController,
    required this.descriptionController,
    required this.dueDate,
    required this.priority,
    required this.progress,
    required this.isLoading,
    required this.onPickDate,
    required this.onPriorityChanged,
    required this.onProgressChanged,
    required this.onSubmit,
    this.isEditing = false,
  });

  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final DateTime dueDate;
  final String priority;
  final double progress;
  final bool isLoading;
  final bool isEditing;
  final VoidCallback onPickDate;
  final ValueChanged<String> onPriorityChanged;
  final ValueChanged<double> onProgressChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leadingWidth: 72,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20, top: 6, bottom: 6),
          child: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFE8E9F0)),
            ),
          ),
        ),
        title: Text(
          isEditing ? 'Edit Task' : 'Create Task',
          style: const TextStyle(
            color: ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(text: 'Project title'),
                    const SizedBox(height: 9),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Enter task title',
                        prefixIcon: Icon(Icons.edit_note_rounded),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _Label(text: 'Description'),
                    const SizedBox(height: 9),
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'What needs to be done?',
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 68),
                          child: Icon(Icons.subject_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _Label(text: 'Due date'),
                    const SizedBox(height: 9),
                    InkWell(
                      onTap: onPickDate,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 58,
                        padding: const EdgeInsets.symmetric(horizontal: 17),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F3F8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              color: mutedInk,
                              size: 21,
                            ),
                            const SizedBox(width: 13),
                            Text(
                              _formatDate(dueDate),
                              style: const TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: mutedInk,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _Label(text: 'Priority'),
                    const SizedBox(height: 11),
                    Row(
                      children: ['Low', 'Medium', 'High'].map((item) {
                        final selected = item == priority;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: item == 'High' ? 0 : 9,
                            ),
                            child: ChoiceChip(
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(item, textAlign: TextAlign.center),
                              ),
                              selected: selected,
                              onSelected: (_) => onPriorityChanged(item),
                              showCheckmark: false,
                              side: BorderSide.none,
                              backgroundColor: const Color(0xFFF2F3F8),
                              selectedColor: _priorityColor(item),
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (isEditing) ...[
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const _Label(text: 'Progress'),
                          const Spacer(),
                          Text(
                            '${progress.round()}%',
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: progress,
                        min: 0,
                        max: 100,
                        divisions: 10,
                        activeColor: navy,
                        inactiveColor: const Color(0xFFE1E3EA),
                        onChanged: onProgressChanged,
                      ),
                    ],
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCDEFFA).withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.cloud_done_outlined,
                            color: navy,
                            size: 22,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Your task will be synced securely across your devices.',
                              style: TextStyle(
                                color: navy,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : onSubmit,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(isEditing ? Icons.check_rounded : Icons.add_rounded),
                label: Text(
                  isLoading
                      ? (isEditing ? 'Updating...' : 'Creating...')
                      : (isEditing ? 'Save Changes' : 'Create Task'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: ink,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

Color _priorityColor(String priority) {
  switch (priority) {
    case 'High':
      return const Color(0xFFE85F72);
    case 'Low':
      return const Color(0xFFF2AE42);
    default:
      return const Color(0xFF35B8DA);
  }
}

String _formatDate(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
