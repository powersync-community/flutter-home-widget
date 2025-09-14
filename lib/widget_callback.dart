import 'dart:async';
import 'package:flutter_home_widget/powesync.dart';

@pragma('vm:entry-point')
FutureOr<void> widgetCallback(Uri? data) async {

  if (data == null) return;

  try {
    db;
  } catch (e) {
    await openDatabase();
    await db.connect(connector: connector);
  }

  if (data.host == 'add') {
    await db.execute(
      '''
      INSERT INTO
        lists(id, created_at, name, owner_id)
        VALUES(uuid(), datetime(), ?, uuid())
      RETURNING *
      ''',
      ['List ${DateTime.now().millisecondsSinceEpoch}'],
    );
  } else if (data.host == 'delete') {
    var id = data.pathSegments.first;
    await db.execute('DELETE FROM lists WHERE id = ?', [id]);
  }

  // Upload to source database and disconnect
  await connector.uploadData(db);
  await db.disconnectAndClear();
}
