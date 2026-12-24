import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../models/models.dart';
import '../theme/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/entrance_animation.dart';

class JobAlertsScreen extends StatefulWidget {
  const JobAlertsScreen({super.key});

  @override
  State<JobAlertsScreen> createState() => _JobAlertsScreenState();
}

class _JobAlertsScreenState extends State<JobAlertsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().refreshJobAlerts();
    });
  }

  void _openAlertEditor([JobAlert? existingAlert]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _JobAlertFormModal(alert: existingAlert),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final alerts = state.jobAlerts;

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(
        title: Text(AppText.of(context, 'تنبيهات الوظائف', 'Job Alerts')),
        actions: [
          IconButton(
            onPressed: () => _openAlertEditor(),
            icon: const Icon(Icons.add_alert_outlined),
            tooltip: AppText.of(context, 'إضافة تنبيه', 'Add alert'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAlertEditor(),
        backgroundColor: AppColors.primaryViolet,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppText.of(context, 'تنبيه جديد', 'New Alert'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: state.jobAlertsLoading
            ? const Center(child: CircularProgressIndicator())
            : state.jobAlertsError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        state.jobAlertsError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  )
                : alerts.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 64,
                                color: context.appPalette.textMuted,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                AppText.of(
                                  context,
                                  'لا توجد تنبيهات وظائف بعد',
                                  'No job alerts yet',
                                ),
                                style: TextStyle(
                                  color: context.appPalette.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppText.of(
                                  context,
                                  'أنشئ تنبيهًا ليصلك إشعار فور نشر وظائف تناسب مهاراتك وتفضيلاتك.',
                                  'Create an alert to get notified when jobs matching your skills and preferences are posted.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () => _openAlertEditor(),
                                icon: const Icon(Icons.add, size: 18),
                                label: Text(AppText.of(
                                    context, 'إنشاء تنبيه جديد', 'Create New Alert')),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryViolet,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.pill),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
                        itemCount: alerts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final alert = alerts[index];
                          return EntranceAnimation(
                            delay: Duration(milliseconds: 60 * index),
                            child: _JobAlertCard(
                              alert: alert,
                              onEdit: () => _openAlertEditor(alert),
                              onToggleActive: (val) {
                                final updated = JobAlert(
                                  id: alert.id,
                                  userId: alert.userId,
                                  name: alert.name,
                                  targetRoles: alert.targetRoles,
                                  locations: alert.locations,
                                  minSalary: alert.minSalary,
                                  remoteOnly: alert.remoteOnly,
                                  skills: alert.skills,
                                  isActive: val,
                                  createdAt: alert.createdAt,
                                  lastTriggeredAt: alert.lastTriggeredAt,
                                );
                                state.updateJobAlert(updated);
                              },
                              onDelete: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: Text(AppText.of(
                                        context, 'حذف التنبيه', 'Delete Alert')),
                                    content: Text(AppText.of(
                                      context,
                                      'هل أنت تأكد من حذف هذا التنبيه؟',
                                      'Are you sure you want to delete this alert?',
                                    )),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(false),
                                        child: Text(
                                            AppText.of(context, 'إلغاء', 'Cancel')),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(true),
                                        child: Text(
                                          AppText.of(context, 'حذف', 'Delete'),
                                          style: const TextStyle(
                                              color: AppColors.error),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await state.deleteJobAlert(alert.id);
                                }
                              },
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}

class _JobAlertCard extends StatelessWidget {
  final JobAlert alert;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onDelete;

  const _JobAlertCard({
    required this.alert,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final breakdown = alert.getMatchBreakdown(Job(
      id: '',
      title: '',
      company: '',
      location: '',
      salaryRange: '',
      type: '',
      tags: [],
      postedAt: DateTime.now(),
      matchScore: 0,
      description: '',
      experience: '',
    ));
    final totalScore = alert.getTotalScore(breakdown);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: alert.isActive
            ? Border.all(
                color: AppColors.primaryViolet.withValues(alpha: 0.3), width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                alert.isActive
                    ? Icons.notifications_active
                    : Icons.notifications_off_outlined,
                color: alert.isActive
                    ? AppColors.primaryViolet
                    : AppColors.textMuted,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  alert.name,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch.adaptive(
                value: alert.isActive,
                onChanged: onToggleActive,
                activeThumbColor: AppColors.primaryViolet,
                activeTrackColor: AppColors.primaryViolet.withValues(alpha: 0.4),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (alert.remoteOnly)
                _tagChip(
                  context,
                  Icons.wifi,
                  AppText.of(context, 'عن بُعد فقط', 'Remote only'),
                  AppColors.success,
                ),
              if (alert.minSalary != null && alert.minSalary!.isNotEmpty)
                _tagChip(
                  context,
                  Icons.attach_money,
                  '${AppText.of(context, 'الحد الأدنى', 'Min')}: ${alert.minSalary}',
                  AppColors.primaryVioletDark,
                ),
              ...alert.targetRoles.map(
                (role) => _tagChip(context, Icons.work_outline, role,
                    context.appPalette.textPrimary),
              ),
              ...alert.locations.map(
                (loc) => _tagChip(context, Icons.location_on_outlined, loc,
                    AppColors.accentPink),
              ),
              ...alert.skills.map(
                (skill) => _tagChip(context, Icons.label_outline, skill,
                    AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(
              children: [
                const Icon(
                  Icons.trending_up,
                  size: 14,
                  color: AppColors.primaryViolet,
                ),
                const SizedBox(width: 4),
                Text(
                  AppText.of(
                    context,
                    'درجة التطابق: $totalScore%',
                    'Match Score: $totalScore%',
                  ),
                  style: const TextStyle(
                    color: AppColors.primaryViolet,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _buildBreakdownBar(breakdown, context),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(AppText.of(context, 'تعديل', 'Edit')),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryVioletDark,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 16),
                label: Text(AppText.of(context, 'حذف', 'Delete')),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownBar(Map<String, int> breakdown, BuildContext context) {
    return SizedBox(
      height: 20,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...breakdown.entries.map((entry) {
            final score = entry.value;
            final isNonZero = score > 0;
            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                isNonZero ? '$score' : '',
                style: TextStyle(
                  color: isNonZero
                      ? AppColors.primaryViolet
                      : AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _tagChip(
      BuildContext context, IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _JobAlertFormModal extends StatefulWidget {
  final JobAlert? alert;

  const _JobAlertFormModal({this.alert});

  @override
  State<_JobAlertFormModal> createState() => _JobAlertFormModalState();
}

class _JobAlertFormModalState extends State<_JobAlertFormModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _minSalaryController;
  late TextEditingController _rolesController;
  late TextEditingController _locationsController;
  late TextEditingController _skillsController;
  bool _remoteOnly = false;
  bool _isActive = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.alert;
    _nameController = TextEditingController(text: a?.name ?? '');
    _minSalaryController = TextEditingController(text: a?.minSalary ?? '');
    _rolesController = TextEditingController(text: a?.targetRoles.join(', ') ?? '');
    _locationsController = TextEditingController(text: a?.locations.join(', ') ?? '');
    _skillsController = TextEditingController(text: a?.skills.join(', ') ?? '');
    _remoteOnly = a?.remoteOnly ?? false;
    _isActive = a?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _minSalaryController.dispose();
    _rolesController.dispose();
    _locationsController.dispose();
    _skillsController.dispose();
    super.dispose();
  }

  List<String> _parseCsv(String input) {
    return input
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final state = context.read<AppState>();
      final user = state.currentUser;
      if (user == null) return;

      final id = widget.alert?.id ??
          DateTime.now().millisecondsSinceEpoch.toString();

      final alert = JobAlert(
        id: id,
        userId: user.uid,
        name: _nameController.text.trim(),
        targetRoles: _parseCsv(_rolesController.text),
        locations: _parseCsv(_locationsController.text),
        minSalary: _minSalaryController.text.trim().isEmpty
            ? null
            : _minSalaryController.text.trim(),
        remoteOnly: _remoteOnly,
        skills: _parseCsv(_skillsController.text),
        isActive: _isActive,
        createdAt: widget.alert?.createdAt ?? DateTime.now(),
        lastTriggeredAt: widget.alert?.lastTriggeredAt,
      );

      if (widget.alert == null) {
        await state.createJobAlert(alert);
      } else {
        await state.updateJobAlert(alert);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.alert == null
                  ? AppText.of(context, 'تم إنشاء التنبيه بنجاح',
                      'Alert created successfully')
                  : AppText.of(context, 'تم تحديث التنبيه بنجاح',
                      'Alert updated successfully'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppState.errorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(
        top: 60,
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.appPalette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    widget.alert == null
                        ? AppText.of(context, 'تنبيه وظائف جديد', 'New Job Alert')
                        : AppText.of(context, 'تعديل التنبيه', 'Edit Job Alert'),
                    style: TextStyle(
                      color: context.appPalette.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: AppText.of(context, 'اسم التنبيه', 'Alert Name'),
                  hintText: AppText.of(context, 'مثال: تطوير فلاتر ببغداد',
                      'e.g. Flutter Dev in Baghdad'),
                  prefixIcon: const Icon(Icons.title),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? AppText.of(
                        context, 'يرجى إدخال اسم التنبيه', 'Enter alert name')
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _rolesController,
                decoration: InputDecoration(
                  labelText: AppText.of(
                      context, 'المسميات الوظيفية (مفصولة بفارزة)', 'Target Roles (comma separated)'),
                  hintText: 'Flutter, Mobile Developer, Software Engineer',
                  prefixIcon: const Icon(Icons.work_outline),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _locationsController,
                decoration: InputDecoration(
                  labelText: AppText.of(
                      context, 'المواقع (مفصولة بفارزة)', 'Locations (comma separated)'),
                  hintText: 'Baghdad, Erbil, Basra',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _skillsController,
                decoration: InputDecoration(
                  labelText: AppText.of(
                      context, 'المهارات (مفصولة بفارزة)', 'Skills (comma separated)'),
                  hintText: 'Dart, Firebase, REST API',
                  prefixIcon: const Icon(Icons.label_outline),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _minSalaryController,
                decoration: InputDecoration(
                  labelText: AppText.of(context, 'الراتب الأدنى المتوقع', 'Minimum Salary'),
                  hintText: '\$1,000 / mo',
                  prefixIcon: const Icon(Icons.attach_money),
                ),
              ),
              const SizedBox(height: 14),
              SwitchListTile.adaptive(
                title: Text(
                  AppText.of(context, 'وظائف عن بُعد فقط', 'Remote jobs only'),
                  style: TextStyle(
                      color: context.appPalette.textPrimary, fontSize: 14),
                ),
                value: _remoteOnly,
                onChanged: (val) => setState(() => _remoteOnly = val),
                activeThumbColor: AppColors.primaryViolet,
                activeTrackColor: AppColors.primaryViolet.withValues(alpha: 0.4),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 14),
              SwitchListTile.adaptive(
                title: Text(
                  AppText.of(context, 'تفعيل التنبيه', 'Activate Alert'),
                  style: TextStyle(
                      color: context.appPalette.textPrimary, fontSize: 14),
                ),
                value: _isActive,
                onChanged: (val) => setState(() => _isActive = val),
                activeThumbColor: AppColors.primaryViolet,
                activeTrackColor: AppColors.primaryViolet.withValues(alpha: 0.4),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryViolet,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          widget.alert == null
                              ? AppText.of(context, 'حفظ التنبيه', 'Save Alert')
                              : AppText.of(context, 'تحديث التنبيه', 'Update Alert'),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
