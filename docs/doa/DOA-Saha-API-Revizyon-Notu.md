# DOA Saha API — Ruken revizyon notu (1 Aralık 2026)

Kaynak: `02_DOA_Fonksiyonel_Analiz`, süreç diyagramları, 07/08 saha satış SSS, agent/DBYS eğitimi. Saha mobil + API; panel/DBYS Ruken.

## Önceki PDF’ye eklenmesi gerekenler

1. **İşlem no F-01:** `HRK-2611-004217` (önek + yymm + sıra). Eski örnek `DOA-2026-000458` kaldırılır. Önek sunucuda (HORECA/MİN); saha seçtirmez.
2. **Barkod F-02:** submit cevabında `barcodePayload`.
3. **K-01:** yalnız işletme türü; MİN/HORECA UI/API seçimi yok.
4. **taxIdType:** `vkn` | `tckn` + hane doğrulaması; hata `invalid_tax_id_type`.
5. **İade:** Self Servis SMS birincil; saha SMS atmaz; `targeted_fix` ziyareti K-04.
6. **Issue:** `wrong_document`, `data_mismatch` eklendi.
7. **Muhafaza / 5021:** nihai onay öncesi sevk yok; hakediş yalnız 5022, tekil.
8. **Panel yazma uçları:** status, issues, visits, agent-actions, physical (07b).
9. **digital_approved** durumu eklendi.

HTML güncel: `docs/doa/DOA-Saha-API-Sozlesmesi.html` (v11 ve Desktop/Dijigo kopyası).
