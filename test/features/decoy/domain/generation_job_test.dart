import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/generation_job.dart';

void main() {
  test('the retry wait doubles up to one day', () {
    expect(generationRetryDelay(1), const Duration(minutes: 1));
    expect(generationRetryDelay(4), const Duration(minutes: 8));
    expect(generationRetryDelay(11), const Duration(minutes: 1024));
    expect(generationRetryDelay(12), const Duration(days: 1));
    expect(generationRetryDelay(100), const Duration(days: 1));
  });
}
