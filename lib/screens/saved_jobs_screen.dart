import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../models/models.dart';
import '../theme/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/job_card.dart';
import 'job_details_screen.dart';

class SavedJobsScreen extends StatelessWidget {
  final bool embedded;
  const SavedJobsScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final savedJobs = state.savedJobs;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppText.of(context, 'الوظائف المحفوظة', 'Saved Jobs'),
                  style: TextStyle(
                      color: context.appPalette.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                  AppText.of(
                      context,
                      '${savedJobs.length} وظيفة محفوظة',
                      '${savedJobs.length} saved jobs'),
                  style: TextStyle(
                      color: context.appPalette.textSecondary, fontSize: 12.5)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: state.savedJobsLoading
              ? const Center(child: CircularProgressIndicator())
              : state.savedJobsError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          state.savedJobsError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    )
                  : savedJobs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bookmark_outline,
                                size: 64,
                                color: context.appPalette.textMuted,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                AppText.of(
                                  context,
                                  'لا توجد وظائف محفوظة بعد.',
                                  'No saved jobs yet.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppText.of(
                                  context,
                                  'اضغط على أيقونة الإشارة المرجعية في أي وظيفة لحفظها هنا.',
                                  'Tap the bookmark icon on any job to save it here.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: savedJobs.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final saved = savedJobs[index];
                            final job = state.jobs.firstWhere(
                              (j) => j.id == saved.jobId,
                              orElse: () => Job(
                                id: saved.jobId,
                                title: 'Loading...',
                                company: '',
                                location: '',
                                salaryRange: '',
                                type: '',
                                tags: const [],
                                postedAt: saved.savedAt,
                                matchScore: 0,
                              ),
                            );
                            return JobCard(
                              job: job,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => JobDetailsScreen(job: job),
                                ),
                              ),
                              isSaved: true,
                              onToggleSave: () => state.toggleSaveJob(saved.jobId),
                            );
                          },
                        ),
        ),
      ],
    );

    if (embedded) return content;
    return Scaffold(
        backgroundColor: context.appPalette.background,
        body: SafeArea(child: content));
  }
}