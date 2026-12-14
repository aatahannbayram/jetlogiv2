/// Şube ekranlarının JetDiji uç kapsamı (branch.yaml 1.2.0, courier.yaml
/// 1.4.0; 27.10.2026). `false` olan ekran canlıda görünür ama veri yerine
/// dürüst boş durum gösterir (`DgPendingBackend`); demo derlemesinde örnek
/// veriyle dolar. Uç geldiğinde yalnız buradaki bayrak açılır.
///
/// "Yok" bölümündekiler için istemci önerilen sözleşmeye göre hazır
/// (docs/15, `api/branch_proposed_models.dart`). Bayrak kod değişmeden de
/// açılır: `--dart-define=BF_EOD_CLOSE=true` gibi.
abstract final class BranchFeatures {
  // ---- Var (canlı veri) ----
  /// GET branch/courier-map: konum, elde gönderiler, telefon.
  static const courierMap = true;

  /// GET branch/courier-jobs?shipmentId=: alıcı, adres, ürün, randevu,
  /// kurye, son 12 hareket. Telefon, müşteri, not, SLA yok.
  static const shipmentDetail = true;

  /// GET branch/training?targetType=BRANCH + ilerleme uçları.
  static const staffTraining = true;

  /// GET branch/compliance: belge kalemleri, durum, son kullanma.
  static const courierDocuments = true;

  /// POST branch/compliance/cards (+ verify). Yenile/iptal yok.
  static const courierCard = true;

  /// GET branch/counts: DRAFT/IN_PROGRESS/REVIEW/POSTED/CANCELLED.
  static const countReconciliation = true;

  /// GET branch/notifications: kategori, okunmamış toplamı.
  static const notificationCategories = true;

  /// GET agency/couriers/{courierId}: plaka, araç, son cihaz ve izinler
  /// (branch.yaml 1.7.0, 07.12.2026).
  static const courierDevice = true;

  /// GET branch/stock-summary: depoda / kuryede / yolda / iade bekleyen
  /// (branch.yaml 1.7.0).
  static const branchStockCounters = true;

  /// Gönderiler listesinde gün seçimi (`branch/dispatch?date=`, 1.7.0).
  static const shipmentDate = true;

  /// Performansta serbest aralık (`range=custom&from&to`, en fazla 92 gün).
  static const customDateRange = true;

  /// Yeni kurye / davet (`POST agency/couriers/invitations`): uç canlı
  /// (Ruken, 12.2026). Varsayılan açık; `BF_COURIER_CREATE=false` gizler.
  static const courierCreate = bool.fromEnvironment(
    'BF_COURIER_CREATE',
    defaultValue: true,
  );

  // ---- Yok / taslak (boş durum) ----

  /// Kart yenile / iptal: yok (aynı gün aynı token).
  static const cardRenew = bool.fromEnvironment('BF_CARD_RENEW');

  /// GET branch/invoices: schemaReady=false, liste hep boş.
  static const invoices = bool.fromEnvironment('BF_INVOICES');

  /// compliance contracts/documents: NOT_AVAILABLE.
  static const partnerDocuments = bool.fromEnvironment('BF_PARTNER_DOCUMENTS');

  /// Dağıtım planlama talebi: uç yok.
  static const distributionPlanning = bool.fromEnvironment(
    'BF_DISTRIBUTION_PLANNING',
  );

  /// Gün sonu kapatma: uç yok.
  static const endOfDayClose = bool.fromEnvironment('BF_EOD_CLOSE');

  /// Gönderiye bağlı olmayan merkez transferi (ekipman, evrak, kart): yok.
  static const freeTransferItems = bool.fromEnvironment('BF_FREE_TRANSFER');

  /// Ürün eşleştirme, manifesto: yok.
  static const productMatch = bool.fromEnvironment('BF_PRODUCT_MATCH');

  /// Şube destek hattı (E.164). Önerilen `agency.supportPhone` gelene kadar
  /// yedek: `--dart-define=SUBE_SUPPORT_PHONE=+90…`. Boşsa bekleme durumu.
  static const supportPhone = String.fromEnvironment('SUBE_SUPPORT_PHONE');
}
