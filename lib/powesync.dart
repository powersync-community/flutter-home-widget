import 'package:powersync/powersync.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:powersync/sqlite3_common.dart' as sqlite;

late PowerSyncDatabase db;
final PowerSyncConnector connector = PowerSyncConnector();

openDatabase() async {
  final dir = await getApplicationSupportDirectory();
  final path = join(dir.path, 'powersync-dart.db');

  db = PowerSyncDatabase(schema: schema, path: path);
  await db.initialize();
}

class TodoList {
  final String id;
  final String name;
  final int? completedCount;
  final int? pendingCount;

  TodoList({
    required this.id,
    required this.name,
    this.completedCount,
    this.pendingCount,
  });

  factory TodoList.fromRow(sqlite.Row row) {
    return TodoList(
      id: row['id'],
      name: row['name'],
      completedCount: row['completed_count'],
      pendingCount: row['pending_count'],
    );
  }

  static Stream<List<TodoList>> watchLists() {
    // This query is automatically re-run when data in "lists" or "todos" is modified.
    return db.watch('SELECT * FROM lists ORDER BY created_at, id').map((
      results,
    ) {
      return results.map(TodoList.fromRow).toList(growable: false);
    });
  }

  /// Get all todos in this list.
  static Future<List<TodoList>> getLists() async {
    final results = await db.getAll(
      'SELECT * FROM lists ORDER BY created_at, id',
    );
    return results.map(TodoList.fromRow).toList(growable: false);
  }

  /// Watch all lists, with [completedCount] and [pendingCount] populated.
  static Stream<List<TodoList>> watchListsWithStats() {
    // This query is automatically re-run when data in "lists" or "todos" is modified.
    return db
        .watch('''
      SELECT
        *,
        (SELECT count() FROM todos WHERE list_id = lists.id AND completed = TRUE) as completed_count,
        (SELECT count() FROM todos WHERE list_id = lists.id AND completed = FALSE) as pending_count
      FROM lists
      ORDER BY created_at
    ''')
        .map((results) {
          return results.map(TodoList.fromRow).toList(growable: false);
        });
  }

  static Future<TodoList> create() async {
    final results = await db.execute(
      '''
      INSERT INTO
        lists(id, created_at, name, owner_id)
        VALUES(uuid(), datetime(), ?, uuid())
      RETURNING *
      ''',
      ['List ${DateTime.now().millisecondsSinceEpoch}'],
    );
    return TodoList.fromRow(results.first);
  }
}

class TodoItem {
  final String id;
  final String description;
  final String? photoId;
  final bool completed;

  TodoItem({
    required this.id,
    required this.description,
    required this.completed,
    required this.photoId,
  });

  factory TodoItem.fromRow(sqlite.Row row) {
    return TodoItem(
      id: row['id'],
      description: row['description'],
      photoId: row['photo_id'],
      completed: row['completed'] == 1,
    );
  }
}

const schema = Schema(([
  Table(
    'todos',
    [
      Column.text('list_id'),
      Column.text('created_at'),
      Column.text('completed_at'),
      Column.text('description'),
      Column.integer('completed'),
      Column.text('created_by'),
      Column.text('completed_by'),
    ],
    indexes: [
      Index('list', [IndexedColumn('list_id')]),
    ],
  ),
  Table('lists', [
    Column.text('created_at'),
    Column.text('name'),
    Column.text('owner_id'),
  ]),
]));


class PowerSyncConnector extends PowerSyncBackendConnector {
  @override
  Future<PowerSyncCredentials> fetchCredentials() async {
    try {
      final response = await http.get(Uri.parse('http://localhost:6060/api/auth/token'));

      if (!response.statusCode.toString().startsWith('2')) {
        throw Exception('Failed to fetch token: ${response.statusCode}');
      }

      final data = json.decode(response.body);
      final token = data['token'] as String;

      return PowerSyncCredentials(endpoint: 'http://localhost:8080', token: token);
    } catch (e) {
      throw Exception('Error fetching credentials: $e');
    }
  }

  @override
  Future<void> uploadData(PowerSyncDatabase database) async {
    final transaction = await database.getNextCrudTransaction();
    if (transaction == null) {
      return;
    }

    try {
      final batch = <Map<String, dynamic>>[];

      for (final operation in transaction.crud) {
        final payload = {
          'op': operation.op,
          'table': operation.table,
          'id': operation.id,
          'data': operation.opData,
        };
        batch.add(payload);
      }

      final response = await http.post(
        Uri.parse('http://localhost:6060/api/data'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'batch': batch}),
      );

      if (!response.statusCode.toString().startsWith('2')) {
        final text = response.body;
        throw Exception(
          'Received ${response.statusCode} from /api/data: $text',
        );
      }

      developer.log('Uploaded batch of size ${batch.length}');
      await transaction.complete();
    } catch (ex) {
      developer.log('Upload error: $ex', level: 500);
      rethrow;
    }
  }
}
