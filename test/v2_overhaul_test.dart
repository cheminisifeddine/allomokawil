import 'package:allomokawil/src/data/dairas.dart';
import 'package:allomokawil/src/data/taxonomy.dart';
import 'package:allomokawil/src/models/quote_review.dart';
import 'package:allomokawil/src/models/worker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Allo Moqawel v2.0 Overhaul — Geography, Models & 10/10 Profile', () {
    test('Taxonomy includes all 69 Algerian wilayas including 68 Bou Saada', () {
      expect(Taxonomy.wilayas.length, 69);
      expect(Taxonomy.wilayaName('68'), 'بوسعادة');
      expect(Taxonomy.wilayaName('59'), 'آفلو');
      expect(Taxonomy.wilayaName('69'), 'الأبيض سيدي الشيخ');
    });

    test('DairaIndex loads offline 593 Algerian dairas including Bou Saada', () async {
      await DairaIndex.instance.ensureLoaded();
      expect(DairaIndex.instance.total, greaterThanOrEqualTo(500));
      final bousaadaDairas = DairaIndex.instance.inWilaya('68');
      expect(bousaadaDairas, isNotEmpty);
      expect(bousaadaDairas.any((d) => d.ar == 'بوسعادة'), isTrue);
    });

    test('WorkerProfile parses v2.0 featured, daira, and cover_image_url fields', () {
      final w = WorkerProfile.fromJson({
        'id': 101,
        'user_id': 202,
        'full_name': 'سعيد بوسعادة',
        'specialties': ['building', 'renovation'],
        'experience_years': 14,
        'service_radius_km': 45,
        'is_available': 1,
        'verification_status': 'verified',
        'is_identity_verified': 1,
        'is_certificate_verified': 1,
        'avg_rating': 4.9,
        'total_reviews': 34,
        'total_completed_jobs': 62,
        'response_time_hours': 1,
        'cover_image_url': 'https://allomokawil.com/api/images/cover.jpg',
        'wilaya': '68',
        'daira': 'بوسعادة',
        'is_featured': 1,
        'featured_rank': 100,
      });

      expect(w.isRenderable, isTrue);
      expect(w.wilaya, '68');
      expect(w.daira, 'بوسعادة');
      expect(w.isActiveFeatured, isTrue);
      expect(w.featuredRank, 100);
      expect(w.coverImageUrl, 'https://allomokawil.com/api/images/cover.jpg');
      expect(w.identityVerified, isTrue);
      expect(w.certificateVerified, isTrue);
    });

    test('Review parses optional contractor worker_reply field cleanly', () {
      final r = Review.fromJson({
        'id': 1,
        'project_id': 'PRJ-1',
        'worker_id': 101,
        'rating': 5,
        'comment': 'عمل متقن والتزام بالموعد',
        'customer_full_name': 'عمر بن عبد الله',
        'worker_reply': 'شكراً لثقتك بنا!',
        'created_at': '2026-12-20 10:00:00',
      });
      expect(r.rating, 5);
      expect(r.workerReply, 'شكراً لثقتك بنا!');
    });
  });
}
