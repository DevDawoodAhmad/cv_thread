import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const String databaseName = 'cv_thread.db';
  static const int databaseVersion = 4;

  Future<Database>? _databaseFuture;
  String? _databasePathOverride;

  Future<Database> get database {
    return _databaseFuture ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final path =
        _databasePathOverride ?? join(await getDatabasesPath(), databaseName);
    return openDatabase(
      path,
      version: databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
  }

  Future<void> _createSchema(Database database, int version) async {
    await database.execute('''
      CREATE TABLE resumes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        template_id TEXT NOT NULL,
        accent_color TEXT NOT NULL,
        heading_font TEXT NOT NULL,
        body_font TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        layout_settings TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE sections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        resume_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_visible INTEGER NOT NULL DEFAULT 1 CHECK (is_visible IN (0, 1)),
        FOREIGN KEY (resume_id) REFERENCES resumes(id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        section_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT,
        location TEXT,
        start_date TEXT,
        end_date TEXT,
        is_current INTEGER NOT NULL DEFAULT 0 CHECK (is_current IN (0, 1)),
        sort_order INTEGER NOT NULL DEFAULT 0,
        photo_path TEXT,
        include_photo INTEGER NOT NULL DEFAULT 0 CHECK (include_photo IN (0, 1)),
        FOREIGN KEY (section_id) REFERENCES sections(id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE bullets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_id INTEGER NOT NULL,
        content TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE bullet_library (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        role_category TEXT NOT NULL,
        skill_tag TEXT NOT NULL,
        content TEXT NOT NULL,
        is_action_verb_strong INTEGER NOT NULL DEFAULT 0
          CHECK (is_action_verb_strong IN (0, 1))
      )
    ''');
    await database.execute('''
      CREATE TABLE app_preferences (
        preference_key TEXT PRIMARY KEY NOT NULL,
        preference_value TEXT NOT NULL
      )
    ''');

    await database.execute(
      'CREATE INDEX idx_sections_resume_id ON sections(resume_id)',
    );
    await database.execute(
      'CREATE INDEX idx_entries_section_id ON entries(section_id)',
    );
    await database.execute(
      'CREATE INDEX idx_bullets_entry_id ON bullets(entry_id)',
    );
    await database.execute(
      'CREATE INDEX idx_bullet_library_role_category '
          'ON bullet_library(role_category)',
    );

    final batch = database.batch();
    for (final item in _seedBulletLibrary) {
      batch.insert('bullet_library', item);
    }

    await batch.commit(noResult: true);
  }

  Future<void> _upgradeSchema(
      Database database,
      int oldVersion,
      int newVersion,
      ) async {
    if (oldVersion < 2) {
      await database.execute('ALTER TABLE entries ADD COLUMN photo_path TEXT');
      await database.execute(
        'ALTER TABLE entries ADD COLUMN include_photo INTEGER NOT NULL DEFAULT 0 '
            'CHECK (include_photo IN (0, 1))',
      );
    }
    if (oldVersion < 3) {
      await database.execute('''
        CREATE TABLE app_preferences (
          preference_key TEXT PRIMARY KEY NOT NULL,
          preference_value TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 4) {
      final columns = await database.rawQuery('PRAGMA table_info(resumes)');
      if (!columns.any((column) => column['name'] == 'layout_settings')) {
        await database.execute(
          'ALTER TABLE resumes ADD COLUMN layout_settings TEXT',
        );
      }
    }
  }

  @visibleForTesting
  void setDatabasePathForTesting(String path) {
    if (_databaseFuture != null) {
      throw StateError('Close the database before changing its test path.');
    }
    _databasePathOverride = path;
  }

  Future<void> close() async {
    final pendingDatabase = _databaseFuture;
    if (pendingDatabase == null) {
      return;
    }
    final database = await pendingDatabase;
    await database.close();
    _databaseFuture = null;
  }
}

const List<Map<String, Object>> _seedBulletLibrary = [
  {
    'role_category': 'Software Engineering',
    'skill_tag': 'API design',
    'content':
    'Engineered reusable REST APIs that simplified integration across client applications.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Software Engineering',
    'skill_tag': 'Refactoring',
    'content':
    'Refactored legacy services into modular components, reducing duplicate business logic.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Software Engineering',
    'skill_tag': 'Testing',
    'content':
    'Automated unit and integration tests for critical application workflows.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Software Engineering',
    'skill_tag': 'Performance',
    'content':
    'Optimized database queries and caching to improve response times by [X%].',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Software Engineering',
    'skill_tag': 'Debugging',
    'content':
    'Resolved production defects by tracing logs, reproducing failures, and shipping targeted fixes.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Mobile Development',
    'skill_tag': 'Flutter',
    'content':
    'Developed reusable Flutter features for Android and iOS applications.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Mobile Development',
    'skill_tag': 'Offline storage',
    'content':
    'Implemented SQLite persistence to preserve user work without network connectivity.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Mobile Development',
    'skill_tag': 'Platform integration',
    'content':
    'Integrated platform APIs for file selection, device sharing, and local media access.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Mobile Development',
    'skill_tag': 'Performance',
    'content':
    'Improved app startup performance by profiling rendering and reducing unnecessary rebuilds.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Mobile Development',
    'skill_tag': 'Accessibility',
    'content':
    'Delivered accessible mobile workflows with clear validation and touch-friendly controls.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Data & Analytics',
    'skill_tag': 'SQL analysis',
    'content':
    'Analyzed product datasets with SQL to identify trends and actionable opportunities.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Data & Analytics',
    'skill_tag': 'ETL',
    'content':
    'Built repeatable ETL jobs that validated, transformed, and loaded source data.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Data & Analytics',
    'skill_tag': 'Reporting',
    'content':
    'Visualized key performance indicators in dashboards for stakeholder reporting.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Data & Analytics',
    'skill_tag': 'Data quality',
    'content':
    'Strengthened data quality by adding validation rules and monitoring pipeline anomalies.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Data & Analytics',
    'skill_tag': 'Automation',
    'content':
    'Automated recurring reports, reducing manual preparation by [X hours] per cycle.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Product / General',
    'skill_tag': 'Discovery',
    'content':
    'Led cross-functional discovery sessions to clarify user needs and prioritize work.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Product / General',
    'skill_tag': 'Requirements',
    'content':
    'Translated customer feedback into scoped product requirements and acceptance criteria.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Product / General',
    'skill_tag': 'Coordination',
    'content':
    'Coordinated delivery milestones across design, engineering, and business stakeholders.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Product / General',
    'skill_tag': 'Research',
    'content':
    'Presented research-backed recommendations to guide roadmap and workflow decisions.',
    'is_action_verb_strong': 1,
  },
  {
    'role_category': 'Product / General',
    'skill_tag': 'Process improvement',
    'content':
    'Streamlined team processes by documenting reusable standards and onboarding guidance.',
    'is_action_verb_strong': 1,
  },
];
