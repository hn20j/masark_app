/// Shared account and job models used by app state and screens.
library;

import 'package:cloud_firestore/cloud_firestore.dart';

class SavedJob {
  final String jobId;
  final DateTime savedAt;

  const SavedJob({
    required this.jobId,
    required this.savedAt,
  });

  factory SavedJob.fromMap(Map<String, dynamic> data) {
    return SavedJob(
      jobId: data['jobId'] as String,
      savedAt: _dateTime(data['savedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'jobId': jobId,
      'savedAt': FieldValue.serverTimestamp(),
    };
  }
}

class JobAlert {
  final String id;
  final String userId;
  final String name;
  final List<String> targetRoles;
  final List<String> locations;
  final String? minSalary;
  final bool remoteOnly;
  final List<String> skills;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastTriggeredAt;

  const JobAlert({
    required this.id,
    required this.userId,
    required this.name,
    required this.targetRoles,
    required this.locations,
    this.minSalary,
    required this.remoteOnly,
    required this.skills,
    required this.isActive,
    required this.createdAt,
    this.lastTriggeredAt,
  });

  factory JobAlert.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return JobAlert(
      id: doc.id,
      userId: data['userId'] as String,
      name: data['name'] as String,
      targetRoles: _stringList(data['targetRoles']),
      locations: _stringList(data['locations']),
      minSalary: data['minSalary'] as String?,
      remoteOnly: data['remoteOnly'] as bool? ?? false,
      skills: _stringList(data['skills']),
      isActive: data['isActive'] as bool? ?? true,
      createdAt: _dateTime(data['createdAt']),
      lastTriggeredAt: _dateTime(data['lastTriggeredAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'targetRoles': targetRoles,
      'locations': locations,
      'minSalary': minSalary,
      'remoteOnly': remoteOnly,
      'skills': skills,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
      'lastTriggeredAt': lastTriggeredAt != null
          ? Timestamp.fromDate(lastTriggeredAt!)
          : null,
    };
  }

  /// Calculates a match score between [0-100] for this alert against a [Job].
  /// Higher score means better match.
  int calculateMatchScore(Job job) {
    int score = 0;
    final maxScore = _maxPossibleScore();

    // Role matching: check if job title or tags contain target roles
    final jobTitleLower = '${job.title} ${job.description ?? ''}'.toLowerCase();
    final jobTagsLower = job.tags.map((t) => t.toLowerCase()).toList();
    for (final role in targetRoles) {
      final roleLower = role.toLowerCase();
      if (jobTitleLower.contains(roleLower) || jobTagsLower.any((tag) => tag.contains(roleLower))) {
        score += 20; // 20 points per matching role, max 60 if 3 roles
        break; // Only count each role once
      }
    }

    // Location matching
    final jobLocationLower = job.location.toLowerCase();
    for (final loc in locations) {
      final locLower = loc.toLowerCase();
      if (jobLocationLower.contains(locLower)) {
        score += 15; // 15 points per matching location
        break;
      }
    }

    // Salary matching
    if (minSalary != null && job.salaryRange.isNotEmpty) {
      // Simple comparison: if job salary range includes or exceeds minSalary
      final minSalNum = _parseSalary(minSalary);
      final jobSalNum = _parseSalary(job.salaryRange);
      if (minSalNum != null && jobSalNum != null && jobSalNum >= minSalNum) {
        score += 10;
      }
    }

    // Remote matching
    if (remoteOnly && job.type == 'remote') {
      score += 15;
    } else if (!remoteOnly && job.type != 'remote') {
      // Non-remote alert matches non-remote jobs
      score += 10;
    }

    // Skills matching
    final jobSkillsLower = job.tags.map((t) => t.toLowerCase()).toList();
    for (final skill in skills) {
      final skillLower = skill.toLowerCase();
      if (jobSkillsLower.any((tag) => tag.contains(skillLower))) {
        score += 5; // 5 points per matching skill
        break; // Only count each skill once
      }
    }

    // Cap at max possible
    return score.clamp(0, maxScore);
  }

  int _maxPossibleScore() {
    // Max possible: 3 roles × 20 + 3 locations × 15 + 10 salary + 15 remote + 5 skills × 3 = 60 + 45 + 10 + 15 + 15 = 145
    // But we cap at 100 for the UI
    return 100;
  }

  int? _parseSalary(String? salaryRange) {
    if (salaryRange == null || salaryRange.isEmpty) return null;
    final match = RegExp(r'(\d+)').firstMatch(salaryRange);
    if (match != null) {
      final group = match.group(1);
      if (group != null) {
        return int.tryParse(group);
      }
    }
    return null;
  }

  /// Returns true if this alert matches the given [Job] with a score above threshold.
  bool matches(Job job, {int minScore = 30}) => calculateMatchScore(job) >= minScore;

  /// Gets matching score breakdown for display purposes
  Map<String, int> getMatchBreakdown(Job job) {
    final breakdown = <String, int>{};

    // Role matching
    final jobTitleLower = '${job.title} ${job.description ?? ''}'.toLowerCase();
    final jobTagsLower = job.tags.map((t) => t.toLowerCase()).toList();
    int roleCount = 0;
    for (final role in targetRoles) {
      final roleLower = role.toLowerCase();
      if (jobTitleLower.contains(roleLower) || jobTagsLower.any((tag) => tag.contains(roleLower))) {
        roleCount++;
        breakdown['roles'] = (breakdown['roles'] ?? 0) + 20;
        break;
      }
    }
    if (roleCount > 0) {
      breakdown['roles'] = roleCount * 20;
    } else {
      breakdown['roles'] = 0;
    }

    // Location matching
    final jobLocationLower = job.location.toLowerCase();
    int locCount = 0;
    for (final loc in locations) {
      final locLower = loc.toLowerCase();
      if (jobLocationLower.contains(locLower)) {
        locCount++;
        breakdown['locations'] = (breakdown['locations'] ?? 0) + 15;
        break;
      }
    }
    if (locCount > 0) {
      breakdown['locations'] = locCount * 15;
    } else {
      breakdown['locations'] = 0;
    }

    // Salary matching
    if (minSalary != null && job.salaryRange.isNotEmpty) {
      final minSalNum = _parseSalary(minSalary);
      final jobSalNum = _parseSalary(job.salaryRange);
      if (minSalNum != null && jobSalNum != null && jobSalNum >= minSalNum) {
        breakdown['salary'] = 10;
      }
    }

    // Remote matching
    if (remoteOnly && job.type == 'remote') {
      breakdown['remote'] = 15;
    } else if (!remoteOnly && job.type != 'remote') {
      breakdown['remote'] = 10;
    }

    // Skills matching
    final jobSkillsLower = job.tags.map((t) => t.toLowerCase()).toList();
    int skillCount = 0;
    for (final skill in skills) {
      final skillLower = skill.toLowerCase();
      if (jobSkillsLower.any((tag) => tag.contains(skillLower))) {
        skillCount++;
        breakdown['skills'] = (breakdown['skills'] ?? 0) + 5;
      }
    }
    if (skillCount > 0) {
      breakdown['skills'] = skillCount * 5;
    } else {
      breakdown['skills'] = 0;
    }

    return breakdown;
  }

  /// Gets the total match score from a breakdown map
  int getTotalScore(Map<String, int> breakdown) =>
      breakdown.values.reduce((a, b) => a + b);
}

class AppUser {
  String uid;
  String name;
  String email;
  String accountType;
  String homeCountry;
  String? phone;
  String? responsiblePerson;
  String? companyContactEmail;
  DateTime? birthdate;
  String? governorate;
  String? governorateRegion;
  String? academicAchievement;
  List<String> workPreferences;
  String? workLocation;
  List<String> skills;
  String? careerCategory;
  String? universityMajor;
  String? yearsExperience;
  String preferredCountry;
  bool remoteOk;
  String? cvFileName;
  String? cvFilePath;
  String? cvStoragePath;
  String? cvMimeType;
  int? cvFileSize;
  double profileCompletion;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.accountType = 'employee',
    required this.homeCountry,
    this.phone,
    this.responsiblePerson,
    this.companyContactEmail,
    this.birthdate,
    this.governorate,
    this.governorateRegion,
    this.academicAchievement,
    List<String>? workPreferences,
    this.workLocation,
    List<String>? skills,
    this.careerCategory,
    this.universityMajor,
    this.yearsExperience,
    this.preferredCountry = 'Iraq',
    this.remoteOk = true,
    this.cvFileName,
    this.cvFilePath,
    this.cvStoragePath,
    this.cvMimeType,
    this.cvFileSize,
    this.profileCompletion = 0.2,
  })  : workPreferences = workPreferences ?? [],
        skills = skills ?? [];
}

class Job {
  final String id;
  final String title;
  final String company;
  final String location;
  final String salaryRange;
  final String type; // full-time / remote / part-time
  final List<String> tags;
  final DateTime postedAt;
  final int matchScore;
  final String? companyId;
  final String? description;
  final String? experience;

  const Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.salaryRange,
    required this.type,
    required this.tags,
    required this.postedAt,
    required this.matchScore,
    this.companyId,
    this.description,
    this.experience,
  });
}

enum ApplicationStatus { queued, submitted, viewed, interview, rejected, offer }

class Application {
  final String id;
  final Job job;
  ApplicationStatus status;
  final DateTime submittedAt;
  final bool submittedByAgent;
  final String? candidateId;
  final String? candidateName;
  final String? candidateEmail;
  final String? companyId;

  Application({
    required this.id,
    required this.job,
    required this.status,
    required this.submittedAt,
    this.submittedByAgent = false,
    this.candidateId,
    this.candidateName,
    this.candidateEmail,
    this.companyId,
  });
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
  });
}

List<String> _stringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

DateTime _dateTime(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}
