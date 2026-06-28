import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import 'add_task_screen.dart';
import 'edit_task_screen.dart';
import 'profile_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  int _filterIndex = 0;
  int _navigationIndex = 0;
  String _dateFilter = 'All dates';

  Future<void> _logoutUser() => FirebaseAuth.instance.signOut();

  Future<void> _deleteTask(BuildContext context, String taskId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Delete this task?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text('This action cannot be undone.'),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep task'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE85F72),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('tasks')
        .doc(taskId)
        .delete();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Task deleted')));
    }
  }

  Future<void> _toggleTaskCompletion(
    BuildContext context,
    String taskId,
    Map<String, dynamic> data,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final currentProgress = (data['progress'] as num? ?? 0).toInt();
    final isCompleted = currentProgress >= 100;
    final previousProgress = (data['previousProgress'] as num? ?? 0)
        .toInt()
        .clamp(0, 90);
    final taskReference = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('tasks')
        .doc(taskId);

    if (isCompleted) {
      await taskReference.update({
        'progress': previousProgress,
        'previousProgress': FieldValue.delete(),
        'completedAt': FieldValue.delete(),
      });
    } else {
      await taskReference.update({
        'previousProgress': currentProgress,
        'progress': 100,
        'completedAt': FieldValue.serverTimestamp(),
      });
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCompleted ? 'Task reopened' : 'Task completed!'),
        ),
      );
    }
  }

  void _openAddTask() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddTaskScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('No user logged in')));
    }

    final taskStream = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('tasks')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      extendBody: true,
      body: _navigationIndex == 1
          ? const ProfileScreen(embedded: true)
          : SafeArea(
              bottom: false,
              child: StreamBuilder<QuerySnapshot>(
                stream: taskStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _ErrorState(message: '${snapshot.error}');
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: navy,
                        strokeWidth: 2.5,
                      ),
                    );
                  }

                  final tasks = snapshot.data?.docs ?? [];
                  final datedTasks = tasks.where((task) {
                    final data = task.data() as Map<String, dynamic>;
                    return _matchesDateFilter(data);
                  }).toList();
                  final ongoing = datedTasks.where((task) {
                    final data = task.data() as Map<String, dynamic>;
                    return (data['progress'] as num? ?? 0) < 100;
                  }).length;
                  final completed = datedTasks.length - ongoing;
                  final filteredTasks = datedTasks.where((task) {
                    final data = task.data() as Map<String, dynamic>;
                    final progress = (data['progress'] as num? ?? 0).toInt();
                    if (_filterIndex == 1) return progress < 100;
                    if (_filterIndex == 2) return progress >= 100;
                    return true;
                  }).toList();

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _Header(
                          email: user.email ?? 'My account',
                          onLogout: _logoutUser,
                          dateFilter: _dateFilter,
                          onDateFilterChanged: (value) {
                            setState(() => _dateFilter = value);
                          },
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 78,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 16,
                            ),
                            children: [
                              _FilterPill(
                                label: 'All tasks',
                                count: datedTasks.length,
                                selected: _filterIndex == 0,
                                onTap: () => setState(() => _filterIndex = 0),
                              ),
                              _FilterPill(
                                label: 'Ongoing',
                                count: ongoing,
                                selected: _filterIndex == 1,
                                onTap: () => setState(() => _filterIndex = 1),
                              ),
                              _FilterPill(
                                label: 'Completed',
                                count: completed,
                                selected: _filterIndex == 2,
                                onTap: () => setState(() => _filterIndex = 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
                          child: Row(
                            children: [
                              Text(
                                'My tasks',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const Spacer(),
                              const Text(
                                'See all',
                                style: TextStyle(
                                  color: navy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: navy,
                                size: 13,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (filteredTasks.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptyState(
                            isFiltered: tasks.isNotEmpty,
                            onAdd: _openAddTask,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(22, 0, 22, 142),
                          sliver: SliverList.separated(
                            itemCount: filteredTasks.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final task = filteredTasks[index];
                              final data = task.data() as Map<String, dynamic>;
                              return _TaskCard(
                                taskId: task.id,
                                data: data,
                                color: _cardColors[index % _cardColors.length],
                                onToggleComplete: () => _toggleTaskCompletion(
                                  context,
                                  task.id,
                                  data,
                                ),
                                onDelete: () => _deleteTask(context, task.id),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
      bottomNavigationBar: _FloatingTaskNavigation(
        onAdd: _openAddTask,
        selectedIndex: _navigationIndex,
        onHome: () => setState(() => _navigationIndex = 0),
        onAccount: () => setState(() => _navigationIndex = 1),
      ),
    );
  }

  bool _matchesDateFilter(Map<String, dynamic> data) {
    if (_dateFilter == 'All dates') return true;

    final rawDate = data['dueDate'] ?? data['createdAt'];
    if (rawDate is! Timestamp) return false;

    final date = rawDate.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(date.year, date.month, date.day);

    switch (_dateFilter) {
      case 'This week':
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        final weekEnd = weekStart.add(const Duration(days: 7));
        return !taskDate.isBefore(weekStart) && taskDate.isBefore(weekEnd);
      case 'Upcoming':
        return taskDate.isAfter(today);
      default:
        return taskDate == today;
    }
  }
}

const _cardColors = [
  Color(0xFFCDEFFA),
  Color(0xFFFFE2BB),
  Color(0xFFFFCAD2),
  Color(0xFFDCD6FF),
];

class _Header extends StatelessWidget {
  const _Header({
    required this.email,
    required this.onLogout,
    required this.dateFilter,
    required this.onDateFilterChanged,
  });

  final String email;
  final VoidCallback onLogout;
  final String dateFilter;
  final ValueChanged<String> onDateFilterChanged;

  @override
  Widget build(BuildContext context) {
    final initial = email.isEmpty ? 'U' : email[0].toUpperCase();
    final emailName = email.split('@').first;
    final displayName = emailName
        .split(RegExp(r'[._-]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
    return Container(
      width: double.infinity,
      height: 180,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF999FF0), Color(0xFFC7C5FA)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFC998),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 145),
                      child: Text(
                        displayName.isEmpty ? 'My Account' : displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Sign out',
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded, size: 20),
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'My ',
                  style: TextStyle(
                    color: Color(0xCCFFFFFF),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                TextSpan(
                  text: 'Tasks',
                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            style: TextStyle(fontSize: 37, height: 1, letterSpacing: -1.4),
          ),
          const SizedBox(height: 7),
          PopupMenuButton<String>(
            initialValue: dateFilter,
            onSelected: onDateFilterChanged,
            position: PopupMenuPosition.under,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Today', child: Text('Today')),
              PopupMenuItem(value: 'This week', child: Text('This Week')),
              PopupMenuItem(value: 'Upcoming', child: Text('Upcoming')),
              PopupMenuItem(value: 'All dates', child: Text('All Dates')),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dateFilter,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: navy,
                  size: 17,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: Material(
        color: selected ? navy : Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: selected ? navy : const Color(0xFFE9EAF0),
              ),
            ),
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : const Color(0xFFF1F2F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: selected ? Colors.white : ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.taskId,
    required this.data,
    required this.color,
    required this.onToggleComplete,
    required this.onDelete,
  });

  final String taskId;
  final Map<String, dynamic> data;
  final Color color;
  final VoidCallback onToggleComplete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final title = data['title'] as String? ?? 'Untitled task';
    final description = data['description'] as String? ?? 'No description';
    final priority = data['priority'] as String? ?? 'Medium';
    final progress = ((data['progress'] as num? ?? 0).toInt()).clamp(0, 100);
    final isCompleted = progress >= 100;
    final dueDate = data['dueDate'] is Timestamp
        ? (data['dueDate'] as Timestamp).toDate()
        : data['createdAt'] is Timestamp
        ? (data['createdAt'] as Timestamp).toDate()
        : DateTime.now();

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        borderRadius: BorderRadius.circular(25),
        onTap: () => _openEdit(
          context,
          title: title,
          description: description,
          priority: priority,
          progress: progress,
          dueDate: dueDate,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 17, 14, 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            decoration: isCompleted
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink.withValues(alpha: 0.58),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: isCompleted ? 'Reopen task' : 'Mark as completed',
                    child: Material(
                      color: isCompleted
                          ? const Color(0xFF4DBA83)
                          : Colors.white.withValues(alpha: 0.64),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: onToggleComplete,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 49,
                          height: 49,
                          child: Icon(
                            Icons.check_rounded,
                            color: isCompleted ? Colors.white : navy,
                            size: 25,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _MetaChip(
                    text: priority,
                    color: _priorityColor(priority),
                    textColor: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  _MetaChip(
                    icon: Icons.calendar_month_outlined,
                    text: _formatDate(dueDate),
                    color: Colors.white.withValues(alpha: 0.46),
                    textColor: ink.withValues(alpha: 0.66),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: ink,
                      size: 23,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openEdit(
                          context,
                          title: title,
                          description: description,
                          priority: priority,
                          progress: progress,
                          dueDate: dueDate,
                        );
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit task')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete task'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEdit(
    BuildContext context, {
    required String title,
    required String description,
    required String priority,
    required int progress,
    required DateTime dueDate,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditTaskScreen(
          taskId: taskId,
          currentTitle: title,
          currentDescription: description,
          currentPriority: priority,
          currentProgress: progress,
          currentDueDate: dueDate,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.text,
    required this.color,
    required this.textColor,
    this.icon,
  });

  final String text;
  final Color color;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingTaskNavigation extends StatelessWidget {
  const _FloatingTaskNavigation({
    required this.onAdd,
    required this.onHome,
    required this.onAccount,
    required this.selectedIndex,
  });

  final VoidCallback onAdd;
  final VoidCallback onHome;
  final VoidCallback onAccount;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 108,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              left: 18,
              right: 18,
              bottom: 8,
              child: Container(
                height: 76,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFEEEFF5)),
                  boxShadow: [
                    BoxShadow(
                      color: navy.withValues(alpha: 0.12),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _NavItem(
                        icon: Icons.home_rounded,
                        label: 'Home',
                        selected: selectedIndex == 0,
                        onTap: onHome,
                      ),
                    ),
                    const SizedBox(width: 92),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.person_outline_rounded,
                        label: 'Account',
                        selected: selectedIndex == 1,
                        onTap: onAccount,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              child: Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: canvas,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: navy.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  color: navy,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Create task',
                    onPressed: onAdd,
                    icon: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? navy : const Color(0xFFA8ABB8);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 76,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 42,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFEEF0FF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isFiltered, required this.onAdd});

  final bool isFiltered;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(34, 10, 34, 130),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: Color(0xFFCDEFFA),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.checklist_rounded, color: navy, size: 38),
          ),
          const SizedBox(height: 20),
          Text(
            isFiltered ? 'Nothing here yet' : 'Ready for a fresh start?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 7),
          Text(
            isFiltered
                ? 'Try another task filter.'
                : 'Create your first task and make today count.',
            textAlign: TextAlign.center,
          ),
          if (!isFiltered) ...[
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add a task'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: mutedInk, size: 42),
            const SizedBox(height: 12),
            Text(
              'Could not load your tasks',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

Color _priorityColor(String priority) {
  switch (priority.toLowerCase()) {
    case 'high':
      return const Color(0xFFE85F72);
    case 'low':
      return const Color(0xFFF2AE42);
    default:
      return const Color(0xFF35B8DA);
  }
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
