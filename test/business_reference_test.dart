import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/business_reference.dart';
import 'package:reqviora_frontend/features/projects/domain/project.dart';

void main() {
  test('reference display uses the expected prefix and bounded digits', () {
    expect(readBusinessReference('PRJ-000001', 'PRJ'), 'PRJ-000001');
    expect(readBusinessReference('VER-1000000', 'VER'), 'VER-1000000');
    expect(readBusinessReference('USR-000001', 'PRJ'), isNull);
    expect(readBusinessReference('PRJ-12345', 'PRJ'), isNull);
    expect(readBusinessReference('PRJ-000001.exe', 'PRJ'), isNull);
    expect(readBusinessReference(null, 'PRJ'), isNull);
  });

  test('project search accepts references and preserves UUID identity', () {
    const id = '11111111-1111-4111-8111-111111111111';
    final project = ProjectSummary.fromJson({
      'id': id,
      'name': 'Sample project',
      'referenceId': 'PRJ-000142',
    });
    expect(
      filterProjectSummaries([project], query: ' prj-000142 ').single.id,
      id,
    );
    expect(filterProjectSummaries([project], query: 'PRJ-000143'), isEmpty);
    expect(ProjectSummary.fromJson({'id': id}).referenceId, isNull);
  });
}
